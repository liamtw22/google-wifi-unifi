. "$(dirname "$0")/lib.sh" # a cable has link while the wireless uplink is in use: both lead to the same network, which must not become a circle
ip link add wan netns child type veth peer name cable netns parent; port cable; ip -n child link set wan master br-lan up; ip -n child link add link wan name wan.20 type vlan id 20; ip -n child link set wan.20 master br-uow20 up; sleep 1.5; set +e; HA=10.0.20.2
once; result "on the cable" "$(reach iot $HA) $(ports)" "yes iotap wan.20"
ip -n child link set wan nomaster; echo wan > /run/held; air; once > /dev/null; result "add-on holds the cable: it leaves the IoT network too" "$(ports)" "iotap phy1-sta0.20"; a=$(got); in_ iot ping -c 1 -W 1 -b 10.0.20.255 > /dev/null 2>&1; b=$(got); result "no circle" "$([ $((b - a)) -lt 200 ] && echo ok || echo $((b - a)) packets)" ok; result "IoT works over the wireless uplink" "$(reach iot $HA)" yes
ip -n child link del phy1-sta0; rm -f /run/held; ip -n child link set wan master br-lan; once > /dev/null; result "back on the cable" "$(reach iot $HA) $(ports)" "yes iotap wan.20"; result "nothing left behind" "$(ls /run/out 2>/dev/null)" ""
# a newer add-on that holds the cable without telling us: a circle forms and the guard has to end it
ip -n child link set wan nomaster; air; in_ child sh "$S" watch > /run/log & w=$!; sleep 1; a=$(got); in_ iot ping -c 1 -W 1 -b 10.0.20.255 > /dev/null 2>&1; sleep .3; b=$(got); result "circle forms in this test" "$([ $((b - a)) -gt 5000 ] && echo yes || echo only $((b - a)) packets)" yes
i=0; while [ $i -lt 20 ] && ! grep -q PROBLEM /run/log; do sleep .5; i=$((i + 1)); done; sleep 1; a=$(got); sleep 1; b=$(got); result "guard ends it" "$([ $((b - a)) -lt 200 ] && echo ok || echo $((b - a)) packets)" ok; result "IoT keeps working over the cable" "$(reach iot $HA) $(ports)" "yes iotap wan.20"
sleep 2; result "wireless side stays out" "$(ports)" "iotap wan.20"; kill $w; grep PROBLEM /run/log | sed 's/^/     /'
once > /dev/null; result "also for the next look" "$(ports)" "iotap wan.20"; GALE_REST=0 in_ child sh "$S" once > /dev/null; result "and may return after the pause" "$(ports)" "iotap phy1-sta0.20 wan.20"; ip -n child link del phy1-sta0
done_ cable
