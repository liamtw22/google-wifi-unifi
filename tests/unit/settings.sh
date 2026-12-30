. /t/setup.sh # saved settings survive restarts and damage
disk; gale-settings load /t/x 2>/dev/null; is "nothing saved yet" "$?" 1; uci set gale.steer.min_signal=-55; uci commit gale; gale-settings save > o; ok "saved" 'grep -q "^settings saved (copy 1" o'
gale-settings load /t/x; ok "come back at the next start" 'tar xzOf /t/x etc/config/gale | grep -q -- -55'; uci set gale.steer.min_signal=-66; uci commit gale; gale-settings save > /dev/null; gale-settings load /t/x; ok "newest of the two copies counts" 'tar xzOf /t/x etc/config/gale | grep -q -- -66'
hurt $((20480 * 4096 + 4096 + 100)); gale-settings load /t/y; ok "newest copy damaged: the one before is used" 'tar xzOf /t/y etc/config/gale | grep -q -- -55'; gale-settings save > /dev/null; is "both copies good after the next save" "$(gale-settings status | grep -c good)" 2
i=0; e=0; while [ $i -lt 4 ]; do head -c 8568 /dev/urandom > f1; head -c 8570 /dev/urandom > f2; gale-settings store /t/f1 > /dev/null & gale-settings store /t/f2 > /dev/null; wait; [ "$(gale-settings status | grep -c good)" = 2 ] || e=$((e + 1)); i=$((i + 1)); done; is "two saves at the same moment" $e 0
gale-settings erase > /dev/null; gale-settings load /t/z 2>/dev/null; is "erased by the reset button" "$?" 1; is "system untouched" "$(content A)" "$(good)"
finish settings
