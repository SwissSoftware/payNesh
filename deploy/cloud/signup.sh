#!/bin/sh
# Registration by the businesses themselves (change add-registration-and-trial, design D1, D6, D8, D10). The service in
# portal/ shows the form and sends e-mails; this script does the work on the server with tenant.sh.
#
#   ./signup.sh setup            check .env, create the registration database, switch registration on, install the timer
#   ./signup.sh run              end due trials and create confirmed registrations; the timer does this every minute
#   ./signup.sh list             open registrations, licence requests and ended trials
#   ./signup.sh retry <code>     create a failed registration again after its cause is fixed
#   ./signup.sh restore <stamp>  restore registrations and missing plan files from a backup, e.g. 2026-11-30_0330
#
# Switch registration off with POS_SIGNUP_ENABLED=false in .env and ./tenant.sh generate.
set -eu

cd "$(dirname "$0")"
. ./lib.sh

# Values go to psql only as variables or through checked input, never into SQL text (design D7).
psql_portal() {
	psql_admin -d paynesh_portal "$@"
}

portal_exists() {
	[ "$(psql_admin -tA -c "SELECT 1 FROM pg_database WHERE datname = 'paynesh_portal'" 2>/dev/null)" = 1 ]
}

# --- setup

cmd_setup() {
	missing=$(missing_signup_values)
	if [ -n "$missing" ]; then
		echo "signup.sh: registration stays off; set these values in deploy/cloud/.env (see .env.example):" >&2
		echo "$missing" | sed 's/^/  /' >&2
		exit 1
	fi
	for key in POS_SIGNUP_TERMS_URL POS_SIGNUP_PRIVACY_URL; do
		echo "$(envval $key .env)" | grep -Eq '^https?://' || die "$key must be a web address"
	done
	for key in POS_SIGNUP_OPERATOR_EMAIL POS_SMTP_FROM; do
		echo "$(envval $key .env)" | grep -q '@' || die "$key must be an e-mail address"
	done
	secret=$(envval POS_SIGNUP_SECRET .env)
	[ ${#secret} -ge 32 ] || die "POS_SIGNUP_SECRET must have at least 32 characters; use: openssl rand -hex 24"
	for key in POS_SIGNUP_TRIAL_DAYS POS_SIGNUP_MAX_ACTIVE POS_SIGNUP_MAX_PER_DAY; do
		echo "$(envval $key .env)" | grep -Eq '^([1-9][0-9]{0,2})?$' || die "$key must be a number from 1 to 999"
	done

	[ -f compose.tenants.yml ] || ./tenant.sh generate
	dc up -d postgres
	wait_postgres
	psql_admin -v pw="$(envval POS_PORTAL_DB_PASSWORD .env)" <<-'EOF'
	SELECT 'CREATE ROLE paynesh_portal LOGIN'
	    WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'paynesh_portal') \gexec
	ALTER ROLE paynesh_portal PASSWORD :'pw';
	SELECT 'CREATE DATABASE paynesh_portal OWNER paynesh_portal'
	    WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'paynesh_portal') \gexec
	REVOKE CONNECT, TEMPORARY ON DATABASE paynesh_portal FROM PUBLIC;
	GRANT CONNECT, TEMPORARY ON DATABASE paynesh_portal TO paynesh_portal;
	EOF

	# Written into the existing file, so that owner and mode stay.
	if grep -q '^POS_SIGNUP_ENABLED=' .env; then
		env=$(sed 's/^POS_SIGNUP_ENABLED=.*/POS_SIGNUP_ENABLED=true/' .env)
		printf '%s\n' "$env" >.env
	else
		echo "POS_SIGNUP_ENABLED=true" >>.env
	fi
	export COMPOSE_PROFILES=signup
	dc build portal
	dc up -d web
	./tenant.sh generate
	wait_healthy portal || die "the registration service does not become healthy; see: docker compose logs portal"
	install_timer
	echo "Registration is on at https://$domain/register"
}

