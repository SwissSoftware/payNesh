#!/bin/sh
# Publishes website/public/ to the web hosting of paynesh.com (change add-contact-onepager, design D6).
#
# Usage: WEBSITE_TARGET=user@host:path/to/paynesh.com website/publish.sh [--dry-run]
#
# Only the contents of public/ are copied; files in the target that are not in public/ are deleted, except
# .well-known (certificate checks) and macOS .DS_Store files. The target must end with the folder name paynesh.com,
# so a typo cannot empty another site. Credentials come from your SSH key and ~/.ssh/config, never from this
# repository.
set -eu

here=$(cd "$(dirname "$0")" && pwd)

dry_run=
case "${1-}" in
  '') ;;
  --dry-run) dry_run=--dry-run ;;
  *)
    echo "usage: WEBSITE_TARGET=user@host:path/to/paynesh.com $0 [--dry-run]" >&2
    exit 2
    ;;
esac

target=${WEBSITE_TARGET-}
if [ -z "$target" ]; then
  echo "publish.sh: set WEBSITE_TARGET, e.g. WEBSITE_TARGET=user@host:sites/paynesh.com" >&2
  exit 2
fi
target=${target%/}
case "$target" in
  paynesh.com | */paynesh.com | *:paynesh.com) ;;
  *)
    echo "publish.sh: WEBSITE_TARGET must end with the folder paynesh.com, got: $target" >&2
    exit 2
    ;;
esac

"$here/check.sh" "$here/public"

# shellcheck disable=SC2086  # $dry_run is empty or one flag
rsync -rlvz --delete --exclude .well-known --exclude .DS_Store $dry_run "$here/public/" "$target/"

if [ -n "$dry_run" ]; then
  echo "publish.sh: dry run only, nothing was changed. Run again without --dry-run to publish."
else
  echo "publish.sh: published to $target"
fi
