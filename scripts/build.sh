#!/bin/bash
# Builds the image from what prepare.sh got. usage: build.sh <version YYMMDDNN> [web folder that units look at] ; result: out/gw-<version>.bin
# HOME_FILES=<folder>: also puts in the files of one home (access key, addresses). For converting a new unit only, never publish such an image.
set -euo pipefail; cd "$(dirname "$0")/.."; TOP=$PWD; WORK=${WORK:-$TOP/work}; V=$1; URL=${2:-}; IB=$WORK/builder; R=$TOP/out/root; F=$IB/files
[[ $V =~ ^[0-9]{8}$ ]] || { echo "version must be 8 digits: YYMMDDNN"; exit 1; }
rm -rf "$F" "$TOP"/out/gw-*.bin; cp -r files "$F"; mkdir -p "$F"/{etc/init.d,etc/rc.button,lib/preinit,usr/share/ucode/wifi}; echo "$V" > "$F/etc/gale-version"
patched() { [ "$(diff "$R/$1" "$F/$1" | grep -c "^$2")" = "$3" ] || { echo "OpenWrt's /$1 has changed: the change we make to it no longer fits"; exit 1; }; }
# run from memory instead of the settings area, which this unit's storage would damage
sed 's/^\tmount_root start .*/\tmount_root ram/' "$R/lib/preinit/80_mount_root" > "$F/lib/preinit/80_mount_root"; patched lib/preinit/80_mount_root ">.*mount_root ram$" 1
sed '/^\tmount_root done$/d' "$R/etc/init.d/done" > "$F/etc/init.d/done"; patched etc/init.d/done "<.*mount_root done$" 1; ! grep -q mount_root "$F/etc/init.d/done"
# OpenWrt takes 192.168.1.1 for a few seconds at every start, and for as long as its safe mode runs. In many homes that is the router, so use another one
sed -e 's/^pi_ip="192.168.1.1"$/pi_ip="192.168.77.1"/' -e 's/^pi_broadcast="192.168.1.255"$/pi_broadcast="192.168.77.255"/' "$R/lib/preinit/00_preinit.conf" > "$F/lib/preinit/00_preinit.conf"; patched lib/preinit/00_preinit.conf ">.*192.168.77" 2
sed -e 's/^OVERLAY=.*/OVERLAY=memory/' -e 's/factoryreset -y/gale-settings erase/' "$R/etc/rc.button/reset" > "$F/etc/rc.button/reset"; patched etc/rc.button/reset ">" 2; grep -q "gale-settings erase" "$F/etc/rc.button/reset"
# devices on the separate networks (IoT) are not thrown off for missing a few replies; phones and laptops keep the normal rule
sed "s/^\tconfig.bridge = config.network_bridge;/&\n\tif (index(config.network_bridge ?? '', 'br-uow') == 0)\n\t\tconfig.disassoc_low_ack = 0;/" "$R/usr/share/ucode/wifi/ap.uc" > "$F/usr/share/ucode/wifi/ap.uc"; patched usr/share/ucode/wifi/ap.uc ">" 2
[ -z "$URL" ] || sed -i "s|^config update 'update'|&\n\toption url '$URL'|" "$F/etc/config/gale"
[ -z "${HOME_FILES:-}" ] || { cp -r "$HOME_FILES/." "$F/"; echo "NOTE: this image contains details of one home"; }
find "$F" -type d -exec chmod 755 {} +; find "$F" -type f -exec chmod 644 {} +; chmod 755 "$F"/etc/init.d/* "$F"/etc/rc.button/* "$F"/usr/sbin/* "$F"/etc/uci-defaults/*; [ ! -d "$F/etc/dropbear" ] || { chmod 700 "$F/etc/dropbear"; chmod 600 "$F"/etc/dropbear/*; }
cd "$IB"; rm -rf bin; make image DISABLED_SERVICES="dnsmasq odhcpd uhttpd snmpd" PROFILE=google_wifi FILES=files EXTRA_IMAGE_NAME=unifi PACKAGES="$(grep -v '^#' "$TOP/packages.txt" | tr '\n' ' ')" > "$TOP/out/build.log" 2>&1 || { tail -n 60 "$TOP/out/build.log"; exit 1; }
cp bin/targets/ipq40xx/chromium/*factory.bin "$TOP/out/gw-$V.bin"; sed 's/ - / /' bin/targets/ipq40xx/chromium/*.manifest | diff - <(grep -vE "^(release|own) " "$TOP/out/versions.new") || { echo "the package versions changed during the build, the next run tries again"; exit 1; }
cd "$TOP"; { echo "version $V"; cat out/versions.new; } > out/versions.txt; ls -l "out/gw-$V.bin"
