#!/bin/sh
# Load of one restaurant at its busiest (change tune-hosted-backend-resources, task 1.2). For test installations only:
# it switches on tables, customers, invoices and self-ordering, and adds a menu category, items, tables, a USB printer
# and many paid orders.
#
#   ./loadtest.sh <api-url> <admin-pin> [--minutes 5] [--devices 6] [--username admin] [--image <jpeg-or-png>]
#
# <api-url> is the API root, e.g. http://localhost:8083 or https://baeren.paynesh.test/api. Extra curl options (e.g.
# "--cacert .caddy-root.crt --connect-to ::127.0.0.1:") come from LOADTEST_CURL_OPTS.
#
# For the given time, each device sends an order with 2 to 4 lines, opens it, issues its invoice and records the
# payment, reloads the order history, and waits 1 to 3 seconds. A print bridge polls every second and confirms the
# kitchen tickets. After a third of the time, one QR-code PDF, one CSV export and one image upload run on top. At the
# end, the script prints the number of requests, errors and latencies (p50, p95, max) per request type, and exits
# with 1 if any request failed.
set -eu

usage() {
	sed -n '5p' "$0" | sed 's/^# *//' >&2
	exit 2
}

api=${1:-}
pin=${2:-}
[ -n "$api" ] && [ -n "$pin" ] || usage
shift 2
minutes=5
devices=6
username=admin
image=""
while [ $# -gt 0 ]; do
	case "$1" in
	--minutes) minutes=${2:?}; shift ;;
	--devices) devices=${2:?}; shift ;;
	--username) username=${2:?}; shift ;;
	--image) image=${2:?}; shift ;;
	*) usage ;;
	esac
	shift
done
api=${api%/}

work=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$work"' EXIT
results=$work/results

fail() {
	echo "loadtest.sh: $*" >&2
	exit 1
}

# call <label> <method> <path> [curl options]: body on standard output; label, status and seconds into the results.
# The response goes through a file, so the measured time does not include this shell.
call() {
	label=$1
	method=$2
	path=$3
	shift 3
	out=$(mktemp "$work/out.XXXXXX")
	# shellcheck disable=SC2086
	meta=$(curl -sS --max-time 120 ${LOADTEST_CURL_OPTS:-} -X "$method" -o "$out" -w '%{http_code} %{time_total}' \
		"$@" "$api$path" 2>/dev/null) || meta="000 120"
	echo "$label $meta" >>"$results"
	cat "$out" 2>/dev/null || true
	rm -f "$out"
}

json() { # json <field>: first string or number value of the field in standard input
	grep -o "\"$1\":\"\{0,1\}[^\",}]*" | head -n 1 | sed 's/^[^:]*:"\{0,1\}//'
}

random() { # random <from> <to>
	n=$(od -An -N2 -tu2 /dev/urandom | tr -d ' ')
	echo $(($1 + n % ($2 - $1 + 1)))
}

# --- setup

token=$(call login POST /auth/login -H 'Content-Type: application/json' \
	-d "{\"username\":\"$username\",\"pin\":\"$pin\"}" | json token)
[ -n "$token" ] || fail "login as $username failed at $api"
auth="Authorization: Bearer $token"

admin() { # admin <method> <path> [json]: setup request, not measured
	curl -sS --max-time 60 ${LOADTEST_CURL_OPTS:-} -X "$1" -H "$auth" -H 'Content-Type: application/json' \
		${3:+-d "$3"} "$api$2"
}

# Invoices need the business name and address.
admin PUT /admin/settings '{"businessName":"Loadtest","street":"Bahnhofstrasse 1","postalCode":"8001","city":"Zürich",
	"vatEnabled":false}' | grep -q '"businessName"' || fail "saving the business address failed"
admin PUT /admin/settings/features '{"tables":true,"stations":false,"customers":true,"invoices":true,
	"sales-report":false,"inventory":false,"self-ordering":true}' | grep -q '"features"' ||
	fail "switching on tables, customers, invoices and self-ordering failed"

stamp=$(date +%H%M%S)
category=$(admin POST /admin/categories "{\"name\":\"Loadtest $stamp\"}" | json id)
[ -n "$category" ] || fail "creating a category failed"
item_count=5
for i in $(seq 1 $item_count); do
	item=$(admin POST /admin/items "{\"categoryId\":$category,\"name\":\"Loadtest $stamp $i\",\"price\":\"$i.50\"}" | json id)
	[ -n "$item" ] || fail "creating a menu item failed"
	eval "item_$i=$item"
done

bridge=$(admin POST /admin/printers "{\"name\":\"Loadtest $stamp\",\"connection\":\"usb\",
	\"usb\":{\"vendorId\":1208,\"productId\":3624},\"printsTickets\":true,\"categoryIds\":[$category]}" | json bridgeToken)
[ -n "$bridge" ] || fail "creating a USB printer failed"

for d in $(seq 1 "$devices"); do
	admin POST /admin/tables "{\"number\":\"LT$d\"}" >/dev/null # exists after the first run
