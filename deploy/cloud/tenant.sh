#!/bin/sh
# Manages the hosted installations: one database per business, served by one shared backend (change cloud-hosting,
# design D1-D3; change share-hosted-backend). Changing one business never restarts the backend or touches the others.
#
#   ./tenant.sh create <code> "<name>"   new business at https://<code>.<domain>; prints the one-time admin PIN
#            [--trial <days>]            as a trial that ends after so many days; without it, licensed without end
#            [--language <code>]         business language: de, en, fr, it or es
#            [--admin-pin-hash-stdin]    read the Argon2id hash of the admin PIN instead of printing a one-time PIN
#   ./tenant.sh create --continue <code> finish a creation that stopped half-way
#   ./tenant.sh list                     all businesses with state, health, plan and last day
#   ./tenant.sh license <code> <date|unlimited>   activate or extend a licence; ends a suspension
#   ./tenant.sh extend-trial <code> <date>        new last trial day; resumes an ended trial
#   ./tenant.sh end-trial <code>         suspend a trial whose last day has passed (signup.sh does this daily)
#   ./tenant.sh license-link <code> <url>         page for requesting a licence, shown to admins in the app
#   ./tenant.sh suspend <code>           answer "not available", keep all data
#   ./tenant.sh resume <code>            run the business again
#   ./tenant.sh update-all [--no-pull]   pull, build once, restart the backend, report each business's migration
#   ./tenant.sh backup [<code>]          back up one or all businesses now
#   ./tenant.sh restore <code> <stamp>   restore one business from a backup, e.g. 2026-11-30_0330
#   ./tenant.sh generate                 rewrite caddy/* from tenants/*.env and .env, and reload Caddy and the backend
#   ./tenant.sh migrate-to-shared [--cleanup]   move a server with one backend per business to the shared backend;
#                                        --cleanup removes the old image volumes afterwards
#
# tenants/<code>.env is the registry (design D2); the backend reads it, the Caddy sites are generated from it. Run from
# any directory.
# tenants/<code>.plan holds plan and last day; without it a business is licensed without end (change
# add-registration-and-trial, design D5).
# Commands that change something wait for each other (change add-registration-and-trial, design D7).
set -eu

cd "$(dirname "$0")"
here=$(pwd)
. ./lib.sh

require_tenant() {
	[ -f "$(tenant_file "$1")" ] || die "no business with code '$1'"
}

require_created() {
	require_tenant "$1"
	[ "$(state_of "$1")" != "creating" ] ||
		die "'$1' is not finished; run: ./tenant.sh create --continue $1"
}

# Whether Caddy forwards a business to the backend: active, or being created right now. After a creation that stopped
# half-way the business stays in state "creating" and is treated like a suspended one.
creating=""
runs() {
	[ "$(state_of "$1")" = "active" ] || [ "$1" = "$creating" ]
}

# Letters, digits, spaces and & ' . , - ( ) / + ! only: the name ends up in an env file, which Compose expands.
valid_name() {
	perl -CA -e 'exit !($ARGV[0] =~ m{\A[\p{L}\p{M}\p{Nd} &\x27.,\-()/+!]{1,80}\z} && $ARGV[0] =~ /[\p{L}\p{Nd}]/)' -- "$1"
}

valid_code() {
	echo "$1" | grep -Eq '^[a-z][a-z0-9-]{2,29}$'
}

# --- generated files

