#!/bin/bash
# Writes the notice that units look for and signs it. usage: SIGN_KEY="<content of the secret key file>" sign.sh <version> <note>
# result: out/latest ("version sha256 bytes file", then the note) and out/latest.sig, in the format of OpenWrt's usign. A signature that does not fit files/etc/gale-update.pub stops it.
set -euo pipefail; umask 077; cd "$(dirname "$0")/.."; V=$1; I=out/gw-$V.bin; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; bytes() { dd bs=1 skip="$1" count="$2" 2>/dev/null; }
{ echo "$V $(sha256sum < "$I" | cut -d' ' -f1) $(stat -c %s "$I") gw-$V.bin"; [ -z "${2:-}" ] || echo "$2"; } > out/latest; chmod 644 out/latest
printf '%s\n' "${SIGN_KEY:?the signing key is missing}" | tr -d '\r' | grep -v "^untrusted comment" | base64 -d > "$T/k"; [ "$(stat -c %s "$T/k")" = 104 ] && [ "$(head -c 4 "$T/k")" = EdBK ] || { echo "this is not a usign secret key"; exit 1; }
[ "$(bytes 4 4 < "$T/k" | od -An -tu1 | tr -d ' ')" = 0000 ] || { echo "the key has a password"; exit 1; }
tail -n 1 files/etc/gale-update.pub | base64 -d > "$T/p"; [ "$(bytes 32 8 < "$T/k" | od -An -tx1)" = "$(bytes 2 8 < "$T/p" | od -An -tx1)" ] || { echo "the key does not belong to files/etc/gale-update.pub"; exit 1; }
{ printf '\x30\x2e\x02\x01\x00\x30\x05\x06\x03\x2b\x65\x70\x04\x22\x04\x20'; bytes 40 32 < "$T/k"; } | openssl pkey -inform DER -out "$T/sec.pem"
{ printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; tail -c 32 "$T/p"; } | openssl pkey -pubin -inform DER -out "$T/pub.pem"
openssl pkeyutl -sign -rawin -inkey "$T/sec.pem" -in out/latest -out "$T/s"; openssl pkeyutl -verify -rawin -pubin -inkey "$T/pub.pem" -in out/latest -sigfile "$T/s" > /dev/null
{ echo "untrusted comment: signed by key $(bytes 2 8 < "$T/p" | od -An -tx1 | tr -d ' \n')"; { printf Ed; bytes 2 8 < "$T/p"; cat "$T/s"; } | base64 -w 0; echo; } > out/latest.sig; chmod 644 out/latest.sig; cat out/latest out/latest.sig
