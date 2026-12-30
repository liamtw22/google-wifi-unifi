# Virtual home, in its own network namespaces: ha (Home Assistant, wired IoT) - parent (UniFi access point) ~~ child (Google Wifi) - iot (IoT device). usage: unshare -m bash <test> <gale-mesh-vlan>
set -e; mount -t tmpfs t /run; mkdir -p /run/netns /run/b; S=${1:?}; T=$(cd "$(dirname "$0")"; pwd); n=0; bad=0
printf '#!/bin/sh\necho up\n' > /run/b/ubus; printf '#!/bin/sh\n[ -d /sys/class/net/phy1-sta0 ] && echo phy1-sta0; :\n' > /run/b/jsonfilter; printf '#!/bin/sh\n:\n' > /run/b/logger; chmod +x /run/b/*
export PATH=/run/b:$PATH GALE_VERBOSE=1 GALE_HELD=/run/held GALE_OUT=/run/out GALE_LOOP=/run/loop
in_() { ip netns exec "$@"; }; result() { n=$((n + 1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: '$2' instead of '$3'"; bad=$((bad + 1)); fi; }
bridge() { for b in "${@:2}"; do ip -n "$1" link add "$b" type bridge mcast_snooping 0; ip -n "$1" link set "$b" up; done; }
port() { ip -n parent link set "$1" master br0 up; ip -n parent link add link "$1" name "$1.20" type vlan id 20; ip -n parent link set "$1.20" master br0.20 up; }
air() { ip link add phy1-sta0 netns child type veth peer name air netns parent; port air; ip -n child link set phy1-sta0 master br-lan up; }
reach() { in_ "$1" ping -c 2 -i 0.2 -W 1 $3 "$2" > /dev/null 2>&1 && echo yes || echo no; }; once() { in_ child sh "$S" once; }; ports() { echo $(in_ child ls /sys/class/net/br-uow20/brif); }
got() { in_ ha cat /sys/class/net/ha0/statistics/rx_packets; }; done_() { echo "$1: $((n - bad)) of $n ok"; [ $bad = 0 ]; }
for x in ha parent child iot; do ip netns add $x; ip -n $x link set lo up; done; bridge parent br0 br0.20; bridge child br-lan br-uow20
ip link add ha0 netns ha type veth peer name ha0 netns parent; ip link add iot0 netns iot type veth peer name iotap netns child; ip -n parent link set ha0 master br0.20 up; ip -n child link set iotap master br-uow20 up
ip -n ha addr add 10.0.20.2/24 dev ha0; ip -n ha addr add fd00:20::2/64 dev ha0 nodad; ip -n iot addr add 10.0.20.50/24 dev iot0; ip -n iot addr add fd00:20::50/64 dev iot0 nodad; ip -n ha link set ha0 up; ip -n iot link set iot0 up
