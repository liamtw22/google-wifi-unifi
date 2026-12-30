# Google Wifi as a UniFi access point

Turns a first-generation Google Wifi (AC-1304 or NLS-1304-25, "Gale") into an access point that a UniFi console manages, and keeps it up to date. It combines [OpenWrt](https://openwrt.org) with the [unifi-openwrt](https://github.com/antoniocosta/unifi-openwrt) add-on and a few scripts of its own.

This is a private project, not connected to Google, Ubiquiti or OpenWrt. Use it at your own risk.

## What the scripts add

| | |
|---|---|
| `gale-update` | Two copies of the system. An update goes to the copy that isn't running, is read back and repaired, and gets one trial start. If that fails, the unit goes back by itself |
| `gale-update-offer` | Shows a new version as "Update" in UniFi and Home Assistant and installs it after a click there |
| `gale-settings`, `gale-check` | Keep settings and both copies intact on storage that damages some writes. Checked once a day |
| `gale-ha` | Home Assistant sees the unit as an ESPHome device: update, sensors, and the light with effects |
| `gale-mesh-vlan` | Carries separate networks such as IoT over a wireless uplink, and ends network loops |
| `gale-steer` | Asks devices with a good signal to move from 2.4 to 5 GHz |

## How updates work

1. Four times a day a workflow compares the newest OpenWrt release of the series in `series`, the add-on and all packages with `versions.txt`.
2. If anything is new, it builds an image and runs the tests in `tests/`. If one fails, nothing is published and an issue is opened.
3. The image is published as a release, with a signed notice.
4. Units look at the newest release every hour, check the signature against the key they carry, and offer it. **Nothing installs itself.**

The three newest releases are kept. A new OpenWrt series is not followed automatically; an issue says when there is one. GitHub pauses scheduled workflows after 60 days without any change in a public project; they can be switched on again under Actions.

## Setting it up for yourself

Images from here only accept updates signed with the key of this project. For your own: fork it, make a key pair with OpenWrt's `usign -G -p files/etc/gale-update.pub -s google_wifi_updates.sec`, commit the public part, and store the content of the secret part as the Actions secret `SIGN_KEY`. Never commit the secret part.

Published images contain no access key, and passwords are off for the command line. To convert a unit, build your own image with the details of your home in a separate folder (`home/` is never uploaded):

```
home/etc/dropbear/authorized_keys     your SSH key
home/etc/gale-home                    settings, for example: add_list gale.ha.allow='<Home Assistant's address>'
```

```
bash scripts/prepare.sh && bash scripts/plan.sh force
HOME_FILES=$PWD/home bash scripts/build.sh <version> https://github.com/<owner>/<project>/releases/latest/download
```

The unit keeps these details when it is updated from here later.

## License

GPL-2.0-or-later, see `LICENSE`. Images contain OpenWrt ([source](https://git.openwrt.org/openwrt/openwrt.git)) and unifi-openwrt ([source](https://github.com/antoniocosta/unifi-openwrt)) in the versions listed in `versions.txt`, each under its own license.
