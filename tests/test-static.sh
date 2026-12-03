#!/bin/ash
set -eu
DNS_COUNT="$(sed -n "/^PUBLIC_SERVERS='/,/^'$/p" dns-bench.sh | grep -c '|')"
IRAN_COUNT="$(sed -n "/^IRAN_SERVERS='/,/^'$/p" dns-bench.sh | grep -c '|')"
DOT_COUNT="$(sed -n "/^DOT_SERVERS='/,/^'$/p" dns-bench.sh | grep -c '|')"
DOH_COUNT="$(sed -n "/^DEFAULT_DOH_SERVERS='/,/^'$/p" doh-bench.sh | grep -c '|')"
[ "$DNS_COUNT" -eq 33 ] || { echo "Expected 33 public DNS endpoints, got $DNS_COUNT"; exit 1; }
[ "$IRAN_COUNT" -eq 18 ] || { echo "Expected 18 Iranian DNS endpoints, got $IRAN_COUNT"; exit 1; }
[ "$DOT_COUNT" -eq 15 ] || { echo "Expected 15 DoT endpoints, got $DOT_COUNT"; exit 1; }
[ "$DOH_COUNT" -eq 31 ] || { echo "Expected 31 DoH endpoints, got $DOH_COUNT"; exit 1; }
grep -q "for GROUP in TCP UDP IRAN_TCP IRAN_UDP DOH DOT IRAN_DOH" dns-bench.sh
grep -q "mfranjbar/Flint-2-DNS-Benchmark-2" install.sh
grep -q 'DNSTEST_INSTALL_DIR:-/root/dnstest2' install.sh
grep -q 'DNSTEST_INSTALL_CMD:-/usr/bin/dnstest' install.sh
! grep -q "/root/dnstest/" install.sh
grep -q 'DIR="${DNSTEST_DIR:-/root/dnstest2}"' doh-bench.sh
! grep -q 'DIR="${DNSTEST_DIR:-/root/dnstest}"' doh-bench.sh
echo "Static checks: 33 public, 18 Iranian, 15 DoT, 31 DoH; independent v2 paths: PASS"

grep -Fq 'TMP="/tmp/flint-dnstest2-$$"' dns-bench.sh
grep -Fq 'ok[2]+0>0 && ok[1]+0==ok[2]+0' dns-bench.sh
grep -Fq 'All tested endpoints failed.' dns-bench.sh
! grep -Fq 'Only $DOH_COUNT successful DoH resolvers' dns-bench.sh
! grep -Fq 'n != 10' dns-bench.sh
grep -Fq '[ "$TOTAL_OK" -gt 0 ] || fail' doh-bench.sh && exit 1 || :

grep -Fq 'DNSPod|119.29.29.29|dns.pub|/dns-query|POST' doh-bench.sh
grep -Fq 'DNS4EU|86.54.11.100|unfiltered.joindns4.eu|/dns-query|POST' doh-bench.sh
grep -Fq 'FlashStart (registration required)|185.236.104.104|doh.flashstart.com|/f17c9ee5|POST' doh-bench.sh
! grep -q '^Mullvad|194.242.2.2|dns.mullvad.net' doh-bench.sh
! grep -q '^Mullvad-DoT|194.242.2.2|dns.mullvad.net' dns-bench.sh
grep -Fq 'SERVER_LIMIT:-$((TOTAL_DOMAINS * (WARMUP_ROUNDS + ROUNDS) * QUERY_TIMEOUT + 5))' doh-bench.sh
grep -Fq '403 Iran|10.202.10.202|dns.403.online|/dns-query|GET|IRAN' doh-bench.sh
grep -Fq '403 Iran Secondary|10.202.10.102|dns.403.online|/dns-query|GET|IRAN' doh-bench.sh
grep -Fq 'Shecan Iran|178.22.122.100|free.shecan.ir|/dns-query|GET|IRAN' doh-bench.sh

grep -q 'DNSTEST_INSTALL_DIR' install.sh
grep -q 'DNSTEST_INSTALL_SHELL' install.sh
grep -q 'DNSTEST_INSTALL_DIR' uninstall.sh
