#!/bin/bash
# Runs the unit's own programs from the image, with its storage as a file. Not on a real unit: on a PC through qemu-user (emulates the processor).
# usage (root): unit.sh <unpacked image> <image> <notice> <signature> <public key> [test ...]
set -uo pipefail; R=${1:?}; IMG=${2:?}; L=${3:?}; S=${4:?}; K=${5:?}; shift 5; D=$(cd "$(dirname "$0")/unit"; pwd); [ $# -gt 0 ] || set -- offer update repair settings first-start button; bad=0; T=$(mktemp -d "${TMPDIR:-/tmp}/unit.XXXXXX") || exit 1
# the test systems are only removed once nothing is mounted in them any more
cleanup() { local t; for t in "${T:?}"/*/; do umount "$t/proc" 2>/dev/null; done; grep -q " $T/" /proc/mounts || rm -rf "${T:?}"; }; trap cleanup EXIT
one() { # every test gets its own copy of the system, so they can run side by side
	local t=$1 C=$T/$1 r; cp -a "$R" "$C"; mkdir -p "$C/t/box" "$C/proc" "$C/tmp" "$C/dev"; cp "$D/setup.sh" "$D/$t.sh" "$C/t/"; cp "$IMG" "$L" "$S" "$C/t/box/"; cp "$K" "$C/t/pub"; cp "$K" "$C/etc/gale-update.pub"
	for d in null:3 zero:5 urandom:9; do [ -e "$C/dev/${d%:*}" ] || mknod -m 666 "$C/dev/${d%:*}" c 1 "${d#*:}"; done; mount -t proc proc "$C/proc"
	if [ "$t" != button ]; then chroot "$C" /bin/sh "/t/$t.sh"; return; fi
	chroot "$C" /bin/sh /t/button.sh & local p=$! i; for i in $(seq 90); do (exec 3<>/dev/tcp/127.0.0.1/6054) 2>/dev/null && break; sleep 1; done; python3 "$D/haclient.py" 127.0.0.1 6054 list > "$T/ha.txt" 2>&1; python3 "$D/haclient.py" 127.0.0.1 6054 update 1 5 >> "$T/ha.txt" 2>&1; wait $p; r=$?
	grep -q "entities, end marker True" "$T/ha.txt" || { echo "FAIL Home Assistant's side"; r=1; }; [ $r = 0 ] || tail -n 30 "$T/ha.txt" | cut -c1-300; return $r
}
for t in "$@"; do ( one "$t" > "$T/$t.log" 2>&1; echo $? > "$T/$t.rc" ) & done; wait
for t in "$@"; do echo "== $t"; cat "$T/$t.log"; [ "$(cat "$T/$t.rc")" = 0 ] || { bad=1; echo "^^ $t FAILED"; }; done; exit $bad
