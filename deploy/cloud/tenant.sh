#!/bin/sh
# Manages the hosted installations: one database per business, served by the shared backend or by a backend of its own
# (change cloud-hosting, design D1-D3; shared-backend-for-hosted-businesses).
#
#   ./tenant.sh create <code> "<name>"   new business at https://<code>.<domain>; prints the one-time admin PIN
#            [--shared | --dedicated]    in the shared backend or in its own; without it, POS_DEFAULT_BACKEND
#            [--trial <days>]            as a trial that ends after so many days; without it, licensed without end
#            [--language <code>]         business language: de, en, fr, it or es
#            [--admin-pin-hash-stdin]    read the Argon2id hash of the admin PIN instead of printing a one-time PIN
#   ./tenant.sh create --continue <code> finish a creation that stopped half-way
#   ./tenant.sh list                     all businesses with state, backend, health, plan and last day
#   ./tenant.sh license <code> <date|unlimited>   activate or extend a licence; ends a suspension
#   ./tenant.sh extend-trial <code> <date>        new last trial day; resumes an ended trial
#   ./tenant.sh end-trial <code>         suspend a trial whose last day has passed (signup.sh does this daily)
#   ./tenant.sh license-link <code> <url>         page for requesting a licence, shown to admins in the app
#   ./tenant.sh suspend <code>           answer "not available", keep all data
#   ./tenant.sh resume <code>            run the business again
#   ./tenant.sh update-all [--no-pull]   pull, build once, restart the shared backend, then every other one by one
#   ./tenant.sh move <code> shared|dedicated      move a business to the shared backend or to its own
#   ./tenant.sh backup [<code>]          back up one or all businesses now
#   ./tenant.sh restore <code> <stamp>   restore one business from a backup, e.g. 2026-11-30_0330
#   ./tenant.sh generate                 rewrite compose.tenants.yml and caddy/* from tenants/*.env and .env
#
# tenants/<code>.env is the registry (design D2); everything else is generated from it, including tenants/shared.json,
# the list of businesses the shared backend serves. Run from any directory.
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

# Whether the backend of a business belongs into the generated files: active, or being created right now. After a
# creation that stopped half-way the business stays in state "creating" and is treated like a suspended one; so is a
# business in state "moving" (change shared-backend-for-hosted-businesses, design D9). $excluded is left out for a
# moment, e.g. while it is restored.
creating=""
excluded=""
runs() {
	[ "$1" != "$excluded" ] && { [ "$(state_of "$1")" = "active" ] || [ "$1" = "$creating" ]; }
}

# Whether a business runs in the shared backend now.
runs_shared() {
	runs "$1" && [ "$(backend_of "$1")" = shared ]
}

runs_dedicated() {
	runs "$1" && [ "$(backend_of "$1")" = dedicated ]
}

# Whether the image volume of a business's own backend is mounted for backups: dedicated, or being moved.
has_own_volume() {
	[ "$(backend_of "$1")" = dedicated ] || [ "$(state_of "$1")" = moving ]
}

# Whether the image volume of the shared backend is needed: a shared business, or one being moved.
needs_shared_volume() {
	for _nv_t in $(tenants); do
		{ [ "$(backend_of "$_nv_t")" = shared ] || [ "$(state_of "$_nv_t")" = moving ]; } && return 0
	done
	return 1
}

# uid:gid the shared backend runs as: it reads tenants/shared.json (mode 0600) and owns the image directories. As
# root (production), the user of the image, to whom the file is given; otherwise whoever runs tenant.sh and owns it.
shared_user=""
shared_user() {
	if [ -z "$shared_user" ]; then
		if [ "$(id -u)" != 0 ]; then
			shared_user="$(id -u):$(id -g)"
		else
			shared_user=$(image_user)
		fi
	fi
	echo "$shared_user"
}