# Page of a business whose trial has ended (design D6): with the link to the licence page while the registration
# service runs, otherwise with the request to contact the operator.
trial_ended_texts() {
	ended_language=$1
	link="https://$domain/licence?lang=$1"
	case "$1" in
	en)
		ended_title="The trial has ended."
		ended_text="All data is kept. <a href=\"$link\">Request a licence</a> to continue."
		contact="All data is kept. Please contact your provider to request a licence."
		;;
	fr)
		ended_title="La période d’essai est terminée."
		ended_text="Toutes les données sont conservées. <a href=\"$link\">Demandez une licence</a> pour continuer."
		contact="Toutes les données sont conservées. Contactez votre fournisseur pour demander une licence."
		;;
	it)
		ended_title="Il periodo di prova è terminato."
		ended_text="Tutti i dati sono conservati. <a href=\"$link\">Richieda una licenza</a> per continuare."
		contact="Tutti i dati sono conservati. Contatti il Suo fornitore per richiedere una licenza."
		;;
	es)
		ended_title="El período de prueba ha terminado."
		ended_text="Todos los datos se conservan. <a href=\"$link\">Solicite una licencia</a> para continuar."
		contact="Todos los datos se conservan. Contacte con su proveedor para solicitar una licencia."
		;;
	*)
		ended_language=de
		link="https://$domain/licence?lang=de"
		ended_title="Die Testphase ist beendet."
		ended_text="Alle Daten bleiben erhalten. <a href=\"$link\">Fordern Sie eine Lizenz an</a>, um weiterzuarbeiten."
		contact="Alle Daten bleiben erhalten. Wenden Sie sich für eine Lizenz an Ihren Anbieter."
		;;
	esac
	signup_on || ended_text=$contact
}

