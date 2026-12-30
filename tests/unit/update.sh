. /t/setup.sh # from the click to a confirmed or refused trial start
disk; is "storage starts with copy A only" "$(state A) / $(state B)" "good, priority 2 / not usable, priority 0"
$GO click > o; is "click without an update" "$(cat o)" "Update clicked, but there is no newer image: nothing installed"
send; rm /tmp/gale-offer/$FILE; cp $IMG /tmp/gale-offer/; printf X | dd of=/tmp/gale-offer/$FILE bs=1 seek=20000000 conv=notrunc 2>/dev/null; $GO check > /dev/null; $GO click > o; is "damaged image: not installed" "$(grep -cE 'does not match its checksum|was not installed' o)" 2; ok "   and no restart" '[ ! -f restarts ]'
send; $GO check > /dev/null; ( sleep 1; $GO click > o2 ) & $GO click > o; wait; is "pressed twice: second one is ignored" "$(cat o2)" "Update clicked again: already installing"; is "installed, one restart" "$(cat restarts)" restart; is "copy B is the image" "$(content B)" "$(good)"; is "copy A untouched" "$(content A)" "$(good)"
is "copy B gets one trial, A stays" "$(state B) / $(state A)" "waiting for its trial start, priority 2 / good, priority 1"
# the new system starts, but has no network
runs $B; touch noip /tmp/.gale-trial; stub bin/sleep :; GALE_LIMIT=8 gale-update trial > o; is "trial without network goes back" "$(tail -n 1 o) $(grep -c . restarts)" "copy B did not come up properly, going back to copy A 2"
rm noip /tmp/.gale-trial; gale-update trial > o; is "trial with network is confirmed" "$(tail -n 1 o)" "copy B works and is now the main copy; copy A is the fallback"; is "both copies usable" "$(state A) / $(state B)" "good, priority 1 / good, priority 2"
gale-update back > /dev/null; is "going back by hand" "$(state A) / $(state B)" "good, priority 2 / good, priority 1"; gale-update install $IMG 0123 > o; is "wrong checksum" "$(cat o)" "STOPPED: the image does not match its checksum"
# the power fails while copy A is written (B runs)
rm bin/sleep; stub bin/sync 'touch /t/writing; /bin/sync; [ ! -f /t/cut ] || kill -9 $PPID'; touch cut; gale-update install $IMG $SHA > o 2>&1; is "cut off while writing: not finished" "$(grep -c READY o)" 0; is "   and copy B still starts" "$(state B)" "good, priority 1"
rm cut bin/sync; gale-update install $IMG $SHA > o; is "the next try completes" "$(state A) / $(content A)" "waiting for its trial start, priority 2 / $(good)"
finish update