install_timer() {
	if [ ! -d /run/systemd/system ] || [ "$(id -u)" != 0 ]; then
		echo "WARNING: the timer was not installed (needs systemd and root). Run ./signup.sh setup with sudo, or" >&2
		echo "run ./signup.sh run every minute in another way; without it nothing is created and no trial ends." >&2
		return
	fi
	sed "s|@DIR@|$(pwd)|g" systemd/paynesh-signup.service >/etc/systemd/system/paynesh-signup.service
	cp systemd/paynesh-signup.timer /etc/systemd/system/paynesh-signup.timer
	systemctl daemon-reload
	systemctl enable --now paynesh-signup.timer
}

# --- run

# Ends trials from 05:00 on the day after their last day, or at once if that moment has passed (design D6). Works
# without the registration service.
end_due_trials() {
	now=$(now)
	for code in $(tenants); do
		[ "$(state_of "$code")" = "active" ] && [ "$(plan_of "$code")" = "trial" ] || continue
		end="$(add_days "$(last_day_of "$code")" 1) 05:00"
		[ "$(echo "$now" | tr -dc 0-9)" -ge "$(echo "$end" | tr -dc 0-9)" ] || continue
		./tenant.sh end-trial "$code" 2>&1 | tail -n 1
		[ "$(state_of "$code")" = "trial-ended" ] || failed=true
	done
}

# Tells the registration service what exists: the registry is the source of truth (design D5). Data of a registration is
# deleted once its business is gone from the registry and its database was dropped.
mirror() {
	{
		echo "BEGIN;"
		echo "CREATE TEMP TABLE registry (code TEXT, plan TEXT, valid_until TEXT, state TEXT) ON COMMIT DROP;"
		echo "COPY registry FROM STDIN WITH (DELIMITER '|');"
		for code in $(tenants); do
			state=$(state_of "$code")
			[ "$state" = "creating" ] || echo "$code|$(plan_of "$code")|$(last_day_of "$code")|$state"
		done
		echo '\.'
		cat <<-'EOF'
		INSERT INTO hosted_business AS b (code, plan, valid_until, state)
		    SELECT code, plan, NULLIF(valid_until, '')::date, state FROM registry
		    ON CONFLICT (code) DO UPDATE
		    SET plan = excluded.plan, valid_until = excluded.valid_until, state = excluded.state
		    WHERE (b.plan, b.valid_until, b.state) IS DISTINCT FROM (excluded.plan, excluded.valid_until, excluded.state);
		CREATE TEMP TABLE gone ON COMMIT DROP AS SELECT code FROM hosted_business
		    WHERE code NOT IN (SELECT code FROM registry)
		        AND 'pos_' || replace(code, '-', '_') NOT IN (SELECT datname FROM pg_database);
		DELETE FROM registration WHERE status = 'ready' AND code IN (SELECT code FROM gone);
		DELETE FROM hosted_business WHERE code IN (SELECT code FROM gone);
		INSERT INTO known_code (code)
		    SELECT code FROM registry
		    UNION SELECT replace(substr(rolname, 5), '_', '-') FROM pg_roles WHERE rolname LIKE 'pos\_%'
		    UNION SELECT replace(substr(datname, 5), '_', '-') FROM pg_database WHERE datname LIKE 'pos\_%'
		    ON CONFLICT DO NOTHING;
		COMMIT;
		EOF
	} | psql_portal
}

# Writes the personal licence link into each business that registered, if it is missing or has changed. Same token as
# LicenceLinks in portal/ (design D3).
write_links() {
	secret=$(envval POS_SIGNUP_SECRET .env)
	psql_portal -tA -c "SELECT b.code || ' ' || b.license_link_version FROM hosted_business b
		JOIN registration r ON r.code = b.code AND r.status = 'ready'" |
		while read -r code version; do
			token=$(printf '%s' "$code:$version" | openssl dgst -sha256 -hmac "$secret" -binary |
				openssl base64 -A | tr '+/' '-_' | tr -d '=')
			link="https://$domain/licence?b=$code&t=$token"
			[ "$(envval POS_LICENSE_URL "$(plan_file "$code")" 2>/dev/null)" = "$link" ] ||
				./tenant.sh license-link "$code" "$link" </dev/null
		done
}

