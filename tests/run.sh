#!/bin/bash
# All tests for the image in out/. usage (root): run.sh ; ends with an error if a single check fails, and then nothing is published
set -uo pipefail; cd "$(dirname "$0")/.."; WORK=${WORK:-$PWD/work}; IMG=$(ls out/gw-*.bin); T=$(mktemp -d) || exit 1; trap 'rm -rf "${T:?}"' EXIT; U=$WORK/builder/staging_dir/host/bin/usign
# signed with a key that only exists for this test
"$U" -G -s "$T/sec" -p "$T/pub" -c test; V=$(basename "$IMG" .bin); V=${V#gw-}; { echo "$V $(sha256sum < "$IMG" | cut -d' ' -f1) $(stat -c %s "$IMG") gw-$V.bin"; echo "test note"; } > "$T/latest"; "$U" -S -m "$T/latest" -s "$T/sec" -x "$T/latest.sig"
r=0; echo "== plan"; bash tests/plan.sh || r=1; echo "== image"; bash tests/image.sh "$IMG" "$T/root" || r=1
for m in wireless cable; do unshare -m bash tests/mesh/$m.sh files/usr/sbin/gale-mesh-vlan > "$T/$m" 2>&1 & eval "p_$m=$!"; done
bash tests/unit.sh "$T/root" "$IMG" "$T/latest" "$T/latest.sig" "$T/pub" || r=1
for m in wireless cable; do eval "wait \$p_$m" || r=1; echo "== mesh: $m"; cat "$T/$m"; done
[ $r = 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"; exit $r
