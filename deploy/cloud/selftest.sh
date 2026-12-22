#!/bin/sh
# Self-test of the hosted setup (change cloud-hosting, task 4.6). For CI and local trials only: it needs
# POS_CLOUD_DOMAIN ending in ".test" and POS_CADDY_GLOBAL=local_certs in .env, and creates the businesses
# "baeren", "sonne", "linde" and "tanne", and by registration "ahorn", "buche", "eiche" and "erle", unless they exist. E-mails go to a
# Mailpit container, and the registration values in .env are set to test values. Remove the trial with:
#   docker compose --env-file .env -f compose.yml --profile signup down -v
#   rm -rf tenants/*.env tenants/*.plan caddy/*.caddy caddy/*.portal backups .caddy-root.crt .create-*.log .loadtest.log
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
	docker compose --env-file .env -f compose.yml "$@"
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

setenv() { # setenv KEY VALUE: in .env
	env=$(grep -v "^$1=" .env)
	printf '%s\n%s=%s\n' "$env" "$1" "$2" >.env
}

# PostgreSQL keeps its limit while tests below lower POS_PG_MAX_CONNECTIONS in .env for the connection budget of
# tenant.sh: Compose takes an exported value before the one in .env, tenant.sh reads only .env.
pg_max_connections=$(envval POS_PG_MAX_CONNECTIONS .env | tr -d '"')
export POS_PG_MAX_CONNECTIONS="${pg_max_connections:-300}"

