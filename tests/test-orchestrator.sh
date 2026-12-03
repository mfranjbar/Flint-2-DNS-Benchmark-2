#!/bin/ash
set -eux
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
cleanup(){ rm -rf "$TMP"; }
trap cleanup EXIT
mkdir -p "$TMP/bin" "$TMP/app"
cp "$ROOT/doh-bench.sh" "$TMP/app/doh-bench.sh"
chmod 755 "$TMP/app/doh-bench.sh"
printf 'test CA bundle\n' > "$TMP/ca.pem"

cat > "$TMP/bin/kdig" <<'MOCK'
#!/bin/sh
ip=''
mode=''
for arg in "$@"; do
  case "$arg" in
    @*) ip="${arg#@}" ;;
    +tcp) mode=TCP ;;
    +notcp) mode=UDP ;;
    +tls) mode=DOT ;;
  esac
done
[ "${FAIL_ALL:-0}" = 1 ] && exit 1
if [ "${ONLY_ONE:-0}" = 1 ]; then
  [ "$ip" = 192.0.2.10 ] && [ "$mode" = UDP ] || exit 1
fi
case ",${FAIL_MODE:-}," in
  *,TCP,*) [ "$mode" != TCP ] || exit 1 ;;
esac
case ",${FAIL_MODE:-}," in
  *,DOT,*) [ "$mode" != DOT ] || exit 1 ;;
esac
echo ';; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 1'
echo ';; Query time: 2 msec'
MOCK
chmod 755 "$TMP/bin/kdig"

cat > "$TMP/bin/curl" <<'MOCK'
#!/bin/sh
case "${1:-}" in
  --version) echo 'curl 8.10.1 fake Protocols: https Features: HTTP2'; exit 0;;
  --help) echo '--noproxy --resolve --next --write-out'; exit 0;;
esac
[ "${FAKE_CURL_ALL_FAIL:-0}" = 1 ] && { echo '0.001000|500'; exit 0; }
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o)
      out="$2"
      id="${out##*.}"
      hi=$((id / 256)); lo=$((id % 256))
      printf "\\$(printf '%03o' "$hi")\\$(printf '%03o' "$lo")\\201\\200\\000\\001\\000\\000\\000\\000\\000\\000" > "$out"
      printf '0.001000|200\n'
      shift 2
      ;;
    -w|--data-binary|-H|--connect-timeout|--max-time|--resolve|--cacert)
      shift 2
      ;;
    https://*) shift;;
    *) shift;;
  esac
done
exit 0
MOCK
chmod 755 "$TMP/bin/curl"

export PATH="$TMP/bin:$PATH"
export DNSTEST_DIR="$TMP/app"
export DNSTEST_KDIG="$TMP/bin/kdig"
export DNSTEST_CURL="$TMP/bin/curl"
export DNSTEST_CA_FILE="$TMP/ca.pem"
export DNSTEST_PUBLIC_SERVERS='Public-A|192.0.2.10
Public-B|192.0.2.11'
export DNSTEST_IRAN_SERVERS='Iran-A|192.0.2.20
Iran-B|192.0.2.21'
export DNSTEST_DOT_SERVERS='Dot A|192.0.2.30|dot-a.example
Dot-B|192.0.2.31|dot-b.example'
export DNSTEST_DOH_SERVERS='Doh-A|192.0.2.40|doh-a.example|/dns-query|GET
Doh-B|192.0.2.41|doh-b.example|/dns-query|GET
Iran-Doh-A|192.0.2.42|iran-a.example|/dns-query|GET|IRAN
Iran-Doh-B|192.0.2.43|iran-b.example|/dns-query|GET|IRAN'

DNSTEST_DIR="$TMP/app" busybox ash "$TMP/app/doh-bench.sh" --check
busybox ash "$ROOT/dns-bench.sh" --check
if ! busybox ash "$ROOT/dns-bench.sh" > "$TMP/run.txt"; then
  cat "$TMP/run.txt"
  exit 1
fi
cat "$TMP/run.txt"
REPORT="$TMP/app/latest-top10.txt"
test -s "$REPORT"
test "$(grep -Ec '^[[:space:]]*[0-9]+[[:space:]]' "$REPORT")" -eq 14
awk '
/^[[:space:]]*[0-9]+[[:space:]]/ {
  n++
  if ($1 != n) exit 1
  if (n==1 && $(NF-1)!="TCP") exit 1
  if (n==2 && $(NF-1)!="TCP") exit 1
  if (n==3 && $(NF-1)!="UDP") exit 1
  if (n==4 && $(NF-1)!="UDP") exit 1
  if (n==5 && $(NF-1)!="TCP") exit 1
  if (n==6 && $(NF-1)!="TCP") exit 1
  if (n==7 && $(NF-1)!="UDP") exit 1
  if (n==8 && $(NF-1)!="UDP") exit 1
  if (n==9 && $(NF-1)!="DoH") exit 1
  if (n==10 && $(NF-1)!="DoH") exit 1
  if (n==11 && $(NF-1)!="DOT") exit 1
  if (n==12 && $(NF-1)!="DOT") exit 1
  if (n==13 && $(NF-1)!="DoH") exit 1
  if (n==14 && $(NF-1)!="DoH") exit 1
  if (n==1 || n==3 || n==5 || n==7 || n==9 || n==11 || n==13) first_avg=$3+0
  if (n==2 || n==4 || n==6 || n==8 || n==10 || n==12 || n==14) { if (($3+0) < first_avg) exit 1 }
}
END { if (n != 14) exit 1 }
' "$REPORT"
grep -q 'Iran-A\|Iran-B' "$REPORT"
grep -q 'Iran-Doh-A\|Iran-Doh-B' "$REPORT"
test "$(awk '/^[[:space:]]*9[[:space:]]/ {print $4} /^[[:space:]]*10[[:space:]]/ {print $4}' "$REPORT" | sort -u | wc -l | tr -d ' ')" -eq 2
echo 'Mocked end-to-end v2 orchestration and exact 14-row ordering: PASS'

# A failed TCP and DoT category must not prevent successful UDP, DoH, or Iranian results.
export FAIL_MODE='TCP,DOT'
busybox ash "$ROOT/dns-bench.sh" > "$TMP/partial.txt"
test "$(grep -Ec '^[[:space:]]*[0-9]+[[:space:]]' "$REPORT")" -eq 8
! grep -q ' TCP ' "$REPORT"
! grep -q ' DOT ' "$REPORT"
grep -q ' UDP ' "$REPORT"
grep -q ' DoH ' "$REPORT"
unset FAIL_MODE

# A single successful resolver is enough, regardless of the category.
export ONLY_ONE=1
export FAKE_CURL_ALL_FAIL=1
busybox ash "$ROOT/dns-bench.sh" > "$TMP/one.txt"
test "$(grep -Ec '^[[:space:]]*[0-9]+[[:space:]]' "$REPORT")" -eq 1
grep -q 'Public-A' "$REPORT"
unset ONLY_ONE FAKE_CURL_ALL_FAIL

# If every test fails, write a valid zero-row report instead of aborting or preserving stale data.
export FAIL_ALL=1
export FAKE_CURL_ALL_FAIL=1
busybox ash "$ROOT/dns-bench.sh" > "$TMP/none.txt"
test "$(grep -Ec '^[[:space:]]*[0-9]+[[:space:]]' "$REPORT" || true)" -eq 0
grep -q 'No successful DNS tests. All tested endpoints failed.' "$REPORT"
echo 'Partial, single-success, and all-failed orchestration tests: PASS'