generate() {
	rm -f caddy/*.caddy caddy/*.portal
	if signup_on; then
		cat >caddy/signup.portal <<-'EOF'
		# Generated by tenant.sh. Registration service on the bare domain; imported by the Caddyfile.
		@signup path /register /register/* /confirm /licence /licence/* /signup-info /signup/*
		handle @signup {
			encode zstd gzip
			reverse_proxy portal:8082
		}
		EOF
	fi
	for t in $(tenants); do
		if runs "$t"; then
			cat >"caddy/$t.caddy" <<-EOF
			# Generated by tenant.sh. Business '$t'.
			$t.$domain {
				encode zstd gzip
				handle_path /api/* {
					# The business comes from the subdomain only; a value sent by the client is replaced.
					reverse_proxy backend:8081 {
						header_up X-Pos-Business $t
					}
				}
				# Guest ordering page of self-ordering (change self-ordering, design D9).
				redir /order /order/ 308
				handle_path /order/* {
					root * /srv/order
					try_files {path} /index.html
					file_server
				}
				handle {
					root * /srv
					try_files {path} /index.html
					file_server
				}
				# The app shells must be revalidated so updates reach the browsers.
				@shell path / /index.html /flutter_bootstrap.js /flutter_service_worker.js /order/ /order/index.html /order/flutter_bootstrap.js /order/flutter_service_worker.js
				header @shell Cache-Control "no-cache"
			}
			EOF
		elif [ "$(state_of "$t")" = "trial-ended" ]; then
			trial_ended_texts "$(envval POS_LANGUAGE "$(plan_file "$t")")"
			cat >"caddy/$t.caddy" <<-EOF
			# Generated by tenant.sh. The trial of business '$t' has ended.
			$t.$domain {
				handle /api/* {
					header Content-Type application/problem+json
					respond \`{"status":503,"title":"Service Unavailable","detail":"The trial of this installation has ended","code":"trial_ended"}\` 503
				}
				handle {
					header Content-Type "text/html; charset=utf-8"
					respond \`<!doctype html><html lang="$ended_language"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>$ended_title</title></head><body style="font-family:sans-serif;text-align:center;margin-top:20vh"><h1>$ended_title</h1><p>$ended_text</p></body></html>\` 503
				}
			}
			EOF
		else
			cat >"caddy/$t.caddy" <<-EOF
			# Generated by tenant.sh. Business '$t' is suspended.
			$t.$domain {
				handle /api/* {
					header Content-Type application/problem+json
					respond \`{"status":503,"title":"Service Unavailable","detail":"This installation is not available"}\` 503
				}
				handle {
					header Content-Type "text/html; charset=utf-8"
					respond \`<!doctype html><html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Nicht verfügbar</title></head><body style="font-family:sans-serif;text-align:center;margin-top:20vh"><h1>Diese Installation ist zurzeit nicht verfügbar.</h1><p>This installation is currently not available.</p></body></html>\` 503
				}
			}
			EOF
		fi
	done
}

reload_caddy() {
	if [ -n "$(dc ps -q web 2>/dev/null)" ]; then
		dc exec -T web caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null
	fi
}

# Starts the registration service, or removes its container when registration is off.
sync_portal() {
	if signup_on; then
		docker image inspect paynesh-cloud-portal:latest >/dev/null 2>&1 || dc build portal
		dc up -d portal
	elif [ -n "$(dc --profile signup ps -aq portal 2>/dev/null)" ]; then
		dc --profile signup rm -sf portal
	fi
}

# After changes in .env, e.g. switching registration on or off, or in tenants/*.env by hand.
cmd_generate() {
	for f in tenants/*.env; do
		[ ! -f "$f" ] || secure_tenant_file "$f"
	done
	generate
	if [ "$(envval POS_SIGNUP_ENABLED .env)" = "true" ] && ! signup_on; then
		echo "WARNING: registration stays off, .env has no value for:" $(missing_signup_values) >&2
	fi
	if [ -n "$(dc ps -q web 2>/dev/null)" ]; then
		sync_portal
		reload_caddy
	fi
	reload_backend
}

# Makes the containers and Caddy follow the registry. Starts the backend if it does not run, but never recreates it,
# even after a new image or changed settings: that would interrupt every business. It learns about the change by a
# reload (design D7); update-all restarts it.
apply() {
	generate
	dc up -d --remove-orphans postgres web backup
	dc up -d --no-recreate backend
	reload_caddy
	reload_backend
}

# --- waiting

wait_backend() {
	wait_business "$1"
}

# https://<code>.<domain>/api/health over the public address with a valid certificate. With
# POS_CADDY_GLOBAL=local_certs (tests), Caddy's own root is used and the request goes to this machine.
https_health() {
	url="https://$1.$domain/api/health"
	set --
	case "$(envval POS_CADDY_GLOBAL .env)" in
	*local_certs*)
		root="$here/.caddy-root.crt"
		dc cp web:/data/caddy/pki/authorities/local/root.crt "$root" >/dev/null 2>&1 || true
		set -- --cacert "$root" --connect-to "::127.0.0.1:"
		;;
	esac
	i=0
	while [ $i -lt 30 ]; do
		curl -fsS --max-time 10 "$@" "$url" 2>/dev/null | grep -q '"UP"' && return 0
		sleep 2
		i=$((i + 1))
	done
	return 1
}

# Copies the plan file into the business's database, which the backend reads on every request (design D5). Without a
# plan file the table is emptied, e.g. after restoring a dump from another server.
copy_plan() {
	f=$(plan_file "$1")
	if [ -f "$f" ]; then
		psql_admin -d "$(role_of "$1")" -v plan="$(plan_of "$1")" -v until="$(last_day_of "$1")" \
			-v url="$(envval POS_LICENSE_URL "$f")" <<-'EOF'
		INSERT INTO installation_license (id, plan, valid_until, license_url)
		    VALUES (1, :'plan', NULLIF(:'until', '')::date, NULLIF(:'url', ''))
		    ON CONFLICT (id) DO UPDATE SET plan = excluded.plan, valid_until = excluded.valid_until,
		        license_url = excluded.license_url;
		EOF
	else
		psql_admin -d "$(role_of "$1")" -c 'DELETE FROM installation_license'
	fi
}

# Sets the PIN hash of the first admin. The backend creates that account right after it starts, so wait for it. The
# hash goes in on standard input, where no process list shows it; its characters were checked before.
set_admin_pin_hash() {
	i=0
	while [ $i -lt 15 ]; do
		[ "$(printf "\\\\set hash '%s'\nUPDATE staff SET pin_hash = :'hash' WHERE username = 'admin' RETURNING 1;\n" "$2" |
			psql_admin -d "$(role_of "$1")" -tA)" = 1 ] && return 0
		sleep 2
		i=$((i + 1))
	done
	return 1
}

ensure_images() {
	if [ "${1:-}" = "--rebuild" ] || ! docker image inspect paynesh-cloud-backend:latest >/dev/null 2>&1; then
		docker build -t paynesh-cloud-backend:latest ../../backend
	fi
	if [ "${1:-}" = "--rebuild" ]; then
		dc build web backup
		! signup_on || dc build portal
	fi
}

# --- commands

# On any exit before the end of a creation: say how to go on.
create_stopped() {
	echo "tenant.sh: '$creating' is not finished. Fix the cause, then run: ./tenant.sh create --continue $creating" >&2
}

# The backend logs "Business <code>: first admin created. ... One-time PIN: <pin>" (design D5).
pin_from_log() {
	dc logs --no-log-prefix backend 2>&1 | sed -n "s/.*Business $1: first admin created\..*One-time PIN: \([0-9][0-9]*\).*/\1/p" |
		tail -n 1
}

