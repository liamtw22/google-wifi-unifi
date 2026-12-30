// Reads or edits the partition table that Google's startup firmware uses to choose a system copy. Works on files only.
// gpt.uc show <table>  |  gpt.uc edit <table> <new table> <new backup> <disk sectors> A=<prio>,<tries>,<ok> B=<prio>,<tries>,<ok>
import { open } from 'fs';
let crct = [];
for (let i = 0; i < 256; i++) { let c = i; for (let k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320 ^ (c >> 1)) : (c >> 1); push(crct, c); }
function crc32(s) { let c = 0xFFFFFFFF, n = length(s); for (let i = 0; i < n; i++) c = crct[(c ^ ord(s, i)) & 255] ^ (c >> 8); return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF; }
function num(s, o, n) { let v = 0; for (let i = n - 1; i >= 0; i--) v = v * 256 + ord(s, o + i); return v; }
function le(v, n) { let r = ''; for (let i = 0; i < n; i++) { r += chr(v & 255); v = v >> 8; } return r; }
function put(s, o, x) { return substr(s, 0, o) + x + substr(s, o + length(x)); }
function zeros(n) { let r = ''; for (let i = 0; i < n; i++) r += chr(0); return r; }
function load(f) { let h = open(f, 'r'), s = h ? h.read(17408) : null; if (h) h.close(); return s; }
function save(f, s) { let h = open(f, 'w'); if (!h || h.write(s) != length(s)) exit(3); h.close(); }
function fail(m) { warn(m + '\n'); exit(2); }
let t = load(ARGV[1]);
// check <table> <backup>: prints "ok|bad ok|bad same|differ".  rebuild <table> <backup> <new table> <disk sectors>: main table from the backup
function good(h, e, my) { return length(h) == 512 && substr(h, 0, 8) == 'EFI PART' && num(h, 12, 4) == 92 && num(h, 24, 8) == my && crc32(put(substr(h, 0, 92), 16, zeros(4))) == num(h, 16, 4) && crc32(e) == num(h, 88, 4); }
if (ARGV[0] == 'check' || ARGV[0] == 'rebuild') {
	let b = load(ARGV[2]), be = substr(b, 0, 16384), bh = substr(b, 16384, 512);
	if (ARGV[0] == 'check') {
		let m = good(substr(t, 512, 512), substr(t, 1024), 1) && ord(t, 510) == 0x55 && ord(t, 511) == 0xAA, k = good(bh, be, num(bh, 24, 8)) && num(bh, 24, 8) > 600000;
		print(m ? 'ok ' : 'bad ', k ? 'ok ' : 'bad ', substr(t, 1024) == be ? 'same' : 'differ', '\n'); exit(0);
	}
	let disk = +ARGV[4]; if (!good(bh, be, disk - 1)) fail('the backup table is damaged too');
	let x = put(put(put(bh, 24, le(1, 8)), 32, le(disk - 1, 8)), 72, le(2, 8)), mbr = substr(t, 0, 512);
	if (ord(mbr, 510) != 0x55 || ord(mbr, 511) != 0xAA || ord(mbr, 450) != 0xEE) mbr = zeros(446) + '\x00\x00\x02\x00\xee\xff\xff\xff' + le(1, 4) + le(disk - 1, 4) + zeros(48) + '\x55\xaa';
	x = put(x, 16, zeros(4)); x = put(x, 16, le(crc32(substr(x, 0, 92)), 4)); save(ARGV[3], mbr + x + be); exit(0);
}
if (!t || length(t) != 17408 || substr(t, 512, 8) != 'EFI PART') fail('no partition table');
let h = substr(t, 512, 512), e = substr(t, 1024, 16384);
if (num(h, 12, 4) != 92 || num(h, 80, 4) != 128 || num(h, 84, 4) != 128 || num(h, 72, 8) != 2) fail('unexpected table layout');
if (crc32(put(substr(h, 0, 92), 16, zeros(4))) != num(h, 16, 4) || crc32(e) != num(h, 88, 4)) fail('damaged partition table');
function ent(n) { return substr(e, (n - 1) * 128, 128); }
function flags(n) { let x = ent(n), a = ord(x, 54), b = ord(x, 55); return { start: num(x, 32, 8), end: num(x, 40, 8), prio: a & 15, tries: a >> 4, ok: b & 1 }; }
if (ARGV[0] == 'show') {
	for (let s in [ [ 'A', 1 ], [ 'B', 3 ] ]) { let f = flags(s[1]); print(s[0], ' ', f.start, ' ', f.prio, ' ', f.tries, ' ', f.ok, '\n'); }
	exit(0);
}
if (ARGV[0] != 'edit' || length(ARGV) != 7) fail('usage');
let disk = +ARGV[4];
if (flags(1).start != 34 || flags(2).start != 32802 || flags(2).end != 245793 || disk < 600000) fail('not the expected first system copy');
if (!flags(3).start) { // the second copy: 128 to 248 MB, unused space
	let k = ent(1), r = ent(2);
	k = put(put(put(put(k, 31, chr(3)), 32, le(262144, 8)), 40, le(294911, 8)), 48, substr(k, 48, 6) + le(0, 2));
	r = put(put(put(r, 31, chr(4)), 32, le(294912, 8)), 40, le(507903, 8));
	if (substr(k, 0, 32) == substr(ent(1), 0, 32)) fail('ids');
	k = put(k, 56, 'k\0e\0r\0n\0e\0l\0-\0b\0'); r = put(r, 56, 'r\0o\0o\0t\0f\0s\0-\0b\0');
	e = put(put(e, 256, k), 384, r);
}
if (flags(3).start != 262144 || flags(4).start != 294912 || flags(4).end != 507903) fail('unexpected second system copy');
for (let i = 5; i < 7; i++) {
	let m = match(ARGV[i], /^([AB])=([0-9]+),([0-9]+),([01])$/); if (!m || +m[2] > 15 || +m[3] > 15) fail('bad flags');
	let n = m[1] == 'A' ? 1 : 3, x = ent(n);
	e = put(e, (n - 1) * 128 + 54, chr(+m[2] | (+m[3] << 4)) + chr((ord(x, 55) & 254) | +m[4]));
}
function header(my, alt, at) {
	let x = put(put(put(put(h, 24, le(my, 8)), 32, le(alt, 8)), 48, le(disk - 34, 8)), 72, le(at, 8));
	x = put(put(x, 88, le(crc32(e), 4)), 16, zeros(4)); return put(x, 16, le(crc32(substr(x, 0, 92)), 4));
}
save(ARGV[2], substr(t, 0, 512) + header(1, disk - 1, 2) + e); save(ARGV[3], e + header(disk - 1, 1, disk - 33));