done

if [ -z "$image" ]; then
	# A photo-sized PNG (2800 x 1900, about 4.4 MB); decoding and scaling it is what costs memory.
	image=$work/photo.png
	perl -MCompress::Zlib -e '
		my ($w, $h) = (2800, 1900);
		my $raw = "";
		for my $y (0 .. $h - 1) {
			$raw .= "\0" . join "", map { pack "C3", ($_ * 7 + $y) % 256, ($y * 3) % 256, int rand 2 } 0 .. $w - 1;
		}
		sub chunk { my ($t, $d) = @_; pack("N", length $d) . $t . $d . pack("N", crc32($t . $d)) }
		print "\x89PNG\r\n\x1a\n", chunk("IHDR", pack "NNCCCCC", $w, $h, 8, 2, 0, 0, 0),
			chunk("IDAT", compress($raw, 9)), chunk("IEND", "");' >"$image" ||
		fail "perl with Compress::Zlib is needed to make a test image; pass --image <file> instead"
fi

# --- load

seconds=$((minutes * 60))
end=$(($(date +%s) + seconds))
: >"$results"

device() {
	table=LT$1
	while [ "$(date +%s)" -lt "$end" ]; do
		lines=""
		for _ in $(seq 1 "$(random 2 4)"); do
			eval "item=\$item_$(random 1 $item_count)"
			lines="$lines${lines:+,}{\"menuItemId\":$item,\"qty\":$(random 1 3)}"
		done
		order=$(call order POST /orders -H "$auth" -H 'Content-Type: application/json' \
			-d "{\"tableLabel\":\"$table\",\"lines\":[$lines]}" | json id)
		if [ -n "$order" ]; then
			call order-get GET "/orders/$order" -H "$auth" >/dev/null
			invoice=$(call invoice POST "/orders/$order/invoice" -H "$auth" | json id)
			[ -z "$invoice" ] || call payment POST "/invoices/$invoice/payment" -H "$auth" \
				-H 'Content-Type: application/json' -d '{"method":"card"}' >/dev/null
		fi
		call history GET /orders -H "$auth" >/dev/null
		sleep "$(random 1 3)"
	done
}

print_bridge() {
	while [ "$(date +%s)" -lt "$end" ]; do
		poll=$(call bridge-poll POST /bridge/poll -H "Authorization: Bridge $bridge" \
			-H 'Content-Type: application/json' -d '{"status":"ok"}')
		job=$(echo "$poll" | sed -n 's/.*"job":{"id":\([0-9]*\),"attempt":\([0-9]*\).*/\1 \2/p')
		if [ -n "$job" ]; then
			set -- $job
			call bridge-result POST "/bridge/jobs/$1/result" -H "Authorization: Bridge $bridge" \
				-H 'Content-Type: application/json' -d "{\"attempt\":$2,\"outcome\":\"PRINTED\"}" >/dev/null
		else
			sleep 1
		fi
	done
}

extras() {
	sleep $((seconds / 3))
	call qr-pdf GET /admin/tables/qr-codes.pdf -H "$auth" >/dev/null
	today=$(TZ=Europe/Zurich date +%Y-%m-%d)
	call csv-export GET "/exports/orders.csv?from=$(TZ=Europe/Zurich date -d '-30 days' +%Y-%m-%d 2>/dev/null ||
		TZ=Europe/Zurich date -v-30d +%Y-%m-%d)&to=$today" -H "$auth" >/dev/null
	call image-upload POST "/admin/items/$1/image" -H "$auth" -F "file=@$image" >/dev/null
}

echo "loading $api for $minutes min with $devices devices ..."
pids=""
for d in $(seq 1 "$devices"); do
	device "$d" &
	pids="$pids $!"
done
print_bridge &
pids="$pids $!"
extras "$item_1" &
pids="$pids $!"
for pid in $pids; do
	wait "$pid" || true
done

# --- report

printf '%-14s %8s %7s %9s %9s %9s\n' REQUEST COUNT ERRORS "P50 ms" "P95 ms" "MAX ms"
errors=$(awk '$2 !~ /^2/' "$results" | wc -l | tr -d ' ')
for label in $(awk '{print $1}' "$results" | sort -u); do
	awk -v l="$label" '$1 == l {print $3 * 1000, $2}' "$results" | sort -n | awk -v l="$label" '
		{ ms[NR] = $1; if ($2 !~ /^2/) err++ }
		END {
			p50 = ms[int((NR - 1) * 0.50) + 1]; p95 = ms[int((NR - 1) * 0.95) + 1]
			printf "%-14s %8d %7d %9.0f %9.0f %9.0f\n", l, NR, err, p50, p95, ms[NR]
		}'
done
awk '$2 !~ /^2/ {print "  failed:", $1, "HTTP", $2}' "$results" | sort | uniq -c | head -n 20
[ "$errors" -eq 0 ] || fail "$errors requests failed"
echo "no request failed"