# Every step after the registry file can be repeated, so a stopped creation continues from the start.
cmd_create() {
	usage='usage: tenant.sh create <code> "<name>" [--trial <days>] [--language <code>] [--admin-pin-hash-stdin]
       tenant.sh create --continue <code> [--admin-pin-hash-stdin]'
	continue=false
	trial=""
	language=""
	pin_hash=""
	code=""
	name=""
	while [ $# -gt 0 ]; do
		case "$1" in
		--continue) continue=true ;;
		--trial)
			trial=${2:-}
			echo "$trial" | grep -Eq '^[1-9][0-9]{0,2}$' || die "--trial needs a number of days from 1 to 999"
			shift
			;;
		--language)
			language=${2:-}
			case "$language" in
			de | en | fr | it | es) ;;
			*) die "--language must be de, en, fr, it or es" ;;
			esac
			shift
			;;
		--admin-pin-hash-stdin)
			IFS= read -r pin_hash || true
			echo "$pin_hash" | grep -Eq '^\$argon2id\$v=[0-9]+\$m=[0-9]+,t=[0-9]+,p=[0-9]+\$[A-Za-z0-9+/]+\$[A-Za-z0-9+/]+$' ||
				die "standard input has no Argon2id hash"
			;;
		--*) die "$usage" ;;
		*)
			if [ -z "$code" ]; then
				code=$1
			elif [ -z "$name" ]; then
				name=$1
			else
				die "$usage"
			fi
			;;
		esac
		shift
	done
	[ -n "$code" ] || die "$usage"
	valid_code "$code" || die "invalid code '$code': 3 to 30 lower-case letters, digits or hyphens, starting with a letter"
	role=$(role_of "$code")
	file=$(tenant_file "$code")

	if $continue; then
		[ -z "$name$trial$language" ] || die "$usage"
		require_tenant "$code"
		[ "$(state_of "$code")" = "creating" ] || die "the creation of '$code' is already finished"
		name=$(envval POS_TENANT_NAME "$file")
		trial=$(envval POS_TRIAL_DAYS "$file")
		[ -n "$pin_hash" ] || [ "$(envval POS_ADMIN_PIN_CHOSEN "$file")" != "true" ] ||
			die "'$code' registered online and has chosen its PIN; use: ./signup.sh retry $code"
	else
		[ -n "$name" ] || die "$usage"
		valid_name "$name" ||
			die "invalid name: at most 80 letters, digits, spaces and & ' . , - ( ) / + ! are allowed"
		[ ! -f "$file" ] || die "a business with code '$code' already exists"
	fi
	require_connections_for "$code"

	generate
	dc up -d postgres
	wait_postgres
	if ! $continue; then
		if [ -n "$(psql_admin -tA -c "SELECT 1 FROM pg_roles WHERE rolname = '$role' UNION SELECT 1 FROM pg_database WHERE datname = '$role'")" ]; then
			die "code '$code' was used before (its database or role still exists); choose another code"
		fi
		umask 077
		cat >"$file.tmp" <<-EOF
		POS_TENANT_CODE=$code
		POS_TENANT_NAME="$name"
		POS_TENANT_STATE=creating
		POS_DB_PASSWORD=$(openssl rand -hex 24)
		POS_INITIAL_LANGUAGE=$language
		POS_TRIAL_DAYS=$trial
		POS_ADMIN_PIN_CHOSEN=$([ -n "$pin_hash" ] && echo true || echo false)
		EOF
		mv "$file.tmp" "$file"
		secure_tenant_file "$file"
		umask 022
	fi
	creating=$code
	trap create_stopped EXIT

	psql_admin -v role="$role" -v pw="$(envval POS_DB_PASSWORD "$file")" <<-'EOF'
	SELECT format('CREATE ROLE %I LOGIN', :'role')
	    WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'role') \gexec
	ALTER ROLE :"role" PASSWORD :'pw';
	SELECT format('CREATE DATABASE %I OWNER %I', :'role', :'role')
	    WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'role') \gexec
	REVOKE CONNECT, TEMPORARY ON DATABASE :"role" FROM PUBLIC;
	GRANT CONNECT, TEMPORARY ON DATABASE :"role" TO :"role";
	EOF

	ensure_images
	apply
	wait_backend "$code" || die "the backend does not serve '$code'; see: docker compose logs backend"

	if [ -n "$pin_hash" ]; then
		pin=""
		set_admin_pin_hash "$code" "$pin_hash" || die "the admin account of '$code' does not exist"
	else
		pin=$(pin_from_log "$code")
	fi
	if [ -z "$pin$pin_hash" ]; then
		# An earlier attempt created the admin and its log is gone. Nobody knows that PIN: remove the admin and let
		# the backend load the business again, which creates it anew.
		psql_admin -d "$role" -c 'DELETE FROM staff'
		set_state "$code" updating
		reload_backend
		set_state "$code" creating
		reload_backend
		wait_backend "$code" || die "the backend does not serve '$code' again; see: docker compose logs backend"
		pin=$(pin_from_log "$code")
	fi
	# The name is read from the database on every request; the backend needs no restart for it.
	printf "UPDATE installation_settings SET business_name = :'name' WHERE id = 1;\n" |
		psql_admin -d "$role" -v name="$name"
	https_health "$code" || die "https://$code.$domain/api/health does not answer; check DNS and: docker compose logs web"
	if [ -n "$trial" ]; then
		# The trial starts today, the day the installation is ready.
		set_plan_value "$code" POS_PLAN trial
		set_plan_value "$code" POS_VALID_UNTIL "$(add_days "$(today)" "$trial")"
	fi
	copy_plan "$code"
	set_state "$code" active
	reload_backend
	trap - EXIT
	creating=""

	echo "Business '$code' ($name) is ready at https://$code.$domain/"
	[ -z "$trial" ] || echo "Trial until $(last_day_of "$code")"
	if [ -n "$pin_hash" ]; then
		echo "First admin: username admin, with the given PIN"
	elif [ -n "$pin" ]; then
		echo "First admin: username admin, one-time PIN $pin (shown only now; set a new PIN after logging in)"
	else
		echo "WARNING: one-time PIN not found in the log; see: docker compose logs backend" >&2
	fi
}