# Whether one more business may be created now (design D8). $1 is left out of the count.
room_for() {
	max_active=$(envval POS_SIGNUP_MAX_ACTIVE .env)
	max_per_day=$(envval POS_SIGNUP_MAX_PER_DAY .env)
	active=0
	for t in $(tenants); do
		case "$t $(state_of "$t")" in
		"$1 "*) ;;
		*" active" | *" creating") active=$((active + 1)) ;;
		esac
	done
	[ "$active" -lt "${max_active:-15}" ] || return 1
	# The same check as tenant.sh create (change tune-hosted-backend-resources, design D2).
	connections_left_for "$1" || return 1
	created=$(psql_portal -tA -c "SELECT count(*) FROM registration
		WHERE (ready_at AT TIME ZONE 'Europe/Zurich')::date = (now() AT TIME ZONE 'Europe/Zurich')::date")
	[ "$created" -lt "${max_per_day:-5}" ]
}

backup_running() {
	dir=$(envval POS_BACKUP_DIR .env)
	[ -e "${dir:-./backups}/.running" ]
}

set_job() { # set_job <id> "<assignments>" [psql options]
	id=$1
	assignments=$2
	shift 2
	echo "UPDATE registration SET $assignments WHERE id = :id;" | psql_portal -v id="$id" "$@"
}

