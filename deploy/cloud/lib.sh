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
	docker compose --env-file .env -f compose.yml "$@"
}

# Defaults of the .env values for the backend (change tune-hosted-backend-resources, design D1-D3).
default_db_pool=3

# Before change share-hosted-backend, tenant.sh generated one backend per business into compose.tenants.yml.
per_business_backends() {
	[ -f compose.tenants.yml ] && grep -q '^  backend-' compose.tenants.yml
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

# --- database connections (change tune-hosted-backend-resources, design D2)

# Connections kept free for the backup, psql_admin, the registration service and PostgreSQL's superuser reserve.
connection_reserve=20

db_pool() {
	conn_value=$(envval POS_BACKEND_DB_POOL .env)
	echo "${conn_value:-$default_db_pool}"
}

# Connections the businesses may use: max_connections without the reserve.
connection_budget() {
	conn_value=$(envval POS_PG_MAX_CONNECTIONS .env)
	echo $((${conn_value:-300} - connection_reserve))
}

# Connections of the businesses that run or are being created, without the one given.
connections_used() {
	conn_count=0
	for conn_code in $(tenants); do
		[ "$conn_code" != "${1:-}" ] || continue
		case "$(state_of "$conn_code")" in
		active | creating) conn_count=$((conn_count + 1)) ;;
		esac
	done
	echo $((conn_count * $(db_pool)))
}

# Whether the business given (new or not running) still fits next to the running ones.
connections_left_for() {
	[ $(($(connections_used "$1") + $(db_pool))) -le "$(connection_budget)" ]
}

require_connections_for() {
	connections_left_for "$1" ||
		die "server full: no database connections left (raise POS_PG_MAX_CONNECTIONS or lower POS_BACKEND_DB_POOL); nothing was changed"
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

# --- the shared backend (change share-hosted-backend, design D3)

# GET or POST on the management port inside the backend container; no network exposes that port.
backend_internal() {
	if [ "${2:-}" = post ]; then
		dc exec -T backend wget -q -O - --post-data= "http://127.0.0.1:8091$1"
	else
		dc exec -T backend wget -q -O - "http://127.0.0.1:8091$1"
	fi
}

# One line per business: code, state, served (yes/no), migration, connections (in use/open/max), migration error.
backend_businesses() {
	backend_internal /internal/businesses.txt
}

# The backend reads tenants/*.env again; without a running backend there is nothing to tell. A backend that is still
# starting is waited for (3 minutes at most).
reload_backend() {
	[ -n "$(dc ps -q backend 2>/dev/null)" ] || return 0
	i=0
	until backend_internal /internal/businesses/reload post >/dev/null 2>&1; do
		i=$((i + 1))
		[ $i -lt 90 ] || die "the backend does not answer; see: docker compose logs backend"
		sleep 2
	done
}

# Waits until the backend serves the business, i.e. its database is migrated. Fails at once when the migration
# failed, after 3 minutes otherwise.
wait_business() {
	i=0
	while [ $i -lt 90 ]; do
		line=$(backend_businesses 2>/dev/null | awk -F '\t' -v code="$1" '$1 == code')
		case "$(echo "$line" | cut -f 3,4)" in
		"yes	done") return 0 ;;
		*"	failed")
			echo "$(basename "$0"): migration of '$1' failed: $(echo "$line" | cut -f 6)" >&2
			return 1
			;;
		esac
		sleep 2
		i=$((i + 1))
	done
	return 1
}

# The registry files hold the database passwords: readable by the operator and by the group the backend container
# joins (POS_TENANTS_GID, compose.yml "group_add"). Without a value in .env, the first tenant.sh command writes one
# there, so that every docker compose call starts the backend with the same group: as root the otherwise unused group
# 10001, otherwise the operator's own group (trial setups).
ensure_tenants_gid() {
	[ -f .env ] && [ -z "$(envval POS_TENANTS_GID .env)" ] || return 0
	if [ "$(id -u)" = 0 ]; then gid=10001; else gid=$(id -g); fi
	# Written into the existing file, so that owner and mode stay.
	env=$(grep -v '^POS_TENANTS_GID=' .env)
	printf '%s\nPOS_TENANTS_GID=%s\n' "$env" "$gid" >.env
}

secure_tenant_file() {
	chgrp "$(envval POS_TENANTS_GID .env)" "$1"
	chmod 640 "$1"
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
