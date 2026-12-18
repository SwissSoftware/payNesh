#!/bin/sh
# Backs up every hosted business (change cloud-hosting, design D9). Runs in the backup container:
#   backup.sh            all businesses now
#   backup.sh <code>     one business now
#   backup.sh --daily    all businesses every day at $POS_BACKUP_TIME (local time), forever
# "All" includes the registration database and the plan files of the businesses, as /backups/_signup/paynesh-signup-*
# (change add-registration-and-trial, design D10). While a backup runs, /backups/.running exists.
# Per business: /backups/<code>/paynesh-<code>-<stamp>.dump (pg_dump custom format) and
# paynesh-<code>-<stamp>-images.tar.gz, copied to $POS_BACKUP_REMOTE/<code>/ when set. Files older than
# $POS_BACKUP_KEEP_DAYS days are deleted locally and remotely. A failing business is reported and the others go on.
# The images of a business in the shared backend are in /images-shared/<code>, the others in /images/<code>; the
# archive is the same, so a backup restores into either kind (change shared-backend-for-hosted-businesses, design D8).
set -eu

keep=${POS_BACKUP_KEEP_DAYS:-14}

role_of() {
	echo "pos_$(echo "$1" | tr '-' '_')"
}

# Image directory of a business, by the backend kind in its registry file.
images_of() {
	if grep -q '^POS_BACKEND=shared' "/tenants/$1.env" 2>/dev/null; then
		echo "/images-shared/$1"
	else
		echo "/images/$1"
	fi
}

codes() {
	for f in /tenants/*.env; do
		# A business whose creation is not finished may have no database yet.
		[ -f "$f" ] && ! grep -q '^POS_TENANT_STATE=creating' "$f" && sed -n 's/^POS_TENANT_CODE=//p' "$f"
	done
	return 0
}

# The functions below run inside "|| { ... }", where the shell ignores "set -e"; so each step checks itself.
backup_one() {
	code=$1
	stamp=$2
	dir="/backups/$code"
	name="paynesh-$code-$stamp"
	mkdir -p "$dir"
	# Temporary names first, so a half-written file never looks like a backup.
	pg_dump --format=custom --dbname="$(role_of "$code")" --file="$dir/.$name.dump.tmp" || return 1
	images=$(images_of "$code")
	if [ -d "$images" ]; then
		tar -czf "$dir/.$name-images.tar.gz.tmp" -C "$images" . || return 1
	else
		tar -czf "$dir/.$name-images.tar.gz.tmp" -T /dev/null || return 1
	fi
	mv "$dir/.$name.dump.tmp" "$dir/$name.dump" || return 1
	mv "$dir/.$name-images.tar.gz.tmp" "$dir/$name-images.tar.gz" || return 1
	finish "$dir" "$name"
}

# Finished files of one backup: deletes old ones and copies the new ones away.
finish() {
	dir=$1
	name=$2
	remote=$(basename "$dir")
	find "$dir" -maxdepth 1 -name 'paynesh-*' -mtime "+$keep" -delete
	if [ -n "${POS_BACKUP_REMOTE:-}" ]; then
		rclone copy "$dir" "$POS_BACKUP_REMOTE/$remote" --include "$name*" || return 1
		rclone delete "$POS_BACKUP_REMOTE/$remote" --min-age "${keep}d" || return 1
	fi
	echo "$(date -Iseconds) backup $name written${POS_BACKUP_REMOTE:+ and copied to $POS_BACKUP_REMOTE/$remote}"
}

backup_signup() {
	dir=/backups/_signup
	name="paynesh-signup-$1"
	mkdir -p "$dir" || return 1
	if [ "$(psql -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = 'paynesh_portal'")" = 1 ]; then
		pg_dump --format=custom --dbname=paynesh_portal --file="$dir/.$name.dump.tmp" || return 1
		mv "$dir/.$name.dump.tmp" "$dir/$name.dump" || return 1
	fi
	(cd /tenants && find . -maxdepth 1 -name '*.plan') >"$dir/.plans"
	tar -czf "$dir/.$name-plans.tar.gz.tmp" -C /tenants -T "$dir/.plans" || return 1
	rm "$dir/.plans"
	mv "$dir/.$name-plans.tar.gz.tmp" "$dir/$name-plans.tar.gz" || return 1
	finish "$dir" "$name"
}

backup_all() {
	touch /backups/.running
	trap 'rm -f /backups/.running' EXIT
	stamp=$(date +%Y-%m-%d_%H%M)
	failed=""
	for code in ${1:-$(codes)}; do
		backup_one "$code" "$stamp" || {
			echo "$(date -Iseconds) BACKUP FAILED $code" >&2
			failed="$failed $code"
		}
	done
	if [ -z "${1:-}" ]; then
		backup_signup "$stamp" || {
			echo "$(date -Iseconds) BACKUP FAILED registration data" >&2
			failed="$failed _signup"
		}
	fi
	rm -f /backups/.running
	[ -z "$failed" ] || return 1
}

if [ "${1:-}" != "--daily" ]; then
	backup_all "${1:-}"
	exit $?
fi

rm -f /backups/.running # left over if this container was stopped during a backup
[ -n "${POS_BACKUP_REMOTE:-}" ] || echo "WARNING: POS_BACKUP_REMOTE is empty, backups stay on this server only" >&2
while true; do
	now=$(date +%s)
	next=$(date -d "$POS_BACKUP_TIME" +%s)
	[ "$next" -gt "$now" ] || next=$((next + 86400))
	echo "$(date -Iseconds) next backup at $(date -d "@$next" '+%Y-%m-%d %H:%M')"
	sleep $((next - now))
	backup_all || true
done