# Creates confirmed registrations one after the other, in the order of their confirmation.
provision() {
	while true; do
		# Creating a business recreates the backup container, which would stop a running backup.
		if backup_running; then
			echo "a backup is running; registrations continue afterwards"
			return 0
		fi
		# One that was interrupted goes first. None of the columns can contain "|".
		job=$(psql_portal -tA -c "SELECT id, code, language, attempts, pin_hash, business_name FROM registration
			WHERE status IN ('provisioning', 'confirmed', 'waiting')
			ORDER BY status = 'provisioning' DESC, confirmed_at, id LIMIT 1")
		[ -n "$job" ] || return 0
		IFS='|' read -r id code language attempts pin_hash name <<-EOF
		$job
		EOF
		if ! room_for "$code"; then
			psql_portal -c "UPDATE registration SET status = 'waiting' WHERE status IN ('confirmed', 'provisioning')"
			return 0
		fi
		echo "creating $code ..."
		set_job "$id" "status = 'provisioning', attempts = attempts + 1"
		if create_job >".signup-$code.log" 2>&1; then
			mirror
			set_job "$id" "status = 'ready', pin_hash = NULL, ready_at = now(), failure_reason = NULL"
			rm -f ".signup-$code.log"
			echo "  $code: ready"
			continue
		fi
		# The message of tenant.sh, otherwise the last line of the command that failed.
		output=$(grep -v 'is not finished' ".signup-$code.log" || true)
		reason=$(echo "$output" | grep '^tenant.sh: ' | tail -n 1)
		[ -n "$reason" ] || reason=$(echo "$output" | tail -n 1)
		reason=$(echo "$reason" | cut -c 1-300)
		if [ "$attempts" -ge 1 ]; then
			echo "  $code: FAILED twice: $reason (see deploy/cloud/.signup-$code.log)" >&2
			set_job "$id" "status = 'failed', failures = failures + 1, failure_reason = :'reason'" -v reason="$reason"
		else
			echo "  $code: failed, trying once more: $reason" >&2
			set_job "$id" "status = 'confirmed'"
		fi
	done
}

# Creates the business of the current job, or continues it if an earlier attempt stopped half-way.
create_job() {
	file=$(tenant_file "$code")
	days=$(envval POS_SIGNUP_TRIAL_DAYS .env)
	if [ ! -f "$file" ]; then
		printf '%s\n' "$pin_hash" | ./tenant.sh create "$code" "$name" --trial "${days:-30}" --language "$language" \
			--admin-pin-hash-stdin
	elif [ "$(envval POS_ADMIN_PIN_CHOSEN "$file")" != "true" ]; then
		echo "tenant.sh: the operator has created another business with the code '$code'"
		return 1
	elif [ "$(state_of "$code")" = "creating" ]; then
		printf '%s\n' "$pin_hash" | ./tenant.sh create --continue "$code" --admin-pin-hash-stdin
	fi # otherwise it was finished, and only the last step here is missing
}

cmd_run() {
	# The next run does what this one leaves; two must not work at the same time.
	exec 8>.signup.lock
	if command -v flock >/dev/null 2>&1; then
		flock -n 8 || exit 0
	else
		lockf -s -t 0 8 || exit 0 # macOS, for trial setups
	fi
	failed=false
	end_due_trials
	if signup_on && portal_exists; then
		mirror
		provision
		write_links
	fi
	if $failed; then
		exit 1
	fi
}

# --- operator

cmd_list() {
	portal_exists || die "registration was never set up; run: ./signup.sh setup"
	psql_table() {
		dc exec -T postgres psql -v ON_ERROR_STOP=1 -U postgres -d paynesh_portal -P footer=off "$@"
	}
	echo "Open registrations"
	psql_table -c "SELECT code, business_name AS business, status, to_char(submitted_at, 'YYYY-MM-DD HH24:MI') AS submitted,
		to_char(confirmed_at, 'YYYY-MM-DD HH24:MI') AS confirmed, contact_name AS contact, email, failure_reason AS reason
		FROM registration WHERE status NOT IN ('ready', 'expired') ORDER BY submitted_at"
	echo "Open licence requests"
	psql_table -c "SELECT q.code, to_char(q.updated_at, 'YYYY-MM-DD HH24:MI') AS requested, b.plan, b.valid_until AS last_day,
		b.state, q.billing_name, q.contact
		FROM licence_request q JOIN hosted_business b USING (code) WHERE q.status = 'open' ORDER BY q.created_at"
	echo "Ended trials"
	psql_table -v today="$(today)" <<-'EOF'
	SELECT code, valid_until AS last_day, :'today'::date - valid_until AS days_over
	    FROM hosted_business WHERE state = 'trial-ended' ORDER BY valid_until;
	EOF
}

cmd_retry() {
	code=${1:?usage: signup.sh retry <code>}
	portal_exists || die "registration was never set up; run: ./signup.sh setup"
	[ "$(echo "UPDATE registration SET status = 'confirmed', attempts = 0 WHERE code = :'code' AND status = 'failed'
		RETURNING 1;" | psql_portal -tA -v code="$code")" = 1 ] || die "no failed registration with code '$code'"
	echo "'$code' is created again now, or by the timer if it is already running."
	cmd_run
}

cmd_restore() {
	stamp=${1:?usage: signup.sh restore <stamp>, e.g. 2026-11-30_0330}
	signup_on && portal_exists || die "run ./signup.sh setup first"
	# No run in between: it would report trials whose plan file is still missing as licensed. Same order as in cmd_run.
	exec 8>.signup.lock
	if command -v flock >/dev/null 2>&1; then
		flock -w 900 8 || die "signup.sh run is still working; try again later"
	else
		lockf -s -t 900 8 || die "signup.sh run is still working; try again later"
	fi
	lock
	dc exec -T backup /scripts/restore.sh _signup "$stamp" --check
	dc stop portal
	if dc exec -T backup /scripts/restore.sh _signup "$stamp"; then
		status=0
		# Plan files that exist are newer than the backup and stay.
		dir=$(envval POS_BACKUP_DIR .env)
		plans=$(cd "${dir:-./backups}" && pwd)/_signup/paynesh-signup-$stamp-plans.tar.gz
		if [ -f "$plans" ]; then
			(cd tenants && umask 077 && tar -xzkf "$plans" 2>/dev/null) || true
		fi
	else
		status=1
	fi
	dc start portal
	[ $status -eq 0 ] || die "the restore failed; the registration database was left unchanged"
	wait_healthy portal || die "the registration service does not become healthy after the restore"
	echo "Registrations restored from $stamp."
}

command=${1:-}
[ $# -gt 0 ] && shift
case "$command" in
setup) cmd_setup ;;
run) cmd_run ;;
list) cmd_list ;;
retry) cmd_retry "$@" ;;
restore) cmd_restore "$@" ;;
*) sed -n '2,/^set /s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