# uid:gid of the user "pos" of the backend image, which dedicated backends run as.
image_user() {
	docker image inspect paynesh-cloud-backend:latest >/dev/null 2>&1 ||
		docker build -t paynesh-cloud-backend:latest ../../backend
	docker run --rm --entrypoint sh paynesh-cloud-backend:latest -c 'echo "$(id -u):$(id -g)"'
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
	shared=false
	if any_shared; then
		shared=true
		shared_user >/dev/null
	fi
	tmp_compose=compose.tenants.yml.tmp
	{
		echo "# Generated by tenant.sh from tenants/*.env. Do not edit."
		echo "services:"
		have_services=false
		for t in $(tenants); do
			runs_dedicated "$t" || continue
			have_services=true
			cat <<-EOF
			  backend-$t:
			    image: paynesh-cloud-backend:latest
			    restart: unless-stopped
			    depends_on:
			      postgres:
			        condition: service_healthy
			    env_file: tenants/$t.env
			    environment:
			      POS_DB_URL: jdbc:postgresql://postgres:5432/$(role_of "$t")
			      POS_DB_USER: $(role_of "$t")
			      POS_BUSINESS_CODE: $t
			      # Fixed here, so that a new state in the env file does not recreate the container.
			      POS_TENANT_STATE: active
			      POS_CORS_ALLOWED_ORIGINS: https://$t.$domain
			      POS_PRINTING_DIRECT: "false"
			      POS_API_DOCS: "false"
			    mem_limit: \${POS_BACKEND_MEMORY:-512m}
			    volumes:
			      - images-$t:/data/images
			EOF
		done
		if $shared; then
			have_services=true
			# Not recreated when businesses come and go: it re-reads tenants/shared.json every 5 seconds.
			cat <<-EOF
			  backend-shared:
			    image: paynesh-cloud-backend:latest
			    restart: unless-stopped
			    depends_on:
			      postgres:
			        condition: service_healthy
			    user: "$shared_user"
			    environment:
			      POS_TENANCY: shared
			      POS_TENANTS_FILE: /registry/shared.json
			      POS_CLOUD_DOMAIN: $domain
			      POS_PRINTING_DIRECT: "false"
			      POS_API_DOCS: "false"
			    mem_limit: \${POS_SHARED_BACKEND_MEMORY:-1536m}
			    volumes:
			      - images-shared:/data/images
			      - ./tenants/shared.json:/registry/shared.json:ro
			EOF
		fi
		volumes=""
		for t in $(tenants); do
			! has_own_volume "$t" || volumes="$volumes images-$t:/images/$t"
		done
		! needs_shared_volume || volumes="$volumes images-shared:/images-shared"
		if [ -n "$volumes" ]; then
			echo "  backup:"
			echo "    volumes:"
			for v in $volumes; do
				echo "      - $v"
			done
			have_services=true
		fi
		$have_services || echo "  {}"
		echo "volumes:"
		if [ -n "$volumes" ]; then
			for v in $volumes; do
				echo "  ${v%%:*}:"
			done
		else
			echo "  {}"
		fi
	} >"$tmp_compose"
	mv "$tmp_compose" compose.tenants.yml
	! $shared || write_registry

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
		if runs_shared "$t"; then
			cat >"caddy/$t.caddy" <<-EOF
			# Generated by tenant.sh. Business '$t' in the shared backend.
			$t.$domain {
				encode zstd gzip
				handle_path /api/* {
					reverse_proxy backend-shared:8081 {
						# The business of this subdomain; replaces whatever the client sent (design D2).
						header_up X-Paynesh-Business $t
					}
				}
				handle {
					root * /srv
					try_files {path} /index.html
					file_server
				}
				# The app shell must be revalidated so updates reach the browsers.
				@shell path / /index.html /flutter_bootstrap.js /flutter_service_worker.js
				header @shell Cache-Control "no-cache"
			}
			EOF
		elif runs "$t"; then
			cat >"caddy/$t.caddy" <<-EOF
			# Generated by tenant.sh. Business '$t'.
			$t.$domain {
				encode zstd gzip
				handle_path /api/* {
					reverse_proxy backend-$t:8081
				}
				handle {
					root * /srv
					try_files {path} /index.html
					file_server
				}
				# The app shell must be revalidated so updates reach the browsers.
				@shell path / /index.html /flutter_bootstrap.js /flutter_service_worker.js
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
			# Generated by tenant.sh. Business '$t' is not served ($(state_of "$t")).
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

# tenants/shared.json: the businesses the shared backend serves now, with their database access (design D4). Mode
# 0600. Rewritten in place, so the backend's read-only mount of the file sees the new content; a half-written file is
# ignored by the backend until its next check.
write_registry() {
	_wr_tmp=tenants/shared.json.tmp
	(
		umask 077
		{
			printf '{"businesses": ['
			_wr_sep=""
			for _wr_t in $(tenants); do
				runs_shared "$_wr_t" || continue
				_wr_f=$(tenant_file "$_wr_t")
				printf '%s\n  {"code": "%s", "dbUrl": "jdbc:postgresql://postgres:5432/%s", "dbUser": "%s", "dbPassword": "%s", "initialLanguage": "%s"}' \
					"$_wr_sep" "$_wr_t" "$(role_of "$_wr_t")" "$(role_of "$_wr_t")" "$(envval POS_DB_PASSWORD "$_wr_f")" \
					"$(envval POS_INITIAL_LANGUAGE "$_wr_f")"
				_wr_sep=","
			done
			printf '\n]}\n'
		} >"$_wr_tmp"
	)
	# Docker creates a directory for a mounted file that does not exist yet.
	[ ! -d tenants/shared.json ] || rmdir tenants/shared.json
	if [ -f tenants/shared.json ]; then
		cmp -s "$_wr_tmp" tenants/shared.json || cat "$_wr_tmp" >tenants/shared.json
		rm "$_wr_tmp"
	else
		mv "$_wr_tmp" tenants/shared.json
	fi
	chmod 600 tenants/shared.json
	[ "$(id -u)" != 0 ] || chown "$(shared_user)" tenants/shared.json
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

# After changes in .env, e.g. switching registration on or off.
cmd_generate() {
	generate
	if [ "$(envval POS_SIGNUP_ENABLED .env)" = "true" ] && ! signup_on; then
		echo "WARNING: registration stays off, .env has no value for:" $(missing_signup_values) >&2
	fi
	if [ -n "$(dc ps -q web 2>/dev/null)" ]; then
		sync_portal
		reload_caddy
	fi
}

# Brings the containers in line with the registry. The shared backend is only created or recreated when its own
# settings change, never because businesses come and go.
apply() {
	# Explicit, so that a failure also counts where set -e does not apply (in an if condition).
	generate || return 1
	dc up -d --remove-orphans postgres web backup $(any_shared && echo backend-shared) $(for c in $(tenants); do
		runs_dedicated "$c" && echo "backend-$c"
	done) || return 1
	reload_caddy
}

# --- waiting

# Waits until a business answers healthy: its own container, or its database loaded in the shared backend.
wait_backend() {
	if [ "$(backend_of "$1")" = shared ]; then
		wait_shared "$1"
	else
		wait_healthy "backend-$1"
	fi
}

# Has the shared backend drop a business and load it again, e.g. to create its first admin again; the other
# businesses are not touched.
reload_shared() {
	excluded=$1
	generate
	wait_shared_gone "$1" || die "the shared backend does not let go of '$1'; see: docker compose logs backend-shared"
	excluded=""
	generate
	wait_shared "$1"
}

# Where to look when a business does not become healthy.
logs_hint() {
	echo "see: docker compose logs $(service_of "$1")"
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

# The one-time PIN of the first admin. The shared backend names the business in that line:
# "First admin created. Business: baeren  Username: admin  One-time PIN: 123456".
pin_from_log() {
	if [ "$(backend_of "$1")" = shared ]; then
		dc logs --no-log-prefix backend-shared 2>&1 |
			sed -n "s/.*Business: $1  Username: admin  One-time PIN: \([0-9][0-9]*\).*/\1/p" | tail -n 1
	else
		dc logs --no-log-prefix "backend-$1" 2>&1 | sed -n 's/.*One-time PIN: \([0-9][0-9]*\).*/\1/p' | tail -n 1
	fi
}

# Every step after the registry file can be repeated, so a stopped creation continues from the start.
cmd_create() {
	usage='usage: tenant.sh create <code> "<name>" [--shared | --dedicated] [--trial <days>] [--language <code>]
                         [--admin-pin-hash-stdin]
       tenant.sh create --continue <code> [--admin-pin-hash-stdin]'
	continue=false
	trial=""
	language=""
	pin_hash=""
	code=""
	name=""
	kind=""
	while [ $# -gt 0 ]; do
		case "$1" in
		--continue) continue=true ;;
		--shared | --dedicated)
			[ -z "$kind" ] || die "$usage"
			kind=${1#--}
			;;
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

	kind_given=$kind
	if [ -z "$kind" ]; then
		# New businesses go to the shared backend unless .env says otherwise (spec "Backend kind per business").
		kind=$(envval POS_DEFAULT_BACKEND .env)
		kind=${kind:-shared}
		case "$kind" in
		shared | dedicated) ;;
		*) die "POS_DEFAULT_BACKEND in .env must be shared or dedicated" ;;
		esac
	fi

	if $continue; then
		[ -z "$name$trial$language$kind_given" ] || die "$usage"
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
		POS_BACKEND=$kind
		EOF
		mv "$file.tmp" "$file"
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
	wait_backend "$code" || die "the backend of '$code' does not become healthy; $(logs_hint "$code")"
	# The image volume may have been created by the backup container first; the backend writes as its own user.
	if [ "$(backend_of "$code")" = shared ]; then
		dc exec -T -u root backend-shared chown "$(shared_user)" /data/images
	else
		dc exec -T -u root "backend-$code" chown pos:pos /data/images
	fi

	if [ -n "$pin_hash" ]; then
		pin=""
		set_admin_pin_hash "$code" "$pin_hash" || die "the admin account of '$code' does not exist"
	else
		pin=$(pin_from_log "$code")
	fi
	if [ -z "$pin$pin_hash" ]; then
		# An earlier attempt created the admin and its log is gone. Nobody knows that PIN, so the restart below
		# creates the admin again.
		psql_admin -d "$role" -c 'DELETE FROM staff'
	fi
	printf "UPDATE installation_settings SET business_name = :'name' WHERE id = 1;\n" |
		psql_admin -d "$role" -v name="$name"
	if [ "$(backend_of "$code")" = dedicated ]; then
		# The backend caches the settings; restart so it shows the name.
		dc restart "backend-$code" >/dev/null
		wait_backend "$code" || die "the backend of '$code' does not become healthy after setting its name"
	elif [ -z "$pin$pin_hash" ]; then
		# The shared backend reads the name on every request; only the admin has to be created again. The other
		# businesses keep running.
		reload_shared "$code" || die "'$code' does not become healthy in the shared backend; $(logs_hint "$code")"
	fi
	[ -n "$pin$pin_hash" ] || pin=$(pin_from_log "$code")
	https_health "$code" || die "https://$code.$domain/api/health does not answer; check DNS and: docker compose logs web"
	if [ -n "$trial" ]; then
		# The trial starts today, the day the installation is ready.
		set_plan_value "$code" POS_PLAN trial
		set_plan_value "$code" POS_VALID_UNTIL "$(add_days "$(today)" "$trial")"
	fi
	copy_plan "$code"
	set_state "$code" active
	trap - EXIT
	creating=""

	echo "Business '$code' ($name) is ready at https://$code.$domain/"
	[ -z "$trial" ] || echo "Trial until $(last_day_of "$code")"
	if [ -n "$pin_hash" ]; then
		echo "First admin: username admin, with the given PIN"
	elif [ -n "$pin" ]; then
		echo "First admin: username admin, one-time PIN $pin (shown only now; set a new PIN after logging in)"
	else
		echo "WARNING: one-time PIN not found in the log; $(logs_hint "$code")" >&2
	fi
}

