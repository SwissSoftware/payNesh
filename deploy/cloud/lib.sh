# Shared by tenant.sh and signup.sh, which source it after changing to this directory.

die() {
	echo "$(basename "$0"): $*" >&2
	exit 1
}

[ -f .env ] || die "deploy/cloud/.env is missing; copy .env.example and fill it in"

# Value of KEY in an env file (no sourcing: values may contain spaces), without surrounding double quotes.
envval() {
	sed -n "s/^$1=//p" "$2" | tail -n 1 | sed 's/^"\(.*\)"$/\1/'
}

# Waits up to 15 minutes for other changing commands; released when this process ends.
locked=false
lock() {
	$locked && return 0
	exec 9>.lock
	if command -v flock >/dev/null 2>&1; then
		flock -w "${POS_LOCK_WAIT:-900}" 9
	else
		lockf -s -t "${POS_LOCK_WAIT:-900}" 9 # macOS, for trial setups
	fi || die "another tenant.sh command is still running; nothing was changed"
	locked=true
}

domain=$(envval POS_CLOUD_DOMAIN .env)
[ -n "$domain" ] || die "POS_CLOUD_DOMAIN is not set in .env"

dc() {
	docker compose --env-file .env -f compose.yml -f compose.tenants.yml "$@"
}

role_of() {
	echo "pos_$(echo "$1" | tr '-' '_')"
}

tenant_file() {
	echo "tenants/$1.env"
}

tenants() {
	for f in tenants/*.env; do
		[ -f "$f" ] && basename "$f" .env
	done
	return 0
}

state_of() {
	envval POS_TENANT_STATE "$(tenant_file "$1")"
}

# Backend of a business: "shared" (one backend for many businesses) or "dedicated" (its own). Businesses created
# before there was a choice have no value and keep their own backend (change shared-backend-for-hosted-businesses,
# design D9).
backend_of() {
	_sh_kind=$(envval POS_BACKEND "$(tenant_file "$1")")
	echo "${_sh_kind:-dedicated}"
}

# Compose service that serves a business.
service_of() {
	if [ "$(backend_of "$1")" = shared ]; then
		echo backend-shared
	else
		echo "backend-$1"
	fi
}

# Whether any business, in whatever state, belongs to the shared backend.
any_shared() {
	for t in $(tenants); do
		[ "$(backend_of "$t")" = shared ] && return 0
	done
	return 1
}

# State of a business in the shared backend, asked inside the container like Caddy would (change
# shared-backend-for-hosted-businesses, design D5): ready, starting (being loaded), failed (could not be loaded),
# removing, unknown (not loaded), or stopped (no shared backend running).
shared_state() {
	[ -n "$(dc ps -q backend-shared 2>/dev/null)" ] || {
		echo stopped
		return
	}
	# BusyBox wget prints the answer's headers with -S, also for an error status.
	_sh_answer=$(dc exec -T backend-shared wget -S -O /dev/null --header "X-Paynesh-Business: $1" \
		http://127.0.0.1:8081/health 2>&1 || true)
	_sh_code=$(echo "$_sh_answer" | sed -n 's/.*HTTP\/[0-9.]* \([0-9][0-9][0-9]\).*/\1/p' | tail -n 1)
	case "$_sh_code" in
	200) echo ready ;;
	404) echo unknown ;;
	503)
		_sh_state=$(echo "$_sh_answer" | sed -n 's/^ *X-Paynesh-Business-State: *\([a-z]*\).*/\1/p' | tail -n 1)
		# A loaded business whose database does not answer has no state header.
		echo "${_sh_state:-failed}"
		;;
	*) echo starting ;; # the backend itself is not up yet
	esac
}

# Health of a business like service_health: healthy, starting, unhealthy, or stopped.
business_health() {
	if [ "$(backend_of "$1")" = shared ]; then
		case "$(shared_state "$1")" in
		ready) echo healthy ;;
		starting) echo starting ;;
		unknown | stopped) echo stopped ;;
		*) echo unhealthy ;;
		esac
	else
		service_health "backend-$1"
	fi
}

plan_file() {
	echo "tenants/$1.plan"
}

plan_of() {
	plan=""
	[ ! -f "$(plan_file "$1")" ] || plan=$(envval POS_PLAN "$(plan_file "$1")")
	echo "${plan:-licensed}"
}

last_day_of() {
	[ ! -f "$(plan_file "$1")" ] || envval POS_VALID_UNTIL "$(plan_file "$1")"
}

