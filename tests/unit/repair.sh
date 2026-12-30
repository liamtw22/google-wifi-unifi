. /t/setup.sh # damage in both copies and the partition tables is found and repaired
disk; gale-update install $IMG $SHA > /dev/null; runs $B; touch /tmp/.gale-trial; stub bin/sleep :; gale-update trial > /dev/null; rm bin/sleep; c() { gale-update check > o 2>&1; }; a=17408; b=134217728; k=16777216
c; c; is "healthy" "$(sort o | tr '\n' ' ')" "OK copy A OK copy B OK partition tables "
hurt $((a + 5000)) $((a + 3000000)) $((a + k + 40)) $((a + k + 8000000)); c; is "copy A damaged: repaired" "$(grep -c '^REPAIRED copy A' o) $(content A)" "1 $(good)"
hurt $((b + 700)) $((b + 4000000)) $((b + k + 5000000)); c; is "running copy B damaged: repaired" "$(grep -c '^REPAIRED copy B' o) $(content B)" "1 $(good)"
hurt 1500; c; is "main partition table damaged: repaired" "$(grep -c '^REPAIRED partition table' o)" 1; hurt $((7733247 * 512 + 20)); c; is "backup table damaged: repaired" "$(grep -c '^REPAIRED partition table' o)" 1; c; is "healthy again" "$(grep -c '^OK' o)" 3
hurt $((a + 90000)) $((b + 950000)); c; is "both copies damaged: reported" "$(grep -c '^PROBLEM' o)" 2
finish repair