cmd_list() {
	printf '%-30s %-12s %-10s %-10s %-9s %-11s %s\n' CODE STATE BACKEND HEALTH PLAN "LAST DAY" NAME
	for code in $(tenants); do
		last_day=$(last_day_of "$code")
		printf '%-30s %-12s %-10s %-10s %-9s %-11s %s\n' "$code" "$(state_of "$code")" "$(backend_of "$code")" \
			"$(business_health "$code")" "$(plan_of "$code")" "${last_day:--}" \
			"$(envval POS_TENANT_NAME "$(tenant_file "$code")")"
	done
}

set_state() {
	f=$(tenant_file "$1")
	sed "s/^POS_TENANT_STATE=.*/POS_TENANT_STATE=$2/" "$f" >"$f.tmp"
	chmod 600 "$f.tmp"
	mv "$f.tmp" "$f"
}

# Sets POS_BACKEND in the registry file of a business, keeping the other values.
set_backend() {
	f=$(tenant_file "$1")
	{
		grep -v '^POS_BACKEND=' "$f" || true
		echo "POS_BACKEND=$2"
	} >"$f.tmp"
	chmod 600 "$f.tmp"
	mv "$f.tmp" "$f"
}

cmd_suspend() {
	code=${1:?usage: tenant.sh suspend <code>}
	require_created "$code"
	set_state "$code" suspended
	apply
	echo "Business '$code' is suspended; its data is kept."
}

