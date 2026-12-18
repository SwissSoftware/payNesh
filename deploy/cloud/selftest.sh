#!/bin/sh
# Self-test of the hosted setup (change cloud-hosting, task 4.6). For CI and local trials only: it needs
# POS_CLOUD_DOMAIN ending in ".test" and POS_CADDY_GLOBAL=local_certs in .env, and creates the businesses
# "baeren", "sonne", "linde" and "tanne", and by registration "ahorn", "buche", "eiche" and "erle", unless they exist. E-mails go to a
# Mailpit container, and the registration values in .env are set to test values. "tanne" and "eiche" get a backend of
# their own, the others are served by the shared backend (change shared-backend-for-hosted-businesses). Remove the
# trial with:
#   docker compose --env-file .env -f compose.yml -f compose.tenants.yml --profile signup down -v
#   rm -rf tenants/*.env tenants/*.plan caddy/*.caddy caddy/*.portal compose.tenants.yml backups .caddy-root.crt .create-*.log
set -eu

cd "$(dirname "$0")"

envval() {
	sed -n "s/^$1=//p" "$2" | tail -n 1
}

domain=$(envval POS_CLOUD_DOMAIN .env)
case "$domain" in
*.test) ;;
*) echo "selftest.sh: only for a trial setup (POS_CLOUD_DOMAIN must end in .test)" >&2; exit 1 ;;
esac
case "$(envval POS_CADDY_GLOBAL .env)" in
*local_certs*) ;;
*) echo "selftest.sh: POS_CADDY_GLOBAL must be local_certs" >&2; exit 1 ;;
esac

dc() {
	docker compose --env-file .env -f compose.yml -f compose.tenants.yml "$@"
}

fail() {
	echo "SELFTEST FAILED: $*" >&2
	exit 1
}

ok() {
	echo "ok - $*"
}

# HTTPS to this machine with Caddy's own root certificate.
req() {
	curl -sS --max-time 10 --cacert .caddy-root.crt --connect-to "::127.0.0.1:" "$@"
}

status() {
	req -o /dev/null -w '%{http_code}' "$@"
}

login() {
	status -X POST -H 'Content-Type: application/json' \
		-d "{\"username\":\"admin\",\"pin\":\"$2\"}" "https://$1.$domain/api/auth/login"
}

# Container of a service; empty when it does not run or does not exist.
cid() {
	dc ps -q "$1" 2>/dev/null || true
}

# The selftest's businesses are created with the default of .env, which must be shared.
case "$(envval POS_DEFAULT_BACKEND .env)" in
"" | shared) ;;
*) fail "selftest.sh needs POS_DEFAULT_BACKEND=shared (or unset) in .env" ;;
esac

# --- generated files for no, one and several shared businesses (without containers)

gen=$(mktemp -d)
cp tenant.sh lib.sh .env "$gen/"
mkdir "$gen/tenants" "$gen/caddy"
fake() { # fake <code> <state> [shared|dedicated]: a registry file in the trial copy
	{
		echo "POS_TENANT_NAME=$1"
		echo "POS_TENANT_STATE=$2"
		echo "POS_DB_PASSWORD=pw-$1"
		[ -z "${3:-}" ] || echo "POS_BACKEND=$3"
	} >"$gen/tenants/$1.env"
}
generate_copy() {
	(cd "$gen" && sh ./tenant.sh generate >/dev/null 2>&1) || fail "tenant.sh generate in the trial copy"
}
fake alt active
generate_copy
grep -q '^  backend-alt:' "$gen/compose.tenants.yml" || fail "no backend for a business without POS_BACKEND"
grep -q 'backend-shared' "$gen/compose.tenants.yml" "$gen/caddy/alt.caddy" && fail "a shared backend without shared businesses"
[ ! -e "$gen/tenants/shared.json" ] || fail "a registry of the shared backend without shared businesses"
fake eins active shared
generate_copy
for line in '^  backend-shared:' '^      POS_TENANCY: shared' '^      POS_TENANTS_FILE: /registry/shared.json' \
	"^      POS_CLOUD_DOMAIN: $domain\$" '^      POS_PRINTING_DIRECT: "false"' '^      POS_API_DOCS: "false"' \
	'mem_limit: ${POS_SHARED_BACKEND_MEMORY:-1536m}' '^      - images-shared:/data/images' \
	'^      - ./tenants/shared.json:/registry/shared.json:ro' '^      - images-shared:/images-shared'; do
	grep -q "$line" "$gen/compose.tenants.yml" || fail "generated shared backend lacks: $line"
done
grep -q '^  backend-eins:' "$gen/compose.tenants.yml" && fail "a shared business got a backend of its own"
grep -q 'reverse_proxy backend-shared:8081' "$gen/caddy/eins.caddy" &&
	grep -q 'header_up X-Paynesh-Business eins' "$gen/caddy/eins.caddy" || fail "Caddy site of a shared business"
fake zwei active shared
fake drei suspended shared
generate_copy
[ "$(grep -c '^  backend-shared:' "$gen/compose.tenants.yml")" = 1 ] || fail "not exactly one shared backend"
grep -q '"code": "eins"' "$gen/tenants/shared.json" && grep -q '"code": "zwei"' "$gen/tenants/shared.json" ||
	fail "running shared businesses missing in the registry"
