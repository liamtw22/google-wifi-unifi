# common part, inside the copied system: the storage chip is a file, nothing here can restart or change a real unit
[ -d /t/box ] && [ ! -b /dev/mmcblk0 ] || { echo "only for the test system"; exit 1; }
cd /t; read NEW SHA LEN FILE < box/latest; IMG=/t/box/$FILE; OLD=$((NEW - 1)); SECTORS=7733248; UP=6.8.2.15592; OFF=6.8.1.15000; n=0; bad=0; PATH=/t/bin:/usr/sbin:/usr/bin:/sbin:/bin; export PATH; mkdir -p bin /tmp /var/lock /var/run /etc/unifi-openwrt/state
ok() { n=$((n + 1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=$((bad + 1)); fi; }; is() { n=$((n + 1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: '$2' instead of '$3'"; bad=$((bad + 1)); fi; }
finish() { echo "$1: $((n - bad)) of $n ok"; [ $bad = 0 ]; exit $?; }
stub() { rm -f "${1:?}"; printf '#!/bin/sh\n%s\n' "$2" > $1; chmod 755 $1; }
stub /sbin/reboot 'echo restart >> /t/restarts'; stub /etc/init.d/unifi-openwrt 'case $1 in stop) rm -f /t/uow ;; start) touch /t/uow ;; esac'
stub bin/pidof '[ -f /t/uow ] && echo 1'; stub bin/ip '[ -f /t/noip ] || echo "    inet 192.0.2.10/24"'; stub bin/logger 'shift 2; echo "$*" >> /t/log'; touch uow; mkdir -p /sys/class/ieee80211/phy0 /sys/class/ieee80211/phy1
# the real programs with the test storage. Home Assistant's part starts programs without any settings, so these go into a small wrapper
for p in gale-update gale-settings; do mv /usr/sbin/$p /usr/sbin/$p.real; stub /usr/sbin/$p "PATH=$PATH GALE_SECTORS=$SECTORS GALE_CMDLINE=/t/cmdline GALE_VERBOSE=1 exec /usr/sbin/$p.real \"\$@\""; done
DISK=/dev/mmcblk0; runs() { echo "cros_secure root=PARTUUID=5452574f-2211-4433-5566-778899aabb0$1/PARTNROFF=1 rootwait" > cmdline; }; A=1; B=3
# a unit's storage: the image as copy A, both partition tables, room for copy B
disk() { dd if=/dev/null of=$DISK bs=512 seek=$SECTORS 2>/dev/null; dd if=$IMG of=$DISK bs=1048576 conv=notrunc 2>/dev/null; head -c 17408 $IMG > t0; ucode /usr/lib/gale/gpt.uc edit t0 t1 t2 $SECTORS A=2,0,1 B=0,0,0 && dd if=t1 of=$DISK conv=notrunc 2>/dev/null && dd if=t2 of=$DISK bs=512 seek=$((SECTORS - 33)) conv=notrunc 2>/dev/null; runs $A; }
content() { local at=34; [ $1 = B ] && at=262144; dd if=$DISK bs=512 skip=$at count=$(((LEN - 17408 + 511) / 512)) 2>/dev/null | head -c $((LEN - 17408)) | sha256sum | cut -c1-20; }; good() { tail -c +17409 $IMG | sha256sum | cut -c1-20; }
state() { gale-update status | sed -n "s/^copy $1: //p"; }; hurt() { local o; for o in "$@"; do printf Z | dd of=$DISK bs=1 seek=$o conv=notrunc 2>/dev/null; done; }
version() { echo "{ \"version\": \"$1\" }" > /etc/unifi-openwrt/state/state.json; }; unifi() { sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' /etc/unifi-openwrt/state/state.json; }
nosend() { rm -f /tmp/gale-offer/*; [ ! -d /tmp/gale-offer ] || rmdir /tmp/gale-offer; }; send() { nosend; mkdir /tmp/gale-offer; ln box/$FILE /tmp/gale-offer/; cp box/latest.sig box/latest /tmp/gale-offer/; }; GO=gale-update-offer; ON=/tmp/.gale-offer
version $UP; echo $OLD > /etc/gale-version; uci -q delete gale.update.url; uci commit gale