# healthy (served), failed (migration failed), unavailable (database does not answer), starting, down (the backend
# does not answer), or stopped (not running).
health_of() {
	line=$(echo "$businesses" | awk -F '\t' -v code="$1" '$1 == code')
	if ! runs "$1" && [ "$(state_of "$1")" != creating ]; then
		echo stopped
	elif [ -z "$line" ]; then
		echo down
	elif [ "$(echo "$line" | cut -f 3)" = yes ]; then
		echo healthy
	else
		case "$(echo "$line" | cut -f 4)" in
		failed) echo failed ;;
		done) echo unavailable ;;
		*) echo starting ;;
		esac
	fi
}

cmd_list() {
	businesses=$(backend_businesses 2>/dev/null || true)
	printf '%-30s %-12s %-10s %-9s %-11s %s\n' CODE STATE HEALTH PLAN "LAST DAY" NAME
	for code in $(tenants); do
		last_day=$(last_day_of "$code")
		printf '%-30s %-12s %-10s %-9s %-11s %s\n' "$code" "$(state_of "$code")" "$(health_of "$code")" \
			"$(plan_of "$code")" "${last_day:--}" "$(envval POS_TENANT_NAME "$(tenant_file "$code")")"
	done
	used=$(connections_used)
	budget=$(connection_budget)
	room=$(((budget - used) / $(db_pool)))
	[ "$room" -ge 0 ] || room=0
	echo "Database connections: $used of $budget used, room for $room more businesses" \
		"($(db_pool) each, $connection_reserve of POS_PG_MAX_CONNECTIONS kept for operations)"
}

