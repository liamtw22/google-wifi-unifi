. /t/setup.sh # when is an update offered in UniFi, and when not
q() { $GO check > /dev/null; }; q; is "nothing published: up to date" "$(unifi)" $UP
version $OFF; q; is "offered file lost in a restart: Update disappears" "$(unifi)" $UP
send; q; is "newer version: offered" "$(unifi)" $OFF; q; is "still offered an hour later" "$(unifi)" $OFF; is "file is not stored twice" "$(ls $ON | grep -c image)" 0; is "with its note" "$(sed -n 2p $ON/offered)" "$(sed -n 2p box/latest)"
echo $NEW > /etc/gale-version; q; is "same version already runs: not offered" "$(unifi)" $UP; echo $OLD > /etc/gale-version
version 6.9.9.20000; q; is "offered with another UniFi version too" "$(unifi)" $OFF; echo $NEW > /etc/gale-version; q; is "and that version comes back afterwards" "$(unifi)" 6.9.9.20000; q; is "and stays" "$(unifi)" 6.9.9.20000; echo $OLD > /etc/gale-version; version $UP; rm -f /etc/unifi-openwrt/version-normal
echo $NEW > /etc/unifi-openwrt/update-failed; q; is "version that failed before: not offered" "$(unifi)" $UP; rm /etc/unifi-openwrt/update-failed
sed -i "s/^$NEW/$((NEW + 1))/" /tmp/gale-offer/latest; q; is "changed notice: not offered" "$(unifi)" $UP; send; sed -i '2s/./X/20' /etc/gale-update.pub; q; is "signed with another key: not offered" "$(unifi)" $UP; cp pub /etc/gale-update.pub
touch $ON/busy; is "no new check while installing" "$($GO check)" "an update is being installed right now"; rm $ON/busy
nosend; uci set gale.update.url=http://127.0.0.1:9; uci commit gale; q; is "web folder not reachable: nothing changes" "$(unifi)" $UP
finish offer
