#!/bin/bash
# Gets the image builder for the newest OpenWrt release of our series and lists what an image would contain today.
# result: out/versions.new (release, checksum of our own files, every package with its version) and out/root (the packages, unpacked)
# Needs a path without spaces. WORK keeps downloads for the next run; RELEASE picks a certain release.
set -euo pipefail; cd "$(dirname "$0")/.."; TOP=$PWD; WORK=${WORK:-$TOP/work}; mkdir -p "$WORK/dl" out; WORK=$(cd "$WORK"; pwd)
B=https://downloads.openwrt.org; S=$(cat series); # a download that hangs (under 50 KB/s for 20 s) is started again
get() { curl -fsS --retry 8 --retry-delay 5 --connect-timeout 20 --speed-limit 50000 --speed-time "${STALL:-20}" "$@"; }
all=$(get $B/.versions.json | grep -oE "\"${S//./\\.}\.[0-9]+\"" | tr -d '"' | sort -Vur)
for R in ${RELEASE:-$all}; do F=openwrt-imagebuilder-$R-ipq40xx-chromium.Linux-x86_64; U=$B/releases/$R/targets/ipq40xx/chromium; get "$U/sha256sums" 2>/dev/null | grep " \*$F.tar.zst$" > out/builder.sha && break; done   # a brand-new release may not be complete yet
[ -s out/builder.sha ] || { echo "no image builder found for OpenWrt $S"; exit 1; }
( cd "$WORK"; sha256sum -c --quiet "$TOP/out/builder.sha" 2>/dev/null ) || { rm -f "$WORK"/openwrt-imagebuilder-*.tar.zst; get -o "$WORK/$F.tar.zst" "$U/$F.tar.zst"; ( cd "$WORK"; sha256sum -c "$TOP/out/builder.sha" ); }
find "$WORK/dl" -type f -mtime +90 -delete; rm -rf "$WORK/builder"; mkdir "$WORK/builder"; tar -C "$WORK/builder" --strip-components=1 -xf "$WORK/$F.tar.zst"
cd "$WORK/builder"; rm -rf dl; ln -s "$WORK/dl" dl
# the add-on comes from its own package source; like OpenWrt's packages it is only accepted with the right signature
cp "$TOP/keys/unifi-openwrt.pem" keys/; echo "https://antoniocosta.github.io/unifi-openwrt/arm_cortex-a7_neon-vfpv4/packages.adb" >> repositories
make -s manifest PROFILE=google_wifi PACKAGES="$(grep -v '^#' "$TOP/packages.txt" | tr '\n' ' ')" > "$TOP/out/packages" 2> "$TOP/out/prepare.log" || { tail -n 40 "$TOP/out/prepare.log"; exit 1; }
grep -q "^unifi-openwrt " "$TOP/out/packages" && [ "$(wc -l < "$TOP/out/packages")" -gt 100 ] || { echo "the package list is not complete"; tail -n 40 "$TOP/out/prepare.log"; exit 1; }
rm -rf "$TOP/out/root"; cp -a build_dir/target-*/root-ipq40xx "$TOP/out/root"
cd "$TOP"; { echo "release $R"; echo "own $(find files packages.txt keys scripts/build.sh -type f | LC_ALL=C sort | xargs -d '\n' cat | sha256sum | cut -c1-16)"; sed 's/ - / /' out/packages; } > out/versions.new
echo "OpenWrt $R, UniFi add-on $(sed -n 's/^unifi-openwrt //p' out/versions.new), $(wc -l < out/packages) packages"