# Sets KEY in the plan file of a business, keeping the other values.
set_plan_value() {
	f=$(plan_file "$1")
	(
		umask 077
		{
			[ ! -f "$f" ] || grep -v "^$2=" "$f" || true
			echo "$2=$3"
		} >"$f.tmp"
	)
	mv "$f.tmp" "$f"
}

# --- dates (YYYY-MM-DD, local time of the businesses)

# Date and time. Trial setups may pretend another one with POS_TEST_NOW="2027-04-01 05:10".
now() {
	case "$domain" in
	*.test) [ -z "${POS_TEST_NOW:-}" ] || {
		echo "$POS_TEST_NOW"
		return
	} ;;
	esac
	TZ=Europe/Zurich date '+%Y-%m-%d %H:%M'
}

today() {
	now | cut -d ' ' -f 1
}

# add_days <date> <days>; POSIX is part of perl-base, so this works on minimal servers too.
add_days() {
	TZ=UTC perl -MPOSIX=strftime,mktime -e '($y, $m, $d) = split /-/, $ARGV[0];
		print strftime("%Y-%m-%d", gmtime(mktime(0, 0, 12, $d + $ARGV[1], $m - 1, $y - 1900)))' -- "$1" "$2"
}

valid_date() {
	echo "$1" | grep -Eq '^20[0-9]{2}-[0-9]{2}-[0-9]{2}$' && [ "$(add_days "$1" 0)" = "$1" ]
}

# Whether the first date is before the second.
before() {
	[ "$(echo "$1" | tr -d -)" -lt "$(echo "$2" | tr -d -)" ]
}

require_future_day() {
	valid_date "$1" || die "invalid date '$1'; use YYYY-MM-DD"
	! before "$1" "$(today)" || die "$1 has already passed; nothing was changed"
}

# --- containers

# Health of the container of a service: healthy, starting, unhealthy, or stopped.
service_health() {
	id=$(dc ps -q "$1" 2>/dev/null || true)
	[ -n "$id" ] || {
		echo "stopped"
		return
	}
	docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$id"
}

wait_healthy() {
	i=0
	while [ $i -lt 90 ]; do
		[ "$(service_health "$1")" = "healthy" ] && return 0
		sleep 2
		i=$((i + 1))
	done
	return 1
}

# Waits until a business of the shared backend is ready (0), or until it failed to load or did not get ready within
# POS_SHARED_WAIT seconds (1). Loading migrates its database, so it may take a while.
wait_shared() {
	wait_healthy backend-shared || return 1
	_sh_i=0
	_sh_limit=$((${POS_SHARED_WAIT:-180} / 2))
	while [ $_sh_i -lt $_sh_limit ]; do
		case "$(shared_state "$1")" in
		ready) return 0 ;;
		failed) return 1 ;;
		esac
		sleep 2
		_sh_i=$((_sh_i + 1))
	done
	return 1
}

# Waits until the shared backend no longer serves a business (it re-reads its registry every 5 seconds).
wait_shared_gone() {
	_sh_i=0
	while [ $_sh_i -lt 30 ]; do
		case "$(shared_state "$1")" in
		unknown | stopped) return 0 ;;
		esac
		sleep 1
		_sh_i=$((_sh_i + 1))
	done
	return 1
}

wait_postgres() {
	i=0
	until dc exec -T postgres pg_isready -U postgres >/dev/null 2>&1; do
		i=$((i + 1))
		[ $i -lt 60 ] || die "PostgreSQL does not start; see: docker compose logs postgres"
		sleep 2
	done
}

psql_admin() {
	dc exec -T postgres psql -v ON_ERROR_STOP=1 -q -U postgres "$@"
}

# --- registration service (change add-registration-and-trial, design D10)

# Values that registration needs and .env does not have, one per line.
missing_signup_values() {
	required="POS_SIGNUP_OPERATOR_EMAIL POS_SIGNUP_TERMS_URL POS_SIGNUP_PRIVACY_URL POS_SIGNUP_TERMS_VERSION
		POS_SIGNUP_SECRET POS_PORTAL_DB_PASSWORD POS_SMTP_HOST POS_SMTP_FROM"
	[ "$(envval POS_SMTP_AUTH .env)" = "false" ] || required="$required POS_SMTP_USER POS_SMTP_PASSWORD"
	for key in $required; do
		[ -n "$(envval "$key" .env)" ] || echo "$key"
	done
}

# Registration runs only if it is switched on and complete (spec "Registration can be switched off").
signup_on() {
	[ "$(envval POS_SIGNUP_ENABLED .env)" = "true" ] && [ -z "$(missing_signup_values)" ]
}

# Commands for all services then include the registration service.
if signup_on; then
	export COMPOSE_PROFILES=signup
fi
