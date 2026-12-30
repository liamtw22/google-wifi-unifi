#!/bin/bash
# Does plan.sh notice what is new, and only that? usage: plan.sh
set -uo pipefail; P=$(cd "$(dirname "$0")/.."; pwd)/scripts/plan.sh; T=$(mktemp -d) || exit 1; trap 'rm -rf "${T:?}"' EXIT; mkdir "$T/scripts" "$T/out"; cp "$P" "$T/scripts/"; cd "$T"; n=0; bad=0; today=$(date -u +%y%m%d)
old() { printf 'version %s\nrelease 25.12.7\nown aaa\nbusybox 1.37.0-r5\nlibfoo 1.0-r1\nunifi-openwrt 0.6.1-r1\n' "${1:-26010101}" > versions.txt; }
new() { printf 'release %s\nown %s\nbusybox %s\nlibfoo 1.0-r1\nunifi-openwrt %s-r1\n' "$1" "$2" "$3" "$4" > out/versions.new; }
is() { n=$((n + 1)); bash scripts/plan.sh ${4:-} > /dev/null 2>&1; r="$(sed -n 's/^build=//p' out/plan) $(sed -n 's/^note=//p' out/plan)"; if [ "$r" = "$2 $3" ]; then echo "ok   $1"; else echo "FAIL $1: '$r'"; bad=$((bad + 1)); fi; }
v() { n=$((n + 1)); r=$(sed -n 's/^version=//p' out/plan); if [ "$r" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: '$r' instead of '$2'"; bad=$((bad + 1)); fi; }
old; new 25.12.7 aaa 1.37.0-r5 0.6.1; is "nothing new" no "Rebuilt without changes"; is "nothing new, but asked for" yes "Rebuilt without changes" force; v "first version of a day" "${today}01"
new 25.12.7 aaa 1.37.0-r6 0.6.1; is "one package" yes "1 updated package: busybox"; new 25.12.7 aaa 1.37.0-r5 0.7.0; is "add-on" yes "UniFi add-on 0.7.0 (was 0.6.1)"
new 25.12.8 aaa 1.37.0-r6 0.6.2; is "everything" yes "UniFi add-on 0.6.2 (was 0.6.1). OpenWrt 25.12.8 (was 25.12.7). 1 updated package: busybox"; new 25.12.7 bbb 1.37.0-r5 0.6.1; is "own scripts" yes "Own scripts: changed"
old "${today}04"; is "again on the same day" yes "Own scripts: changed"; v "next number" "${today}05"; rm versions.txt; is "very first build" yes "UniFi add-on 0.6.1. OpenWrt 25.12.7. 2 updated packages: busybox, libfoo. Own scripts: changed"; v "very first number" "${today}01"
echo "plan: $((n - bad)) of $n ok"; [ $bad = 0 ]
