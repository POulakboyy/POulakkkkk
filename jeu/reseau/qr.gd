class_name Qr
## Code QR version 3, correction L : de quoi ecrire une adresse du reseau local (53 caracteres au plus).
const N := 29
static func faire(t: String) -> Image:
	var d := t.to_utf8_buffer(); if d.size() > 53: return null
	var bits := PackedByteArray(); var mettre := func(v: int, n: int) -> void:
		for i in n: bits.append(v >> (n - 1 - i) & 1)
	mettre.call(4, 4); mettre.call(d.size(), 8); for b in d: mettre.call(b, 8)
	mettre.call(0, mini(4, 440 - bits.size())); while bits.size() % 8 != 0: bits.append(0)
	var o := PackedByteArray(); for i in bits.size() / 8: var v := 0; for k in 8: v = v << 1 | bits[i * 8 + k]; if k == 7: o.append(v)
	var bourre := 0xEC; while o.size() < 55: o.append(bourre); bourre ^= 0xEC ^ 0x11
	o.append_array(_ecc(o, 15)); var m := PackedInt32Array(); m.resize(N * N); m.fill(-1); var mets := func(x: int, y: int, v: int) -> void: if x >= 0 and y >= 0 and x < N and y < N: m[y * N + x] = v
	for c: Vector2i in [Vector2i(3, 3), Vector2i(N - 4, 3), Vector2i(3, N - 4)]:
		for y in range(-4, 5): for x in range(-4, 5): var r := maxi(absi(x), absi(y)); mets.call(c.x + x, c.y + y, int(r != 2 and r != 4))
	for y in range(-2, 3): for x in range(-2, 3): mets.call(22 + x, 22 + y, int(maxi(absi(x), absi(y)) != 1))
	for i in range(8, N - 8): m[6 * N + i] = int(i % 2 == 0); m[i * N + 6] = int(i % 2 == 0)
	m[(N - 8) * N + 8] = 1; var f := 1 << 3   # correction L, masque 0
	var r := f; for i in 10: r = r << 1 ^ (0x537 if r >> 9 & 1 else 0)
	f = (f << 10 | r) ^ 0x5412
	for i in 15:
		var b := f >> i & 1; var a: Array = [[8, i], [8, i], [8, i], [8, i], [8, i], [8, i], [8, 7], [8, 8], [7, 8]][i] if i < 9 else [14 - i, 8]; m[a[1] * N + a[0]] = b
		if i < 8: m[8 * N + N - 1 - i] = b
		else: m[(N - 15 + i) * N + 8] = b
	var k := 0; var haut := true; var x := N - 1
	while x > 0:
		if x == 6: x -= 1
		for j in N:
			var y := N - 1 - j if haut else j
			for q in 2:
				var c := x - q; if m[y * N + c] != -1: continue
				var v := o[k / 8] >> (7 - k % 8) & 1 if k < o.size() * 8 else 0; k += 1; m[y * N + c] = v ^ int((y + c) % 2 == 0)
		haut = not haut; x -= 2
	var im := Image.create(N + 8, N + 8, false, Image.FORMAT_RGB8); im.fill(Color(.97, .94, .87))
	for y in N: for z in N: if m[y * N + z] == 1: im.set_pixel(z + 4, y + 4, Color(.07, .05, .06))
	return im
static func _mul(a: int, b: int) -> int:
	var r := 0
	for i in 8: if b >> i & 1: r ^= a << i
	for i in range(14, 7, -1): if r >> i & 1: r ^= 0x11D << (i - 8)
	return r
static func _ecc(d: PackedByteArray, n: int) -> PackedByteArray:
	var g := PackedByteArray([1]); var a := 1
	for i in n:
		var h := PackedByteArray(); h.resize(g.size() + 1)
		for j in g.size(): h[j] ^= g[j]; h[j + 1] ^= _mul(g[j], a)
		g = h; a = _mul(a, 2)
	var r := PackedByteArray(); r.resize(n)
	for b in d:
		var t := b ^ r[0]; r.remove_at(0); r.append(0)
		for i in n: r[i] ^= _mul(g[i + 1], t)
	return r