# Runs a suspended business again.
start_business() {
	set_state "$1" active
	ensure_images
	apply
	wait_backend "$1" || die "the backend of '$1' does not become healthy; $(logs_hint "$1")"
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

cmd_update_all() {
	if [ "${1:-}" != "--no-pull" ]; then
		git -C ../.. pull --ff-only
	fi
	ensure_images --rebuild
	generate
	dc up -d --remove-orphans postgres web backup
	sync_portal
	reload_caddy
	failed=""
	# The shared backend first: its businesses are unavailable together while it restarts and loads them one by one
	# (design D10). A business whose migration fails answers 503; the others go on.
	if any_shared; then
		echo "updating the shared backend ..."
		dc up -d --no-deps backend-shared
		for code in $(tenants); do
			[ "$(state_of "$code")" = "active" ] && [ "$(backend_of "$code")" = shared ] || continue
			if wait_shared "$code"; then
				echo "  $code: healthy"
			else
				echo "  $code: FAILED ($(shared_state "$code"); see: docker compose logs backend-shared)" >&2
				failed="$failed $code"
			fi
		done
	fi
	for code in $(tenants); do
		[ "$(state_of "$code")" = "active" ] && [ "$(backend_of "$code")" = dedicated ] || continue
		echo "updating $code ..."
		dc up -d --no-deps "backend-$code"
		if wait_backend "$code"; then
			echo "  $code: healthy"
		else
			echo "  $code: FAILED (see: docker compose logs backend-$code)" >&2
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

cmd_restore() {
	code=${1:-}
	stamp=${2:-}
	[ -n "$code" ] && [ -n "$stamp" ] || die "usage: tenant.sh restore <code> <stamp>, e.g. 2026-11-30_0330"
	require_created "$code"
	dc exec -T backup /scripts/restore.sh "$code" "$stamp" --check
	if [ "$(backend_of "$code")" = shared ] && [ "$(state_of "$code")" = active ]; then
		# Only this business stops: the shared backend drops it while the others keep running (design D8).
		excluded=$code
		generate
		reload_caddy
		wait_shared_gone "$code" || die "the shared backend does not let go of '$code'; nothing was restored"
	elif [ "$(backend_of "$code")" = dedicated ]; then
		dc stop "backend-$code"
	fi
	if dc exec -T backup /scripts/restore.sh "$code" "$stamp"; then
		status=0
	else
		status=1
	fi
	if [ "$(backend_of "$code")" = shared ]; then
		# Files of the archive belong to whoever wrote them; the shared backend needs to write there.
		dc exec -T backup sh -c "mkdir -p /images-shared/$code && chown -R $(shared_user) /images-shared/$code"
		excluded=""
		generate
		reload_caddy
	else
		dc start "backend-$code"
	fi
	if [ "$(state_of "$code")" = active ]; then
		wait_backend "$code" || die "the backend of '$code' does not become healthy after the restore"
	fi
	copy_plan "$code" # the plan is not part of a restore
	[ $status -eq 0 ] || die "restore of '$code' failed; the database was left unchanged"
	echo "Business '$code' restored from $stamp."
}

# Copies the images of a business from one backend kind's location to the other's, inside the backup container, which
# mounts both while the business is moving. The target is emptied first; the source stays.
copy_images() {
	_ci_from=$1
	_ci_to=$2
	_ci_owner=$3
	dc exec -T backup sh -c "set -e; mkdir -p '$_ci_from' '$_ci_to'; find '$_ci_to' -mindepth 1 -delete;
		cp -a '$_ci_from/.' '$_ci_to/'; chown -R $_ci_owner '$_ci_to'"
}

# Moves a business between the shared backend and a backend of its own (spec "Move a business between backend kinds",
# design D9). The database stays where it is, so data, sessions, PINs, plan and print bridge pairings are kept. Only
# this business is unavailable meanwhile; if it does not become healthy on the new backend, it goes back to the old.
# A move that stopped half-way leaves the business in state "moving"; running the same move again finishes it.
cmd_move() {
	code=${1:-}
	to=${2:-}
	[ -n "$code" ] && { [ "$to" = shared ] || [ "$to" = dedicated ]; } ||
		die "usage: tenant.sh move <code> shared|dedicated"
	require_created "$code"
	state=$(state_of "$code")
	from=$(backend_of "$code")
	if [ "$state" = moving ]; then
		# Started before; the old kind is the one recorded then.
		from=$(envval POS_MOVING_FROM "$(tenant_file "$code")")
		[ "$to" = "$(backend_of "$code")" ] || die "'$code' is being moved to the $(backend_of "$code") backend; run that move again"
		[ -n "$from" ] || from=$([ "$to" = shared ] && echo dedicated || echo shared)
	else
		[ "$from" != "$to" ] || die "'$code' already runs in the $to backend"
		[ "$state" = active ] || die "'$code' is $state; resume it first, or move it while it runs"
		# 1. Safety net.
		dc exec -T backup /scripts/backup.sh "$code" || die "backup of '$code' failed; nothing was changed"
		# 2. Neither backend serves it from now on.
		set_backend "$code" "$to"
		set_plan_moving "$code" "$from"
		set_state "$code" moving
	fi
	echo "moving $code from the $from backend to the $to backend ..."
	ensure_images
	# 3. Caddy answers "not available" for it; the old backend lets go.
	apply
	if [ "$from" = shared ]; then
		wait_shared_gone "$code" || die "the shared backend does not let go of '$code'; run the move again"
	fi
	# 4. Images to the new place.
	if [ "$to" = shared ]; then
		copy_images "/images/$code" "/images-shared/$code" "$(shared_user)"
	else
		copy_images "/images-shared/$code" "/images/$code" "$(image_user)"
	fi
	# 5. Runs on the new backend.
	set_state "$code" active
	if apply && wait_backend "$code"; then
		clear_moving "$code"
		echo "Business '$code' runs in the $to backend now."
		if [ "$to" = shared ]; then
			echo "Its old image volume is kept, so a move back is quick. Remove it when no longer needed with:"
			echo "  docker volume rm paynesh-cloud_images-$code"
		else
			echo "Its images in the shared backend are kept, so a move back is quick. Remove them when no longer needed with:"
			echo "  docker compose --env-file .env -f compose.yml -f compose.tenants.yml exec backup rm -rf /images-shared/$code"
		fi
		return 0
	fi
	# 6. Back to the old backend, where data and images are unchanged.
	echo "'$code' does not become healthy in the $to backend; moving it back to the $from backend ..." >&2
	# Not served while the new backend lets go, so that never two backends work on its database.
	set_state "$code" moving
	apply || true
	if [ "$to" = shared ]; then
		wait_shared_gone "$code" || die "the shared backend does not let go of '$code'; it stays unavailable, run: ./tenant.sh move $code $to"
	fi
	set_backend "$code" "$from"
	set_state "$code" active
	apply
	wait_backend "$code" || die "'$code' does not become healthy in the $from backend either; $(logs_hint "$code")"
	clear_moving "$code"
	die "the move of '$code' to the $to backend failed; it runs in the $from backend again. See: docker compose logs $( [ "$to" = shared ] && echo backend-shared || echo "backend-$code")"
}

# The old backend kind of a business while it moves, in its registry file.
set_plan_moving() {
	f=$(tenant_file "$1")
	{
		grep -v '^POS_MOVING_FROM=' "$f" || true
		echo "POS_MOVING_FROM=$2"
	} >"$f.tmp"
	chmod 600 "$f.tmp"
	mv "$f.tmp" "$f"
}

clear_moving() {
	f=$(tenant_file "$1")
	grep -v '^POS_MOVING_FROM=' "$f" >"$f.tmp" || true
	chmod 600 "$f.tmp"
	mv "$f.tmp" "$f"
}

command=${1:-}
[ $# -gt 0 ] && shift
case "$command" in
create | suspend | resume | update-all | backup | restore | generate | license | extend-trial | end-trial | license-link | move)
	lock
	;;
esac
[ -f compose.tenants.yml ] || {
	lock
	generate
}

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
move) cmd_move "$@" ;;
generate) cmd_generate ;;
*) sed -n '2,/^$/s/^# \{0,1\}//p' "$0" | sed '/^set /d' >&2; exit 2 ;;
esac