set_state() {
	f=$(tenant_file "$1")
	(
		umask 077
		sed "s/^POS_TENANT_STATE=.*/POS_TENANT_STATE=$2/" "$f" >"$f.tmp"
	)
	mv "$f.tmp" "$f"
	secure_tenant_file "$f"
}

cmd_suspend() {
	code=${1:?usage: tenant.sh suspend <code>}
	require_created "$code"
	set_state "$code" suspended
	apply
	echo "Business '$code' is suspended; its data is kept."
}

# Runs a suspended business again. Callers check require_connections_for before they change anything.
start_business() {
	set_state "$1" active
	ensure_images
	apply
	wait_backend "$1" || die "the backend does not serve '$1'; see: docker compose logs backend"
	copy_plan "$1"
}

cmd_resume() {
	code=${1:?usage: tenant.sh resume <code>}
	require_created "$code"
	if [ "$(state_of "$code")" = "trial-ended" ] || {
		[ "$(plan_of "$code")" = "trial" ] && before "$(last_day_of "$code")" "$(today)"
	}; then
		die "the trial of '$code' has ended. Use one of:
  ./tenant.sh license $code <date|unlimited>
  ./tenant.sh extend-trial $code <date>"
	fi
	[ "$(state_of "$code")" = "active" ] || require_connections_for "$code"
	start_business "$code"
	echo "Business '$code' runs again."
}

cmd_license() {
	code=${1:-}
	until=${2:-}
	[ -n "$code" ] && [ -n "$until" ] || die "usage: tenant.sh license <code> <YYYY-MM-DD|unlimited>"
	require_created "$code"
	if [ "$until" = "unlimited" ]; then
		until=""
	else
		require_future_day "$until"
	fi
	[ "$(state_of "$code")" = "active" ] || require_connections_for "$code"
	set_plan_value "$code" POS_PLAN licensed
	set_plan_value "$code" POS_VALID_UNTIL "$until"
	if [ "$(state_of "$code")" = "active" ]; then
		copy_plan "$code" # the running backend is not touched
	else
		start_business "$code"
	fi
	echo "Business '$code' is licensed ${until:+until }${until:-without end}."
}

cmd_extend_trial() {
	code=${1:-}
	until=${2:-}
	[ -n "$code" ] && [ -n "$until" ] || die "usage: tenant.sh extend-trial <code> <YYYY-MM-DD>"
	require_created "$code"
	[ "$(plan_of "$code")" = "trial" ] || die "'$code' has a licence, not a trial"
	require_future_day "$until"
	[ "$(state_of "$code")" != "trial-ended" ] || require_connections_for "$code"
	set_plan_value "$code" POS_VALID_UNTIL "$until"
	if [ "$(state_of "$code")" = "trial-ended" ]; then
		start_business "$code"
	else
		copy_plan "$code"
	fi
	echo "The trial of '$code' runs until $until."
	[ "$(state_of "$code")" = "active" ] || echo "'$code' is still suspended; run: ./tenant.sh resume $code"
}