grep -q '"code": "drei"\|"code": "alt"' "$gen/tenants/shared.json" && fail "a suspended or dedicated business in the registry"
grep -q '"dbPassword": "pw-zwei"' "$gen/tenants/shared.json" || fail "database access in the registry"
[ "$(ls -l "$gen/tenants/shared.json" | cut -c1-10)" = "-rw-------" ] || fail "mode of the registry"
rm -rf "$gen"
ok "the shared backend, its registry and Caddy sites are generated for no, one and several shared businesses"

# --- create

# Both at the same time: the lock makes them run one after the other.
pids=""
for code in baeren sonne; do
	[ -f "tenants/$code.env" ] && continue
	name=$([ $code = baeren ] && echo "Restaurant Bären" || echo "Gasthof Sonne")
	./tenant.sh create "$code" "$name" >".create-$code.log" 2>&1 &
	pids="$pids $!"
done
for pid in $pids; do
	wait "$pid" || { cat .create-*.log; fail "one of two parallel create calls failed"; }
done
baeren_pin=$(sed -n 's/.*one-time PIN \([0-9][0-9]*\).*/\1/p' .create-baeren.log | tail -n 1)
sonne_pin=$(sed -n 's/.*one-time PIN \([0-9][0-9]*\).*/\1/p' .create-sonne.log | tail -n 1)
[ -n "$baeren_pin" ] && [ -n "$sonne_pin" ] || fail "no one-time PIN printed"
ok "two businesses created by parallel calls"

./tenant.sh list | grep -Eq '^baeren +active +shared +healthy ' && ./tenant.sh list | grep -Eq '^sonne +active +shared ' ||
	fail "new businesses are not in the shared backend"
[ -n "$(cid backend-shared)" ] && [ -z "$(cid backend-baeren)$(cid backend-sonne)" ] ||
	fail "baeren and sonne do not run in the shared backend alone"
[ "$(ls -l tenants/shared.json | cut -c1-10)" = "-rw-------" ] || fail "mode of tenants/shared.json"
grep -q '"code": "baeren"' tenants/shared.json && grep -q '"code": "sonne"' tenants/shared.json ||
	fail "tenants/shared.json lacks baeren or sonne"
ok "new businesses run in the shared backend"

# --- reachability and certificates

