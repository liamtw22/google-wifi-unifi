. /t/setup.sh # Home Assistant's Install button: haclient.py plays Home Assistant
disk; send; $GO check > /dev/null; uci set gale.ha.port=6054; uci add_list gale.ha.allow=127.0.0.1; [ -z "$HA" ] || uci add_list gale.ha.allow=$HA; uci commit gale; ucode /usr/sbin/gale-ha > ha.log 2>&1 & G=$!
i=0; while [ $i -lt 400 ] && [ ! -f restarts ]; do sleep 1; i=$((i + 1)); done; sleep 2; kill $G; is "Install in Home Assistant: installed, one restart" "$(cat restarts 2>/dev/null)" restart; is "copy B is the image" "$(content B)" "$(good)"; is "noted as pending" "$(cat /etc/unifi-openwrt/update-pending)" $NEW
[ $bad = 0 ] || { cat ha.log log | tail -n 20; }
finish button