# Sets the budget in .env so that exactly the running businesses fit (change tune-hosted-backend-resources).
fill_connections() {
	pool=$(envval POS_BACKEND_DB_POOL .env | tr -d '"')
	running=$(grep -lE '^POS_TENANT_STATE=(active|creating)$' tenants/*.env | wc -l | tr -d ' ')
	setenv POS_PG_MAX_CONNECTIONS $((20 + ${pool:-3} * running))
}

login() {
	status -X POST -H 'Content-Type: application/json' \
		-d "{\"username\":\"admin\",\"pin\":\"$2\"}" "https://$1.$domain/api/auth/login"
}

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

# Guest ordering page (change self-ordering, task 7.4): its own app under /order/, the guest API without login.
req "https://baeren.$domain/order/?t=nothing" | grep -q '<base href="/order/">' || fail "guest ordering page of baeren"
req "https://baeren.$domain/api/guest/entry/nothing" | grep -q '"state":"not_available"' ||
	fail "guest entry of baeren without login"
ok "guest ordering page and guest API without login"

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

[ "$(dc exec -T postgres psql -U postgres -tAc 'SHOW max_connections')" = "$POS_PG_MAX_CONNECTIONS" ] ||
	fail "max_connections"
ok "PostgreSQL accepts $POS_PG_MAX_CONNECTIONS connections"

# --- connection budget and JVM options (change tune-hosted-backend-resources)

dc logs --no-log-prefix backend 2>&1 | grep -q '^Picked up JAVA_TOOL_OPTIONS: -XX:+UseSerialGC' ||
	fail "the backend does not use POS_BACKEND_JAVA_OPTS"
pool=$(envval POS_BACKEND_DB_POOL .env | tr -d '"')
used=$(dc exec -T postgres psql -U postgres -tAc "SELECT count(*) FROM pg_stat_activity WHERE usename = 'pos_baeren'")
[ "$used" -le "${pool:-3}" ] || fail "baeren holds $used connections, pool is ${pool:-3}"
ok "the backend uses the small JVM options and at most POS_BACKEND_DB_POOL connections per business"

fill_connections
./tenant.sh create fichte "Fichte" >.create-fichte.log 2>&1 && fail "a business was created on a full server"
setenv POS_PG_MAX_CONNECTIONS "$POS_PG_MAX_CONNECTIONS"
grep -q 'server full: no database connections left' .create-fichte.log || fail "no 'server full' message"
[ ! -f tenants/fichte.env ] && [ ! -f caddy/fichte.caddy ] || fail "a refused business left files"
[ -z "$(dc exec -T postgres psql -U postgres -tAc "SELECT 1 FROM pg_roles WHERE rolname = 'pos_fichte'
	UNION SELECT 1 FROM pg_database WHERE datname = 'pos_fichte'")" ] || fail "a refused business left a role or database"
for code in baeren sonne; do
	req "https://$code.$domain/api/health" | grep -q '"UP"' || fail "$code after a refused creation"
done
./tenant.sh list | grep -q '^Database connections: ' || fail "list does not show the connections"
rm -f .create-fichte.log
ok "a full server refuses a new business without touching the others"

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
	backend_id=$(dc ps -q backend)
	PATH="$shim:$PATH" ./tenant.sh create linde "'s Lindli (Bar & Café)" >.create-linde.log 2>&1 &&
		fail "create succeeded although the start failed"
	rm -rf "$shim"
	grep -q -- '--continue linde' .create-linde.log || fail "the stopped creation does not say how to continue"
	[ "$(envval POS_TENANT_STATE tenants/linde.env)" = creating ] || fail "state after a stopped creation"
	./tenant.sh create linde "Again" >/dev/null 2>&1 && fail "create without --continue accepted for a stopped one"
	./tenant.sh create --continue linde >.create-linde.log 2>&1 || { cat .create-linde.log; fail "create --continue"; }
	linde_pin=$(sed -n 's/.*one-time PIN \([0-9][0-9]*\).*/\1/p' .create-linde.log | tail -n 1)
	[ "$(login linde "$linde_pin")" = 200 ] || fail "admin login at linde after --continue"
	req "https://linde.$domain/api/installation" | grep -q "'s Lindli (Bar & Café)" || fail "business name of linde"
	[ "$(dc ps -q backend)" = "$backend_id" ] || fail "creating linde recreated the backend"
fi
./tenant.sh create --continue linde >/dev/null 2>&1 && fail "--continue accepted for a finished business"
ok "a stopped creation is continued to a working login"

# --- suspend and resume

./tenant.sh suspend sonne >/dev/null
[ "$(status "https://sonne.$domain/api/installation")" = 503 ] || fail "suspended business does not answer 503"
[ "$(status "https://sonne.$domain/")" = 503 ] || fail "suspended business does not show the page"
[ "$(status "https://sonne.$domain/order/?t=nothing")" = 503 ] || fail "suspended business shows the guest ordering page"
[ "$(status "https://baeren.$domain/api/installation")" = 200 ] || fail "baeren affected by suspending sonne"
./tenant.sh resume sonne >/dev/null
req "https://sonne.$domain/api/installation" | grep -q 'Gasthof Sonne' || fail "sonne data lost after resume"
ok "suspend and resume keep the data"

# --- plan, trial and licence (change add-registration-and-trial)

./tenant.sh list | grep -Eq '^sonne +active +healthy +licensed +- +Gasthof Sonne$' ||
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
	echo "$pin_hash" | ./tenant.sh create tanne "Café Tanne" --trial 30 --language fr --admin-pin-hash-stdin \
		>.create-tanne.log 2>&1 || { cat .create-tanne.log; fail "create --trial"; }
	log_pin=$(dc logs --no-log-prefix backend 2>&1 |
		sed -n 's/.*Business tanne: first admin created\..*One-time PIN: \([0-9][0-9]*\).*/\1/p' | tail -n 1)
	[ -n "$log_pin" ] || fail "no PIN in the log of tanne"
	[ "$(login tanne 482913)" = 200 ] || fail "login at tanne with the given PIN"
	[ "$(login tanne "$log_pin")" = 401 ] || fail "login at tanne with the PIN from the log"
	grep -q "$log_pin" .create-tanne.log && fail "the PIN from the log was printed"
	ok "a trial is created with the given admin PIN"

	req "https://tanne.$domain/api/installation" | grep -q '"language":"fr"' || fail "language of tanne"
	last=$(day 30)
	./tenant.sh list | grep -Eq "^tanne +active +healthy +trial +$last +Café Tanne" || fail "tanne in the list"
	./tenant.sh license-link tanne "https://$domain/licence?b=tanne&t=abc" >/dev/null
	license_of_tanne | grep -q "\"plan\":\"trial\",\"validUntil\":\"$last\",\"remainingDays\":30,\"licenseUrl\":\"https://$domain/licence?b=tanne&t=abc\"" ||
		fail "licence status of tanne"
	ok "plan, last day, language and licence link reach the installation"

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
	id=$(dc ps -q backend)
	./tenant.sh license tanne "$(day -1)" >/dev/null 2>&1 && fail "licence until a past date accepted"
	./tenant.sh license tanne unlimited >/dev/null || fail "license"
	./tenant.sh generate
	dc up -d >/dev/null 2>&1
	[ "$(dc ps -q backend)" = "$id" ] || fail "the licence recreated the running backend"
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

# --- one backend for all businesses (change share-hosted-backend)

req -H 'X-Pos-Business: sonne' "https://baeren.$domain/api/installation" | grep -q 'Restaurant Bären' ||
	fail "a client-sent X-Pos-Business reached another business"
[ "$(status "https://baeren.$domain/api/internal/businesses")" = 404 ] || fail "/internal is reachable over HTTPS"
ok "the business comes from the subdomain only"

dc exec -T web wget -q -T 5 -O /dev/null http://backend:8081/health || fail "Caddy does not reach the backend"
if dc exec -T web wget -q -T 5 -O /dev/null http://backend:8091/internal/businesses 2>/dev/null; then
	fail "Caddy reaches the management port"
fi
for ip in $(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' "$(dc ps -q backend)") backend; do
	if docker run --rm --network paynesh-cloud_portal --entrypoint wget paynesh-cloud-backend:latest \
		-q -T 3 -O /dev/null "http://$ip:8081/health" 2>/dev/null; then
		fail "the network of the registration service reaches the backend at $ip"
	fi
done
ok "only Caddy reaches the backend, and the management port only from inside the container"

# Orders at baeren in a loop while another business is created and one is restored (spec hosted-installations,
# "Create while others work", "Restore while others work").
sonne_stamp=$(./tenant.sh backup sonne | sed -n 's/.*backup paynesh-sonne-\([0-9_-]*\) written.*/\1/p')
[ -n "$sonne_stamp" ] || fail "backup of sonne"
LOADTEST_CURL_OPTS="--cacert .caddy-root.crt --connect-to ::127.0.0.1:" \
	./loadtest.sh "https://baeren.$domain/api" "$baeren_pin" --minutes 2 --devices 2 >.loadtest.log 2>&1 &
load=$!
sleep 20
if [ ! -f tenants/kiefer.env ]; then
	./tenant.sh create kiefer "Kiefer" >.create-kiefer.log 2>&1 || { cat .create-kiefer.log; fail "create kiefer"; }
	kiefer_pin=$(sed -n 's/.*one-time PIN \([0-9][0-9]*\).*/\1/p' .create-kiefer.log | tail -n 1)
	[ "$(login kiefer "$kiefer_pin")" = 200 ] || fail "admin login at kiefer"
fi
./tenant.sh restore sonne "$sonne_stamp" >/dev/null || fail "restore of sonne"
[ "$(login sonne "$sonne_pin")" = 200 ] || fail "admin login at sonne after the restore"
wait "$load" || { cat .loadtest.log; fail "orders at baeren failed while kiefer was created and sonne restored"; }
# The load test renames the business.
printf "UPDATE installation_settings SET business_name = 'Restaurant Bären' WHERE id = 1;\n" |
	dc exec -T postgres psql -q -U postgres -d pos_baeren
ok "orders at baeren go on while another business is created and one is restored"

# A business whose migration fails is named by update-all, answers "not available", and the others run.
checksum="UPDATE flyway_schema_history SET checksum = checksum + 1 WHERE version = '1'"
dc exec -T postgres psql -q -U postgres -d pos_sonne -c "$checksum"
./tenant.sh update-all --no-pull >.update-all.log 2>&1 && { cat .update-all.log; fail "update-all succeeded with a broken business"; }
grep -q 'sonne: FAILED' .update-all.log || { cat .update-all.log; fail "update-all does not name sonne"; }
grep -q 'baeren: healthy' .update-all.log || { cat .update-all.log; fail "update-all does not report baeren"; }
[ "$(status "https://sonne.$domain/api/installation")" = 503 ] || fail "a failed business does not answer 503"
req "https://sonne.$domain/api/installation" | grep -q 'This installation is not available' || fail "503 body of sonne"
./tenant.sh list | grep -Eq '^sonne +active +failed ' || fail "list does not show the failed migration"
[ "$(login baeren "$baeren_pin")" = 200 ] || fail "baeren after a failed update of sonne"
dc exec -T postgres psql -q -U postgres -d pos_sonne -c "$(echo "$checksum" | sed 's/+ 1/- 1/')"
./tenant.sh generate >/dev/null
i=0
until [ "$(login sonne "$sonne_pin")" = 200 ]; do
	i=$((i + 1))
	[ $i -lt 30 ] || fail "sonne does not come back after repairing its database"
	sleep 2
done
rm -f .update-all.log
ok "update-all names a failed business, which answers 'not available' while the others run"

# --- backup and restore of one business

./tenant.sh backup >/dev/null
stamp=$(ls backups/baeren | sed -n 's/^paynesh-baeren-\(.*\)\.dump$/\1/p' | tail -n 1)
[ -n "$stamp" ] || fail "no backup of baeren"
[ -n "$(ls backups/sonne/*.dump 2>/dev/null)" ] || fail "no backup of sonne"
ok "backup written for every business"

printf "UPDATE installation_settings SET business_name = 'Changed' WHERE id = 1;\n" |
	dc exec -T postgres psql -q -U postgres -d pos_baeren
./tenant.sh restore baeren "$stamp" >/dev/null
req "https://baeren.$domain/api/installation" | grep -q 'Restaurant Bären' || fail "baeren not restored"
req "https://sonne.$domain/api/installation" | grep -q 'Gasthof Sonne' || fail "sonne changed by restoring baeren"
[ "$(login baeren "$baeren_pin")" = 200 ] || fail "admin login at baeren after restore"
ok "one business restored, the other unchanged"

# --- registration, from the form to the licence (change add-registration-and-trial)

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
	docker run -d --name paynesh-selftest-mailpit --network paynesh-cloud_portal --network-alias mailpit \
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
	max_active=$(active_count)
	setenv POS_SIGNUP_MAX_ACTIVE "$max_active"
	signup_run
	[ ! -f tenants/buche.env ] || fail "an installation was created above the limit"
	wait_mail buche@example.com "folgt Ihre Installation später" >/dev/null
	wait_mail operator@example.com "Registration waiting: buche" >/dev/null
	# The database connections are a limit too (change tune-hosted-backend-resources, task 2.3).
	setenv POS_SIGNUP_MAX_ACTIVE 50
	fill_connections
	signup_run
	[ ! -f tenants/buche.env ] || fail "an installation was created although the connections are used up"
	./signup.sh list | grep -Eq '^ *buche .*waiting' || fail "buche does not wait for connections"
	setenv POS_SIGNUP_MAX_ACTIVE "$max_active"
	./tenant.sh suspend linde >/dev/null 2>&1
	signup_run
	[ "$(login buche 482913)" = 200 ] || fail "the waiting registration was not created after a suspension"
	setenv POS_SIGNUP_MAX_ACTIVE 50
	setenv POS_PG_MAX_CONNECTIONS "$POS_PG_MAX_CONNECTIONS"
	ok "a registration above a limit waits and follows when there is room"

	# Failure: creating the database of eiche fails twice
	[ "$(register eiche "Eiche" en)" = 200 ] || fail "registration of eiche"
	confirm eiche
	[ "$(register erle "Erle" en)" = 200 ] || fail "registration of erle"
	confirm erle
	shim=$(mktemp -d)
	cat >"$shim/docker" <<-EOF
	#!/bin/sh
	case "\$*" in *" psql "*"role=pos_eiche"*) echo "stopped by selftest.sh" >&2; exit 1 ;; esac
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
	./tenant.sh license ahorn unlimited >/dev/null 2>&1 || fail "license"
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
