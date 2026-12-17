#!/bin/sh
# Checks the static website before it is published and in CI (change add-contact-onepager, design D5).
# Fails when a page is missing or has the wrong language, runs scripts, loads something from another server,
# links to a server other than paynesh, when the two languages have different sections, or when a TODO or a
# {{placeholder}} is left.
#
# Usage: website/check.sh [public-dir]      (default: the public/ folder next to this script)
set -uf  # -f: no filename globbing when grep hits are split into lines below

dir=${1:-$(dirname "$0")/public}
fail=0
err() {
  printf 'check.sh: %s\n' "$*" >&2
  fail=1
}

de=$dir/index.html
en=$dir/en/index.html
for page in "$de" "$en"; do
  [ -f "$page" ] || err "missing page $page"
done
[ "$fail" -eq 0 ] || exit 1

grep -Eiq '<html[^>]*[[:space:]]lang="de"' "$de" || err "$de: needs <html lang=\"de\">"
grep -Eiq '<html[^>]*[[:space:]]lang="en"' "$en" || err "$en: needs <html lang=\"en\">"

# Links may only point to these hosts; everything else must come from the site itself.
allowed_hosts='paynesh.com www.paynesh.com paynesh.ch'

files=$(find "$dir" -type f \( -name '*.html' -o -name '*.css' \) | sort)
old_ifs=$IFS
IFS='
'
for f in $files; do
  for hit in $(grep -Eino '<(script|iframe)' "$f"); do
    err "$f:$hit: scripts and frames are not allowed"
  done
  for hit in $(grep -Eino "(src|srcset)[[:space:]]*=[[:space:]]*[\"']?(https?:)?//" "$f"); do
    err "$f:$hit: resources must come from the site itself"
  done
  for hit in $(grep -Eino "(url\\(|@import)[[:space:]]*[\"']?(https?:)?//" "$f"); do
    err "$f:$hit: resources must come from the site itself"
  done
  for hit in $(grep -Eino "href[[:space:]]*=[[:space:]]*[\"']?(https?:)?//[^/\"' >?#]*" "$f"); do
    host=$(printf '%s\n' "$hit" | sed -E 's#.*//##' | tr '[:upper:]' '[:lower:]')
    case " $allowed_hosts " in
      *" $host "*) ;;
      *) err "$f:${hit%%:*}: link to $host is not allowed" ;;
    esac
  done
  for hit in $(grep -Eno 'TODO|\{\{[^}]*\}\}' "$f"); do
    err "$f:$hit: placeholder left"
  done
done
IFS=$old_ifs

sections() {
  grep -Eio '<section[^>]*[[:space:]]id="[^"]*"' "$1" | sed -E 's/.*id="([^"]*)"/\1/' | tr '\n' ' '
}
de_sections=$(sections "$de")
en_sections=$(sections "$en")
[ -n "$de_sections" ] || err "$de: no <section id=...> found"
[ "$de_sections" = "$en_sections" ] ||
  err "sections differ: de [${de_sections% }] en [${en_sections% }]"

if [ "$fail" -ne 0 ]; then
  echo "check.sh: website check failed" >&2
  exit 1
fi
echo "check.sh: website ok"