cmd_end_trial() {
	code=${1:?usage: tenant.sh end-trial <code>}
	require_created "$code"
	[ "$(plan_of "$code")" = "trial" ] || die "'$code' has a licence, not a trial"
	last_day=$(last_day_of "$code")
	before "$last_day" "$(today)" ||
		die "the trial of '$code' runs until $last_day; to stop it earlier use: ./tenant.sh suspend $code"
	# The page shown from now on is in the business language.
	set_plan_value "$code" POS_LANGUAGE \
		"$(psql_admin -d "$(role_of "$code")" -tA -c 'SELECT language FROM installation_settings WHERE id = 1')"
	set_state "$code" trial-ended
	apply
	echo "The trial of '$code' has ended; its data is kept."
}

cmd_license_link() {
	code=${1:-}
	url=${2:-}
	[ -n "$code" ] && [ -n "$url" ] || die "usage: tenant.sh license-link <code> <url>"
	require_created "$code"
	[ ${#url} -le 500 ] && echo "$url" | grep -Eq '^https://[A-Za-z0-9./?&=_%-]+$' || die "invalid address '$url'"
	[ -f "$(plan_file "$code")" ] || set_plan_value "$code" POS_PLAN licensed
	set_plan_value "$code" POS_LICENSE_URL "$url"
	copy_plan "$code"
}

# One restart of the shared backend: every business is unavailable for its duration, so run this outside opening
# hours. The backend migrates every business's database; a business that fails is named and answers "not available",
# the others run the new version (spec hosted-installations, "Update all businesses").
cmd_update_all() {
	if [ "${1:-}" != "--no-pull" ]; then
		git -C ../.. pull --ff-only
	fi
	ensure_images --rebuild
	generate
	dc up -d --remove-orphans postgres web backup
	# Always one restart, also when the image did not change: the backend migrates every database when it starts.
	dc up -d --force-recreate backend
	sync_portal
	reload_caddy
	wait_healthy backend || die "the backend does not start; see: docker compose logs backend"
	failed=""
	for code in $(tenants); do
		runs "$code" || continue
		if wait_backend "$code" && https_health "$code"; then
			echo "  $code: healthy"
		else
			echo "  $code: FAILED (see: docker compose logs backend | grep '\[$code\]')" >&2
			failed="$failed $code"
		fi
	done
	if [ -n "$failed" ]; then
		echo "update failed for:$failed" >&2
		exit 1
	fi
	echo "all businesses updated"
}

cmd_backup() {
	if [ -n "${1:-}" ]; then
		require_created "$1"
	fi
	dc exec -T backup /scripts/backup.sh ${1:+"$1"}
}

# The business is not available while its database and images are replaced; the others go on (spec
# hosted-installations, "Restore while others work"). State "restoring" makes the backend close the business's pool,
# so the restore can replace the database.
cmd_restore() {
	code=${1:-}
	stamp=${2:-}
	[ -n "$code" ] && [ -n "$stamp" ] || die "usage: tenant.sh restore <code> <stamp>, e.g. 2026-11-30_0330"
	require_created "$code"
	dc exec -T backup /scripts/restore.sh "$code" "$stamp" --check
	previous=$(state_of "$code")
	set_state "$code" restoring
	apply
	if dc exec -T backup /scripts/restore.sh "$code" "$stamp"; then
		status=0
	else
		status=1
	fi
	set_state "$code" "$previous"
	apply
	if runs "$code"; then
		wait_backend "$code" || die "the backend does not serve '$code' after the restore"
	fi
	copy_plan "$code" # the plan is not part of a restore
	[ $status -eq 0 ] || die "restore of '$code' failed; the database was left unchanged"
	echo "Business '$code' restored from $stamp."
}

# One-time move from one backend per business to the shared backend (change share-hosted-backend, design D7): back up
# every business, copy each image volume images-<code> into images/<code>, stop the old backends and start the shared
# one. The old image volumes stay until --cleanup; see docs/cloud-operations.md for the way back.
cmd_migrate_to_shared() {
	project=paynesh-cloud
	if [ "${1:-}" = "--cleanup" ]; then
		! per_business_backends || die "the server still runs one backend per business; run migrate-to-shared first"
		for volume in $(docker volume ls -q --filter "name=^${project}_images-"); do
			docker volume rm "$volume" >/dev/null
			echo "removed $volume"
		done
		return 0
	fi
	per_business_backends || die "this server already runs the shared backend"
	old() {
		docker compose --env-file .env -f compose.yml -f compose.tenants.yml "$@"
	}
	echo "backing up every business ..."
	old exec -T backup /scripts/backup.sh || die "the backup failed; nothing was changed"
	ensure_images --rebuild
	# The volume "images" of the new layout, labelled as Compose would create it.
	docker volume inspect "${project}_images" >/dev/null 2>&1 ||
		docker volume create --label com.docker.compose.project=$project --label com.docker.compose.volume=images \
			"${project}_images" >/dev/null
	for code in $(tenants); do
		secure_tenant_file "$(tenant_file "$code")"
		[ -n "$(docker volume ls -q --filter "name=^${project}_images-$code\$")" ] || continue
		echo "copying the images of $code ..."
		docker run --rm --user 0 --entrypoint sh -v "${project}_images-$code:/from:ro" -v "${project}_images:/to" \
			paynesh-cloud-backend:latest -c "rm -rf /to/$code && mkdir /to/$code && cp -a /from/. /to/$code/" ||
			die "copying the images of '$code' failed; the old backends still run"
	done
	echo "stopping the backends of every business ..."
	old stop $(old config --services | grep '^backend-') >/dev/null 2>&1 || true
	mv compose.tenants.yml compose.tenants.yml.before-shared
	generate
	dc up -d --remove-orphans postgres web backup backend
	sync_portal
	reload_caddy
	wait_healthy backend || die "the shared backend does not start; see: docker compose logs backend"
	reload_backend
	failed=""
	for code in $(tenants); do
		runs "$code" || continue
		if wait_backend "$code" && https_health "$code"; then
			echo "  $code: healthy"
		else
			echo "  $code: FAILED" >&2
			failed="$failed $code"
		fi
	done
	[ -z "$failed" ] || die "moved, but not served:$failed (the old image volumes are kept)"
	echo "All businesses run on the shared backend. After checking them, remove the old image volumes with:"
	echo "  ./tenant.sh migrate-to-shared --cleanup"
}

command=${1:-}
[ $# -gt 0 ] && shift
case "$command" in
create | suspend | resume | update-all | backup | restore | generate | license | extend-trial | end-trial | license-link | \
	migrate-to-shared)
	lock
	;;
esac
[ "$command" = list ] || ensure_tenants_gid
if [ "$command" != migrate-to-shared ] && per_business_backends; then
	die "this server still runs one backend per business; run first: ./tenant.sh migrate-to-shared"
fi

case "$command" in
create) cmd_create "$@" ;;
list) cmd_list ;;
suspend) cmd_suspend "$@" ;;
resume) cmd_resume "$@" ;;
license) cmd_license "$@" ;;
extend-trial) cmd_extend_trial "$@" ;;
end-trial) cmd_end_trial "$@" ;;
license-link) cmd_license_link "$@" ;;
update-all) cmd_update_all "$@" ;;
backup) cmd_backup "$@" ;;
restore) cmd_restore "$@" ;;
generate) cmd_generate ;;
migrate-to-shared) cmd_migrate_to_shared "$@" ;;
*) sed -n '2,/^$/s/^# \{0,1\}//p' "$0" | sed '/^set /d' >&2; exit 2 ;;
esac
