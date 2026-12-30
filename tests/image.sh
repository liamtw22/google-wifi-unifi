#!/bin/bash
# Looks inside a finished image without starting it. usage (root): image.sh <image> <folder for its files, must not exist yet>
set -uo pipefail; IMG=${1:?}; R=${2:?}; cd "$(dirname "$0")/.."; n=0; bad=0; ok() { n=$((n + 1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=$((bad + 1)); fi; }
[ ! -e "$R" ] || { echo "$R exists already"; exit 1; }
V=$(sed -n 's/^version //p' out/versions.txt); sq=$(mktemp); tail -c +$((32802 * 512 + 1)) "$IMG" > "$sq"; "${UNSQUASHFS:-unsquashfs}" -q -n -d "$R" "$sq" > /dev/null 2>&1; rm -f "${sq:?}"
ok "startup and system areas are in their places" '[ "$(dd if="$IMG" bs=512 skip=34 count=1 2>/dev/null | head -c 8)" = CHROMEOS ] && [ "$(dd if="$IMG" bs=512 skip=32802 count=1 2>/dev/null | head -c 4)" = hsqs ]'
ok "small enough for both system copies" '[ $(stat -c %s "$IMG") -lt $(((61440 + 16401) * 1024)) ]'
ok "carries version $V" '[ "$(cat "$R/etc/gale-version")" = "$V" ]'
own=0; while read -r f; do f=${f#files/}; [ "$f" = etc/config/gale ] && continue; cmp -s "files/$f" "$R/$f" || { echo "     differs: $f"; own=1; }; done < <(find files -type f); ok "contains our own files unchanged" '[ $own = 0 ]'
ok "own programs can be started" '[ -z "$(find "$R"/usr/sbin/gale-* "$R"/etc/init.d/gale-* "$R/etc/rc.button/reset" "$R/etc/init.d/done" ! -perm -755)" ]'
for s in gale-update gale-settings gale-check gale-ha gale-mesh-vlan gale-steer gale-leds unifi-openwrt; do ok "$s starts with the system" 'ls "$R"/etc/rc.d/S*$s > /dev/null 2>&1'; done
for s in dnsmasq odhcpd uhttpd snmpd; do ok "$s does not start" '! ls "$R"/etc/rc.d/S*$s > /dev/null 2>&1'; done
ok "runs from memory, not from the damaged settings area" 'grep -q "mount_root ram" "$R/lib/preinit/80_mount_root" && ! grep -q mount_root "$R/etc/init.d/done"'
ok "does not take the router's address while it starts" '! grep -q "192.168.1.1\"" "$R/lib/preinit/00_preinit.conf" && grep -q "^pi_ip=\"192.168.77.1\"" "$R/lib/preinit/00_preinit.conf"'
ok "the clock service starts again once the network is up" 'grep -q "sysntpd restart" "$R/etc/hotplug.d/iface/90-gale-clock"'
ok "reset button erases our saved settings" 'grep -q "gale-settings erase" "$R/etc/rc.button/reset"'
ok "IoT devices are not thrown off for missed replies" 'grep -q "config.disassoc_low_ack = 0" "$R/usr/share/ucode/wifi/ap.uc"'
# what our scripts expect from the add-on: if a new version words or stores these differently, the Update button or first setup would break
ok "add-on still announces the Update click as we expect" 'grep -qa "UPGRADE requested to" "$R/usr/bin/uow"'
for o in inform_url uplink_port hw_caps mesh_uplink model apply; do ok "add-on still knows the setting $o" 'grep -qaE "\b$o\b" "$R/usr/bin/uow" "$R/etc/init.d/unifi-openwrt" "$R/etc/config/unifi-openwrt"'; done
ok "add-on still notes held cables where we look" 'grep -qa "mesh.held" "$R/usr/bin/uow" "$R"/etc/init.d/*'
ok "add-on still names the wireless uplink unifi_mesh" 'grep -qa "unifi_mesh" "$R/usr/bin/uow"'
ok "add-on still keeps its state in state.json" 'grep -qa "state.json" "$R/usr/bin/uow"'
# nothing of anybody's home in a published image
if [ -z "${HOME_FILES:-}" ]; then ok "no access key and no home details inside" '[ ! -s "$R/etc/dropbear/authorized_keys" ] && [ ! -e "$R/etc/gale-home" ] && ! grep -qE "^[^#]*list allow" "$R/etc/config/gale"'; ok "no Wi-Fi networks preset" '[ ! -s "$R/etc/config/wireless" ]'; fi
echo "image: $((n - bad)) of $n ok"; [ $bad = 0 ]