for code in baeren sonne; do
	req "https://$code.$domain/api/health" | grep -q '"UP"' || fail "$code health over HTTPS"
	[ "$(status "https://$code.$domain/")" = 200 ] || fail "$code web app"
done
ok "both answer over HTTPS with a certificate from the server's CA"

[ "$(curl -sS -o /dev/null -w '%{http_code}' --connect-to '::127.0.0.1:' "http://baeren.$domain/")" = 308 ] ||
	fail "HTTP is not redirected to HTTPS"
ok "HTTP redirects to HTTPS"

if req -o /dev/null "https://nobody.$domain/" 2>/dev/null; then
	fail "an unknown subdomain answered"
fi
ok "unknown subdomain gets no answer"

req "https://baeren.$domain/api/installation" | grep -q '"businessName":"Restaurant Bären"' || fail "business name of baeren"
req "https://sonne.$domain/api/installation" | grep -q '"businessName":"Gasthof Sonne"' || fail "business name of sonne"
ok "business name without login"

req -H 'X-Paynesh-Business: sonne' "https://baeren.$domain/api/installation" | grep -q 'Restaurant Bären' ||
	fail "a business header from the client reached another business"
ok "the business comes from the subdomain, not from a header the client sends"

[ "$(status "https://baeren.$domain/api/v3/api-docs")" != 200 ] || fail "API description is public"
ok "API description not public"

# --- separation

[ "$(login baeren "$baeren_pin")" = 200 ] || fail "admin login at baeren"
[ "$(login sonne "$baeren_pin")" = 401 ] || fail "baeren's admin PIN works at sonne"
ok "login does not cross businesses"

pw=$(envval POS_DB_PASSWORD tenants/baeren.env)
if dc exec -T -e PGPASSWORD="$pw" postgres psql -h 127.0.0.1 -U pos_baeren -d pos_sonne -c 'SELECT 1' >/dev/null 2>&1; then
	fail "role pos_baeren can connect to pos_sonne"
fi
dc exec -T -e PGPASSWORD="$pw" postgres psql -h 127.0.0.1 -U pos_baeren -d pos_baeren -c 'SELECT 1' >/dev/null ||
	fail "role pos_baeren cannot connect to its own database"
ok "each database role reaches only its own database"

./tenant.sh create baeren "Again" >/dev/null 2>&1 && fail "duplicate code accepted"
./tenant.sh create "Bären 1" "Invalid" >/dev/null 2>&1 && fail "invalid code accepted"
ok "duplicate and invalid codes rejected"

nl='
'
for name in 'Bar $HOME' 'Bar "Eck"' 'Bar \ Eck' "Bar${nl}Eck" 'Bar # Eck' '   '; do
	./tenant.sh create unsafe "$name" >/dev/null 2>&1 && fail "unsafe name accepted: $name"
	[ ! -f tenants/unsafe.env ] || fail "unsafe name left a registry file: $name"
	[ -z "$(dc exec -T postgres psql -U postgres -tAc "SELECT 1 FROM pg_roles WHERE rolname = 'pos_unsafe'")" ] ||
		fail "unsafe name left a database role: $name"
done
ok "unsafe names rejected without creating anything"

[ "$(dc exec -T postgres psql -U postgres -tAc 'SHOW max_connections')" = 300 ] || fail "max_connections"
ok "PostgreSQL accepts 300 connections"

# --- continue a stopped creation

if [ ! -f tenants/linde.env ]; then
	# A docker command that fails when the backends are started, right after the database step.
	shim=$(mktemp -d)
	cat >"$shim/docker" <<-EOF
	#!/bin/sh
	case "\$*" in *" up -d --remove-orphans "*) echo "stopped by selftest.sh" >&2; exit 1 ;; esac
	exec "$(command -v docker)" "\$@"
	EOF
	chmod +x "$shim/docker"
	shared_id=$(cid backend-shared)
	PATH="$shim:$PATH" ./tenant.sh create linde "'s Lindli (Bar & Café)" >.create-linde.log 2>&1 &&
		fail "create succeeded although the start failed"
	rm -rf "$shim"
	grep -q -- '--continue linde' .create-linde.log || fail "the stopped creation does not say how to continue"
	[ "$(envval POS_TENANT_STATE tenants/linde.env)" = creating ] || fail "state after a stopped creation"
	./tenant.sh create linde "Again" >/dev/null 2>&1 && fail "create without --continue accepted for a stopped one"
	./tenant.sh create --continue linde >.create-linde.log 2>&1 &
	pid=$!
	while kill -0 $pid 2>/dev/null; do
		[ "$(status "https://baeren.$domain/api/installation")" = 200 ] || fail "baeren did not answer while linde was created"
		sleep 1
	done
	wait $pid || { cat .create-linde.log; fail "create --continue"; }
	linde_pin=$(sed -n 's/.*one-time PIN \([0-9][0-9]*\).*/\1/p' .create-linde.log | tail -n 1)
	[ "$(login linde "$linde_pin")" = 200 ] || fail "admin login at linde after --continue"
	req "https://linde.$domain/api/installation" | grep -q "'s Lindli (Bar & Café)" || fail "business name of linde"
	[ "$(cid backend-shared)" = "$shared_id" ] || fail "creating linde restarted the shared backend"
fi
./tenant.sh create --continue linde >/dev/null 2>&1 && fail "--continue accepted for a finished business"
ok "a stopped creation is continued to a working login"

# --- suspend and resume

shared_id=$(cid backend-shared)
./tenant.sh suspend sonne >/dev/null
grep -q '"code": "sonne"' tenants/shared.json && fail "a suspended business stays in tenants/shared.json"
[ "$(status "https://sonne.$domain/api/installation")" = 503 ] || fail "suspended business does not answer 503"
[ "$(status "https://sonne.$domain/")" = 503 ] || fail "suspended business does not show the page"
[ "$(status "https://baeren.$domain/api/installation")" = 200 ] || fail "baeren affected by suspending sonne"
./tenant.sh resume sonne >/dev/null
req "https://sonne.$domain/api/installation" | grep -q 'Gasthof Sonne' || fail "sonne data lost after resume"
[ "$(cid backend-shared)" = "$shared_id" ] || fail "suspend or resume restarted the shared backend"
ok "suspend and resume keep the data and leave the shared backend running"

# --- plan, trial and licence (change add-registration-and-trial)

./tenant.sh list | grep -Eq '^sonne +active +shared +healthy +licensed +- +Gasthof Sonne$' ||
	fail "a business without a plan file is not listed as licensed"
ok "a business without a plan file is licensed"

# GET /admin/license at tanne as admin
license_of_tanne() {
	token=$(req -X POST -H 'Content-Type: application/json' -d '{"username":"admin","pin":"482913"}' \
		"https://tanne.$domain/api/auth/login" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
	req -H "Authorization: Bearer $token" "https://tanne.$domain/api/admin/license"
}

day() { # days from today
	perl -MPOSIX=strftime -e '$ENV{TZ} = "Europe/Zurich"; @t = localtime; $t[3] += $ARGV[0]; $t[2] = 12;
		print strftime("%Y-%m-%d", @t)' -- "$1"
}

if [ ! -f tenants/tanne.env ]; then
	pin_hash=$(sed -n 's/^hash=//p' ../../backend/src/test/resources/pin-hash-vector.properties)
	echo "not a hash" | ./tenant.sh create tanne "Café Tanne" --admin-pin-hash-stdin >/dev/null 2>&1 &&
		fail "invalid PIN hash accepted"
	[ ! -f tenants/tanne.env ] || fail "invalid PIN hash left a registry file"
	echo "$pin_hash" | ./tenant.sh create tanne "Café Tanne" --dedicated --trial 30 --language fr --admin-pin-hash-stdin \
		>.create-tanne.log 2>&1 || { cat .create-tanne.log; fail "create --trial"; }
	log_pin=$(dc logs --no-log-prefix backend-tanne 2>&1 | sed -n 's/.*One-time PIN: \([0-9][0-9]*\).*/\1/p' | tail -n 1)
	[ -n "$log_pin" ] || fail "no PIN in the log of tanne"
	[ "$(login tanne 482913)" = 200 ] || fail "login at tanne with the given PIN"
	[ "$(login tanne "$log_pin")" = 401 ] || fail "login at tanne with the PIN from the log"
	grep -q "$log_pin" .create-tanne.log && fail "the PIN from the log was printed"
	ok "a trial is created with the given admin PIN"

	req "https://tanne.$domain/api/installation" | grep -q '"language":"fr"' || fail "language of tanne"
	last=$(day 30)
	./tenant.sh list | grep -Eq "^tanne +active +dedicated +healthy +trial +$last +Café Tanne" || fail "tanne in the list"
	./tenant.sh license-link tanne "https://$domain/licence?b=tanne&t=abc" >/dev/null
	license_of_tanne | grep -q "\"plan\":\"trial\",\"validUntil\":\"$last\",\"remainingDays\":30,\"licenseUrl\":\"https://$domain/licence?b=tanne&t=abc\"" ||
		fail "licence status of tanne"
	ok "plan, last day, language and licence link reach the installation"

	# A business created before the shared backend has no POS_BACKEND: it keeps its own.
	id=$(cid backend-tanne)
	grep -v '^POS_BACKEND=' tenants/tanne.env >tenants/tanne.env.tmp
	chmod 600 tenants/tanne.env.tmp
	mv tenants/tanne.env.tmp tenants/tanne.env
	./tenant.sh list | grep -Eq '^tanne +active +dedicated +healthy ' || fail "a business without POS_BACKEND is not dedicated"
	./tenant.sh generate
	dc up -d >/dev/null 2>&1
	[ "$(cid backend-tanne)" = "$id" ] || fail "a business without POS_BACKEND got another backend"
	ok "a business without POS_BACKEND keeps its own backend"

	./tenant.sh end-trial tanne >/dev/null 2>&1 && fail "a running trial was ended"
	POS_TEST_NOW="$last 23:00" ./tenant.sh end-trial tanne >/dev/null 2>&1 && fail "a trial was ended on its last day"
	after="$(day 31) 05:10"
	POS_TEST_NOW="$after" ./tenant.sh end-trial tanne >/dev/null 2>&1 || fail "end-trial"
	[ "$(status "https://tanne.$domain/api/installation")" = 503 ] || fail "an ended trial does not answer 503"
	req "https://tanne.$domain/api/installation" | grep -q '"code":"trial_ended"' || fail "code of an ended trial"
	[ "$(status "https://tanne.$domain/")" = 503 ] || fail "an ended trial does not show the page"
	req "https://tanne.$domain/" | grep -q 'La période d’essai est terminée' || fail "page of an ended trial"
	[ "$(status "https://sonne.$domain/api/installation")" = 200 ] || fail "sonne affected by the end of the trial"
	./tenant.sh resume tanne >.create-tanne.log 2>&1 && fail "an ended trial was resumed"
	grep -q 'extend-trial tanne' .create-tanne.log || fail "resume does not name the commands for an ended trial"
	[ "$(status "https://tanne.$domain/api/installation")" = 503 ] || fail "tanne runs after the refused resume"
	ok "an ended trial answers 503 with its own code and page and cannot be resumed"

	./tenant.sh extend-trial tanne "$(day -1)" >/dev/null 2>&1 && fail "extension to a past date accepted"
	./tenant.sh license tanne 2027-02-30 >/dev/null 2>&1 && fail "impossible date accepted"
	./tenant.sh extend-trial tanne "$(day 14)" >/dev/null 2>&1 || fail "extend-trial"
	[ "$(login tanne 482913)" = 200 ] || fail "login after extending the trial"
	license_of_tanne | grep -q '"remainingDays":14' || fail "last day after extending the trial"
	ok "extending an ended trial makes it reachable again"

	stamp=$(./tenant.sh backup tanne | sed -n 's/.*backup paynesh-tanne-\([0-9_-]*\) written.*/\1/p')
	id=$(dc ps -q backend-tanne)
	./tenant.sh license tanne "$(day -1)" >/dev/null 2>&1 && fail "licence until a past date accepted"
	./tenant.sh license tanne unlimited >/dev/null || fail "license"
	./tenant.sh generate
	dc up -d >/dev/null 2>&1
	[ "$(dc ps -q backend-tanne)" = "$id" ] || fail "the licence recreated the running backend"
	license_of_tanne | grep -q '"plan":"licensed","validUntil":null' || fail "licence not visible in the installation"
	./tenant.sh extend-trial tanne "$(day 14)" >/dev/null 2>&1 && fail "trial extension of a licensed business accepted"
	ok "a licence is activated without touching the running backend"

	./tenant.sh restore tanne "$stamp" >/dev/null 2>&1 || fail "restore of tanne"
	license_of_tanne | grep -q '"plan":"licensed","validUntil":null' || fail "the restore changed the plan"
	ok "a restore keeps the plan"

	./tenant.sh suspend tanne >/dev/null 2>&1
	./tenant.sh license tanne "$(day 365)" >/dev/null 2>&1 || fail "license for a suspended business"
	[ "$(login tanne 482913)" = 200 ] || fail "tanne not reachable after activating its licence"
	ok "a licence makes a suspended business reachable again"
fi

# --- backup and restore of one business

# An image of baeren, a shared business, to see it come back.
dc exec -T backup sh -c 'mkdir -p /images-shared/baeren && echo selftest >/images-shared/baeren/selftest-marker'
./tenant.sh backup >/dev/null
stamp=$(ls backups/baeren | sed -n 's/^paynesh-baeren-\(.*\)\.dump$/\1/p' | tail -n 1)
[ -n "$stamp" ] || fail "no backup of baeren"
[ -n "$(ls backups/sonne/*.dump 2>/dev/null)" ] || fail "no backup of sonne"
ok "backup written for every business"

printf "UPDATE installation_settings SET business_name = 'Changed' WHERE id = 1;\n" |
	dc exec -T postgres psql -q -U postgres -d pos_baeren
dc exec -T backup rm /images-shared/baeren/selftest-marker
shared_id=$(cid backend-shared)
./tenant.sh restore baeren "$stamp" >.restore.log 2>&1 &
pid=$!
while kill -0 $pid 2>/dev/null; do
	[ "$(status "https://sonne.$domain/api/installation")" = 200 ] || fail "sonne did not answer while baeren was restored"
	sleep 1
done
wait $pid || { cat .restore.log; fail "restore of baeren"; }
[ "$(cid backend-shared)" = "$shared_id" ] || fail "restoring baeren restarted the shared backend"
dc exec -T backup test -f /images-shared/baeren/selftest-marker || fail "images of baeren not restored"
req "https://baeren.$domain/api/installation" | grep -q 'Restaurant Bären' || fail "baeren not restored"
req "https://sonne.$domain/api/installation" | grep -q 'Gasthof Sonne' || fail "sonne changed by restoring baeren"
[ "$(login baeren "$baeren_pin")" = 200 ] || fail "admin login at baeren after restore"
ok "one business restored, the other unchanged"

# --- the shared backend: update and move (change shared-backend-for-hosted-businesses)

# A business whose database cannot be migrated: the others of the shared backend still start.
checksum="UPDATE flyway_schema_history SET checksum = checksum + %s WHERE version = '1';\n"
printf "$checksum" 1 | dc exec -T postgres psql -q -U postgres -d pos_linde
# A new memory limit in .env makes the update recreate the shared backend, as a new image does; kept for the commands
# after it, which would otherwise recreate it once more.
memory=$(envval POS_SHARED_BACKEND_MEMORY .env)
[ "$memory" = 1600m ] && memory=1536m || memory=1600m
{
	grep -v '^POS_SHARED_BACKEND_MEMORY=' .env
	echo "POS_SHARED_BACKEND_MEMORY=$memory"
} >.env.tmp
cat .env.tmp >.env
rm .env.tmp
./tenant.sh update-all --no-pull >.update.log 2>&1 &&
	fail "update-all succeeded although linde cannot be migrated"
grep -q '^update failed for: linde$' .update.log || { cat .update.log; fail "update-all does not name linde alone"; }
grep -q 'baeren: healthy' .update.log && grep -q 'sonne: healthy' .update.log && grep -q 'tanne: healthy' .update.log ||
	{ cat .update.log; fail "update-all did not update the others"; }
[ "$(status "https://linde.$domain/api/installation")" = 503 ] || fail "linde does not answer 503 after its failed migration"
[ "$(status "https://baeren.$domain/api/installation")" = 200 ] || fail "baeren affected by the failure of linde"
./tenant.sh list | grep -Eq '^linde +active +shared +unhealthy ' || fail "linde not listed as unhealthy"
printf "$checksum" -1 | dc exec -T postgres psql -q -U postgres -d pos_linde
./tenant.sh suspend linde >/dev/null
./tenant.sh resume linde >/dev/null || fail "linde after repairing its database"
ok "update-all reports a business that fails to migrate and updates the others"

# A paired print bridge of baeren, to see that it keeps working after the moves.
bridge_token=selftest-bridge-token
dc exec -T postgres psql -q -U postgres -d pos_baeren -c "DELETE FROM printer WHERE name = 'Selftest Bridge';
	INSERT INTO printer (name, connection, bridge_token_hash)
	    VALUES ('Selftest Bridge', 'usb', encode(sha256('$bridge_token'::bytea), 'hex'))"
bridge_poll() {
	status -X POST -H "Authorization: Bridge $bridge_token" -H 'Content-Type: application/json' -d '{"status":"ready"}' \
		"https://baeren.$domain/api/bridge/poll"
}
[ "$(bridge_poll)" = 200 ] || fail "print bridge of baeren"
moved() { # moved <kind>: baeren works in that backend with its data, PIN and print bridge
	./tenant.sh list | grep -Eq "^baeren +active +$1 +healthy " || fail "baeren is not listed in the $1 backend"
	req "https://baeren.$domain/api/installation" | grep -q 'Restaurant Bären' || fail "data of baeren after the move"
	[ "$(login baeren "$baeren_pin")" = 200 ] || fail "admin login at baeren after the move"
	[ "$(bridge_poll)" = 200 ] || fail "print bridge of baeren after the move"
	[ "$(status "https://sonne.$domain/api/installation")" = 200 ] || fail "sonne affected by moving baeren"
	[ "$(cid backend-shared)" = "$shared_id" ] || fail "moving baeren restarted the shared backend"
}
shared_id=$(cid backend-shared)
./tenant.sh move baeren dedicated >.move.log 2>&1 || { cat .move.log; fail "move of baeren to its own backend"; }
moved dedicated
[ -n "$(cid backend-baeren)" ] || fail "baeren has no backend of its own"
grep -q '"code": "baeren"' tenants/shared.json && fail "baeren is still in tenants/shared.json"
dc exec -T backup test -f /images/baeren/selftest-marker || fail "images of baeren not moved"
ok "a business moves to a backend of its own with data, PIN, images and print bridge"

# A backup taken in the shared backend restores into the own one.
dc exec -T backup rm /images/baeren/selftest-marker
./tenant.sh restore baeren "$stamp" >/dev/null 2>&1 || fail "restore of baeren after the move"
dc exec -T backup test -f /images/baeren/selftest-marker || fail "images of baeren not restored after the move"
[ "$(login baeren "$baeren_pin")" = 200 ] || fail "admin login at baeren after the restore"
ok "a backup restores across a move"

./tenant.sh move baeren shared >.move.log 2>&1 || { cat .move.log; fail "move of baeren to the shared backend"; }
moved shared
[ -z "$(cid backend-baeren)" ] || fail "the own backend of baeren still runs"
dc exec -T backup test -f /images-shared/baeren/selftest-marker || fail "images of baeren not moved back"
ok "a business moves to the shared backend with data, PIN, images and print bridge"

# The shared backend never gets tanne ready: the move goes back.
shim=$(mktemp -d)
cat >"$shim/docker" <<-EOF
#!/bin/sh
case "\$*" in *"exec -T backend-shared wget"*"X-Paynesh-Business: tanne"*)
	printf '  HTTP/1.1 503 Service Unavailable\n  X-Paynesh-Business-State: failed\n'; exit 1 ;;
esac
exec "$(command -v docker)" "\$@"
EOF
chmod +x "$shim/docker"
PATH="$shim:$PATH" ./tenant.sh move tanne shared >.move.log 2>&1 && fail "a failed move succeeded"
rm -rf "$shim"
grep -q 'runs in the dedicated backend again' .move.log || { cat .move.log; fail "the failed move does not say so"; }
./tenant.sh list | grep -Eq '^tanne +active +dedicated +healthy ' || fail "tanne is not back in its own backend"
grep -q '"code": "tanne"' tenants/shared.json && fail "tanne is left in tenants/shared.json"
[ "$(login tanne 482913)" = 200 ] || fail "admin login at tanne after the failed move"
ok "a failed move leaves the business in its old backend"

# --- registration, from the form to the licence (change add-registration-and-trial)

setenv() { # setenv KEY VALUE: in .env
	env=$(grep -v "^$1=" .env)
	printf '%s\n%s=%s\n' "$env" "$1" "$2" >.env
}

# wait_mail <address> <text>: prints the newest e-mail to the address once it contains the text.
wait_mail() {
	i=0
	while [ $i -lt 50 ]; do
		mail=$(curl -fsS -G "http://127.0.0.1:18025/view/latest.txt" --data-urlencode "query=to:$1 \"$2\"" 2>/dev/null) && {
			echo "$mail"
			return 0
		}
		sleep 2
		i=$((i + 1))
	done
	fail "no e-mail to $1 with: $2"
}

register() { # register <code> <name> <language>
	req -o .signup-page.log -w '%{http_code}' "https://$domain/register" --data-urlencode "businessName=$2" \
		-d "code=$1" -d "contactName=Anna" -d "email=$1@example.com" -d "language=$3" -d "lang=$3" -d accept=yes
}

# confirm <code>: opens the link of the confirmation e-mail, chooses the PIN 482913 and sets $link
confirm() {
	link=$(wait_mail "$1@example.com" "/confirm" | grep -o "https://$domain/confirm[^ ]*" | tr -d '\r' | head -n 1)
	[ "$(status "$link")" = 200 ] || fail "confirmation link of $1"
	token=$(echo "$link" | sed 's/.*[?&]t=\([^&]*\).*/\1/')
	[ "$(status "https://$domain/confirm" -d "t=$token" -d pin=482913 -d pinRepeat=482913 -d lang=en)" = 302 ] ||
		fail "confirmation of $1"
	link="https://$domain/confirm?t=$token&lang=en"
}

signup_run() {
	./signup.sh run >>.signup-run.log 2>&1 || { tail -n 40 .signup-run.log; fail "signup.sh run"; }
}

active_count() {
	grep -l '^POS_TENANT_STATE=active' tenants/*.env | wc -l | tr -d ' '
}

if [ ! -f tenants/ahorn.env ]; then
	setenv POS_SIGNUP_ENABLED false
	./tenant.sh generate 2>/dev/null
	[ "$(req "https://$domain/register")" = paynesh ] || fail "the bare domain changed although registration is off"
	[ "$(status "https://$domain/signup-info" -H 'Accept: application/json')" = 200 ] || fail "bare domain"
	req "https://$domain/signup-info" | grep -q enabled && fail "registration is announced although it is off"
	req "https://$domain/health" | grep -q '"UP"' || fail "health of the bare domain"
	ok "registration is off by default"

	setenv POS_SIGNUP_OPERATOR_EMAIL operator@example.com
	setenv POS_SIGNUP_TERMS_URL "https://$domain/terms"
	setenv POS_SIGNUP_PRIVACY_URL "https://$domain/privacy"
	setenv POS_SIGNUP_TERMS_VERSION test-1
	setenv POS_SIGNUP_SECRET "$(openssl rand -hex 24)"
	setenv POS_PORTAL_DB_PASSWORD "$(openssl rand -hex 24)"
	setenv POS_SMTP_HOST mailpit
	setenv POS_SMTP_PORT 1025
	setenv POS_SMTP_USER test
	setenv POS_SMTP_PASSWORD test
	setenv POS_SMTP_FROM noreply@example.com
	setenv POS_SMTP_AUTH true # an earlier run leaves false, with which the user is optional
	for key in POS_SIGNUP_OPERATOR_EMAIL POS_SIGNUP_TERMS_URL POS_SIGNUP_PRIVACY_URL POS_SIGNUP_TERMS_VERSION \
		POS_SIGNUP_SECRET POS_PORTAL_DB_PASSWORD POS_SMTP_HOST POS_SMTP_FROM POS_SMTP_USER POS_SMTP_PASSWORD; do
		value=$(envval $key .env)
		setenv $key ""
		./signup.sh setup >.signup-setup.log 2>&1 && fail "setup without $key succeeded"
		grep -q "^  $key\$" .signup-setup.log || fail "setup does not name the missing $key"
		[ "$(envval POS_SIGNUP_ENABLED .env)" = false ] || fail "a failed setup switched registration on"
		setenv $key "$value"
	done
	ok "setup names each missing value"

	setenv POS_SMTP_AUTH false
	setenv POS_SMTP_STARTTLS false
	docker rm -f paynesh-selftest-mailpit >/dev/null 2>&1 || true
	docker run -d --name paynesh-selftest-mailpit --network paynesh-cloud_default --network-alias mailpit \
		-p 127.0.0.1:18025:8025 axllent/mailpit:latest >/dev/null
	trap 'docker rm -f paynesh-selftest-mailpit >/dev/null 2>&1' EXIT
	./signup.sh setup >.signup-setup.log 2>&1 || { tail -n 40 .signup-setup.log; fail "signup.sh setup"; }
	req "https://$domain/signup-info" | grep -q '"enabled":true' || fail "registration is not announced"
	req "https://$domain/register?lang=en" | grep -q '<form method="post" action="/register"' || fail "no form"
	[ "$(req "https://$domain/")" = paynesh ] && req "https://$domain/health" | grep -q '"UP"' || fail "bare domain"
	[ "$(register baeren "Again" en)" = 400 ] && signup_run
	[ "$(register baeren "Again" en)" = 400 ] || fail "the code of an existing business was accepted"
	ok "setup switches registration on"

	# From the form to the login
	[ "$(register ahorn "Café de l'Érable" fr)" = 200 ] || fail "registration of ahorn"
	signup_run
	[ ! -f tenants/ahorn.env ] || fail "an installation was created before the confirmation"
	confirm ahorn
	req "$link" | grep -q 'is being set up' || fail "progress page"
	# In the container, like backup.sh: on Linux the folder belongs to root when Docker created it.
	dc exec -T backup touch /backups/.running
	signup_run
	[ ! -f tenants/ahorn.env ] || fail "an installation was created during a backup"
	dc exec -T backup rm /backups/.running
	signup_run
	[ "$(login ahorn 482913)" = 200 ] || fail "login at ahorn with the PIN from the confirmation"
	[ "$(envval POS_BACKEND tenants/ahorn.env)" = shared ] || fail "a registration did not create a shared business"
	req "https://ahorn.$domain/api/installation" | grep -q "\"businessName\":\"Café de l'Érable\",\"language\":\"fr\"" ||
		fail "name and language of ahorn"
	req "$link" | grep -q 'is ready' || fail "ready page"
	licence=$(wait_mail ahorn@example.com "est prête" | grep -o "https://$domain/licence[^ ]*" | tr -d '\r')
	[ "$(status "$licence")" = 200 ] || fail "licence link of the access e-mail"
	[ "$(envval POS_LICENSE_URL tenants/ahorn.plan)&lang=fr" = "$licence" ] || fail "licence link in the installation"
	wait_mail operator@example.com "New trial: ahorn" >/dev/null
	ok "a registration leads to a working installation without the operator"

	# Limits
	setenv POS_SIGNUP_MAX_PER_DAY 1
	[ "$(register buche "Buche" de)" = 200 ] || fail "registration of buche"
	confirm buche
	signup_run
	req "$link" | grep -q 'follows later' || fail "waiting page because of the daily limit"
	setenv POS_SIGNUP_MAX_PER_DAY 20
	setenv POS_SIGNUP_MAX_ACTIVE "$(active_count)"
	signup_run
	[ ! -f tenants/buche.env ] || fail "an installation was created above the limit"
	wait_mail buche@example.com "folgt Ihre Installation später" >/dev/null
	wait_mail operator@example.com "Registration waiting: buche" >/dev/null
	./tenant.sh suspend linde >/dev/null 2>&1
	signup_run
	[ "$(login buche 482913)" = 200 ] || fail "the waiting registration was not created after a suspension"
	setenv POS_SIGNUP_MAX_ACTIVE 50
	ok "a registration above a limit waits and follows when there is room"

	# Failure: starting the backend of eiche fails twice. Dedicated, so that only its start can be made to fail.
	setenv POS_DEFAULT_BACKEND dedicated
	[ "$(register eiche "Eiche" en)" = 200 ] || fail "registration of eiche"
	confirm eiche
	[ "$(register erle "Erle" en)" = 200 ] || fail "registration of erle"
	confirm erle
	shim=$(mktemp -d)
	cat >"$shim/docker" <<-EOF
	#!/bin/sh
	case "\$*" in *" up -d --remove-orphans "*backend-eiche*) echo "stopped by selftest.sh" >&2; exit 1 ;; esac
	exec "$(command -v docker)" "\$@"
	EOF
	chmod +x "$shim/docker"
	PATH="$shim:$PATH" signup_run
	rm -rf "$shim"
	[ "$(login erle 482913)" = 200 ] || fail "erle was not created after the failure of eiche"
	./signup.sh list | grep -Eq '^ *eiche .*failed' || fail "eiche is not listed as failed"
	wait_mail eiche@example.com "takes longer" >/dev/null
	wait_mail operator@example.com "Registration failed: eiche" | grep -q 'stopped by selftest.sh' ||
		fail "the operator is not told the reason"
	./signup.sh retry eiche >>.signup-run.log 2>&1 || fail "signup.sh retry"
	[ "$(login eiche 482913)" = 200 ] || fail "login at eiche after the retry"
	wait_mail eiche@example.com "is ready" >/dev/null
	./signup.sh retry eiche >/dev/null 2>&1 && fail "retry accepted for a finished registration"
	setenv POS_DEFAULT_BACKEND shared
	ok "a failed registration does not stop the next one and is completed by retry"

	# Some data, then the end of the trial, a licence request and the licence
	token=$(req -X POST -H 'Content-Type: application/json' -d '{"username":"admin","pin":"482913"}' \
		"https://ahorn.$domain/api/auth/login" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
	[ "$(status -X POST -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
		-d '{"username":"marie","displayName":"Marie","role":"waiter","pin":"4711"}' \
		"https://ahorn.$domain/api/admin/staff")" = 201 ] || fail "creating a waiter at ahorn"
	last=$(envval POS_VALID_UNTIL tenants/ahorn.plan)
	[ "$last" = "$(day 30)" ] || fail "length of the trial"
	after=$(day 31)
	POS_TEST_NOW="$last 23:59" signup_run
	POS_TEST_NOW="$after 04:59" signup_run
	[ "$(login ahorn 482913)" = 200 ] || fail "the trial ended before 05:00 on the next day"
	./tenant.sh suspend erle >/dev/null 2>&1
	./tenant.sh license buche unlimited >/dev/null 2>&1
	POS_TEST_NOW="$after 05:00" signup_run
	req "https://ahorn.$domain/api/installation" | grep -q '"code":"trial_ended"' || fail "the trial did not end at 05:00"
	req "https://ahorn.$domain/" | grep -q "https://$domain/licence?lang=fr" || fail "licence page on the ended trial"
	[ "$(login buche 482913)" = 200 ] || fail "a licensed business was suspended"
	[ "$(envval POS_TENANT_STATE tenants/erle.env)" = suspended ] || fail "state of a business suspended by hand"
	POS_TEST_NOW="$(day 40) 01:00" ./signup.sh list | grep -Eq '^ *ahorn .*10$' || fail "ended trial in the list"
	wait_mail ahorn@example.com "est terminé" | grep -qF "${licence%&lang=*}" || fail "licence link after the trial"
	ok "a trial ends at 05:00 after its last day"

	token=$(echo "$licence" | sed 's/.*[?&]t=\([^&]*\).*/\1/')
	[ "$(status "https://$domain/licence" -d b=ahorn -d "t=$token" -d lang=fr -d "billingName=Erable SA" \
		-d "billingAddress=Rue 1" -d "contact=Anna")" = 200 ] || fail "licence request"
	wait_mail operator@example.com "Licence request: ahorn" | grep -q 'Erable SA' || fail "licence request e-mail"
	./signup.sh list | grep -q 'Erable SA' || fail "licence request in the list"
	shared_id=$(cid backend-shared)
	./tenant.sh license ahorn unlimited >/dev/null 2>&1 || fail "license"
	[ "$(cid backend-shared)" = "$shared_id" ] || fail "the licence of ahorn restarted the shared backend"
	[ "$(login ahorn 482913)" = 200 ] || fail "login after the licence"
	[ "$(status -X POST -H 'Content-Type: application/json' -d '{"username":"marie","pin":"4711"}' \
		"https://ahorn.$domain/api/auth/login")" = 200 ] || fail "data of ahorn after the licence"
	signup_run
	wait_mail ahorn@example.com "La licence pour ahorn est active" >/dev/null
	./signup.sh list | grep -q 'Erable SA' && fail "the licence request is still open"
	ok "a licence requested after the trial brings back the installation with its data"

	# Backup of the registration data
	stamp=$(./tenant.sh backup | sed -n 's/.*backup paynesh-signup-\([0-9_-]*\) written.*/\1/p')
	[ -n "$stamp" ] && [ ! -e backups/.running ] || fail "backup of the registration data"
	count="SELECT count(*) FROM registration WHERE status = 'ready'"
	before=$(dc exec -T postgres psql -U postgres -d paynesh_portal -tAc "$count")
	dc exec -T postgres psql -q -U postgres -d paynesh_portal -c "DELETE FROM registration"
	rm tenants/eiche.plan
	./signup.sh restore "$stamp" >/dev/null 2>&1 || fail "signup.sh restore"
	[ "$(dc exec -T postgres psql -U postgres -d paynesh_portal -tAc "$count")" = "$before" ] || fail "registrations not restored"
	grep -q '^POS_PLAN=trial' tenants/eiche.plan || fail "plan file not restored"
	[ "$(plan=$(envval POS_PLAN tenants/ahorn.plan); echo "$plan")" = licensed ] || fail "a newer plan file was replaced"
	ok "registrations and plans are part of the backup and can be restored"

	setenv POS_SIGNUP_ENABLED false
	./tenant.sh generate >/dev/null 2>&1
	[ "$(req "https://$domain/register")" = paynesh ] || fail "the form is still there after switching off"
	[ "$(login ahorn 482913)" = 200 ] || fail "ahorn affected by switching registration off"
	ok "registration is switched off and the businesses keep working"
fi

echo "selftest passed"
