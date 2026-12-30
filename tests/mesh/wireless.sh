. "$(dirname "$0")/lib.sh" # IoT devices on a wireless Google Wifi reach the wired ones
ip netns add lan; ip netns add pc; ip link add lan0 netns lan type veth peer name lanap netns child; ip link add pc0 netns pc type veth peer name pc0 netns parent; ip -n child link set lanap master br-lan up; ip -n parent link set pc0 master br0 up
ip -n lan addr add 10.0.1.60/24 dev lan0; ip -n pc addr add 10.0.1.5/24 dev pc0; ip -n lan link set lan0 up; ip -n pc link set pc0 up; air; sleep 2.5; set +e; HA=10.0.20.2
result "add-on alone: main network works" "$(reach lan 10.0.1.5)" yes; result "add-on alone: IoT does not (if it does, our part is no longer needed)" "$(reach iot $HA)" no; once
result "IoT device to Home Assistant" "$(reach iot $HA)" yes; result "Home Assistant to IoT device" "$(reach ha 10.0.20.50)" yes; result "IPv6, as Matter uses" "$(reach iot fd00:20::2)" yes; result "full-size packets, not split" "$(reach iot $HA "-M do -s 1472")" yes; result "main network still works" "$(reach lan 10.0.1.5)" yes
hear() { in_ $2 python3 "$T/probe.py" listen $3 2.2 > /run/o & sleep .5; in_ $4 python3 "$T/probe.py" send $5 $1; wait $!; cat /run/o; }
result "discovery from Home Assistant" "$(hear a iot iot0 ha ha0)" "a:broadcast a:mDNS4 a:mDNS6 a:matter-group6"; result "discovery from the IoT device" "$(hear b ha ha0 iot iot0)" "b:broadcast b:mDNS4 b:mDNS6 b:matter-group6"; result "main network does not hear IoT" "$(hear c lan lan0 ha ha0)" NOTHING
ip -n child link del phy1-sta0; once; result "wireless link down" "$(reach iot $HA)" no; air; once; sleep .5; result "wireless link back" "$(reach iot $HA)" yes; once; result "one tagged port only" "$(ip -n child -o link show type vlan | wc -l)" 1
ip -n child link del br-uow20; once; result "network removed in UniFi: nothing left" "$(ip -n child -o link show type vlan | wc -l)" 0
done_ wireless
