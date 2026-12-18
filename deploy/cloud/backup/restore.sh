#!/bin/sh
# Restores one hosted business from a backup written by backup.sh (change cloud-hosting, design D9).
# Called by tenant.sh restore, which stops the business's backend (or has the shared backend drop it) first:
#   restore.sh <code> <stamp> --check   only make sure the backup is here (fetching it from the remote if needed)
#   restore.sh <code> <stamp>           replace that business's database and images with the backup
# Called by signup.sh restore, which stops the registration service first:
#   restore.sh _signup <stamp> [--check]   the registration database; signup.sh unpacks the plan files
# Stops at the first error; the database restore runs in one transaction and leaves the database unchanged then.
set -eu

code=${1:?usage: restore.sh <code> <stamp> [--check]}
stamp=${2:?usage: restore.sh <code> <stamp> [--check]}
if [ "$code" = "_signup" ]; then
	dump="/backups/_signup/paynesh-signup-$stamp.dump"
	if [ ! -f "$dump" ] && [ -n "${POS_BACKUP_REMOTE:-}" ]; then
		mkdir -p /backups/_signup
		rclone copy "$POS_BACKUP_REMOTE/_signup" /backups/_signup --include "paynesh-signup-$stamp*"
	fi
	[ -f "$dump" ] || { echo "missing $dump" >&2; exit 1; }
	[ "${3:-}" = "--check" ] && exit 0
	pg_restore --clean --if-exists --no-owner --role=paynesh_portal --exit-on-error --single-transaction \
		--dbname=paynesh_portal "$dump"
	echo "restored paynesh-signup-$stamp"
	exit 0
fi
role="pos_$(echo "$code" | tr '-' '_')"
dir="/backups/$code"
dump="$dir/paynesh-$code-$stamp.dump"
images="$dir/paynesh-$code-$stamp-images.tar.gz"

if { [ ! -f "$dump" ] || [ ! -f "$images" ]; } && [ -n "${POS_BACKUP_REMOTE:-}" ]; then
	mkdir -p "$dir"
	rclone copy "$POS_BACKUP_REMOTE/$code" "$dir" --include "paynesh-$code-$stamp*"
fi
[ -f "$dump" ] || { echo "missing $dump" >&2; exit 1; }
[ -f "$images" ] || { echo "missing $images" >&2; exit 1; }
[ "${3:-}" = "--check" ] && exit 0

# Objects belong to the business's role, also for a dump taken on an on-site installation (owner "pos").
pg_restore --clean --if-exists --no-owner --role="$role" --exit-on-error --single-transaction \
	--dbname="$role" "$dump"
# Into the image directory of the business's backend kind; the archive is the same for both (design D8).
if grep -q '^POS_BACKEND=shared' "/tenants/$code.env" 2>/dev/null; then
	target="/images-shared/$code"
else
	target="/images/$code"
fi
mkdir -p "$target"
find "$target" -mindepth 1 -delete
tar -xzf "$images" -C "$target"
echo "restored paynesh-$code-$stamp"
