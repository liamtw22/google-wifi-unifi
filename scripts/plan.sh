#!/bin/bash
# Compares out/versions.new with versions.txt (what the newest published version contains) and decides whether a build is needed.
# result: out/plan with build=yes|no, version=YYMMDDNN and note=what is new (one line that Home Assistant shows). "force" builds in any case.
set -euo pipefail; cd "$(dirname "$0")/.."; touch versions.txt
old=$(sed -n 's/^version //p' versions.txt); [ -n "$old" ] || old=0; v=$(date -u +%y%m%d)01; [ "$v" -gt "$old" ] || v=$((old + 1))
val() { sed -n "s/^$2 //p" "$1"; }; note=; add() { note="$note${note:+. }$1"; }
o=$(val versions.txt unifi-openwrt); n=$(val out/versions.new unifi-openwrt); [ "$o" = "$n" ] || add "UniFi add-on ${n%-r*}${o:+ (was ${o%-r*})}"
o=$(val versions.txt release); n=$(val out/versions.new release); [ "$o" = "$n" ] || add "OpenWrt $n${o:+ (was $o)}"
c=$(diff <(grep -vE "^(version|release|own|unifi-openwrt) " versions.txt) <(grep -vE "^(release|own|unifi-openwrt) " out/versions.new) | sed -n 's/^> \([^ ]*\) .*/\1/p') || true
k=$(echo $c | wc -w); [ "$k" = 0 ] || { l=$(echo $c | cut -d' ' -f1-6 | sed 's/ /, /g'); [ "$k" -gt 6 ] && l="$l and $((k - 6)) more"; add "$k updated package$([ "$k" = 1 ] || echo s): $l"; }
gone=$(diff <(grep -vE "^(version|release|own) " versions.txt | cut -d' ' -f1) <(grep -vE "^(release|own) " out/versions.new | cut -d' ' -f1) | sed -n 's/^< //p') || true; [ -z "$gone" ] || add "Removed: $(echo $gone | cut -c1-60)"
[ "$(val versions.txt own)" = "$(val out/versions.new own)" ] || { s=$(git log -1 --format=%s -- files packages.txt keys scripts/build.sh 2>/dev/null || true); add "Own scripts: ${s:-changed}"; }
b=yes; [ -n "$note" ] || { b=no; note="Rebuilt without changes"; }; [ "${1:-}" = force ] && b=yes
note=$(echo "$note" | tr -cd ' -~' | cut -c1-240); printf 'build=%s\nversion=%s\nnote=%s\n' "$b" "$v" "$note" | tee out/plan
