class_name Cartes
## Un jeu de 52 cartes : 0 a 12 pique, puis coeur, carreau, trefle ; dans chaque couleur As, 2 a 10, Valet, Dame, Roi.
const NOMS := ["As", "2", "3", "4", "5", "6", "7", "8", "9", "10", "Valet", "Dame", "Roi"]; const PLURIEL := {14: "as", 13: "rois", 12: "dames", 11: "valets", 10: "dix", 9: "neuf", 8: "huit", 7: "sept", 6: "six", 5: "cinq", 4: "quatre", 3: "trois", 2: "deux"}
static func paquet(g: RandomNumberGenerator, n := 1) -> Array:
	var l := []
	for k in 52 * n: l.append(k % 52)
	for i in range(l.size() - 1, 0, -1): var j := g.randi_range(0, i); var x: int = l[i]; l[i] = l[j]; l[j] = x
	return l
static func rang(c: int) -> int: return 14 if c % 13 == 0 else c % 13 + 1
static func force(l: Array) -> Array:   # meilleure main de cinq cartes parmi cinq a sept : [valeur comparable, nom]
	var n := {}; var coul := [[], [], [], []]; var r := []
	for c: int in l: var k := rang(c); n[k] = int(n.get(k, 0)) + 1; coul[c / 13].append(k); r.append(k)
	r.sort(); r.reverse(); var q := n.keys(); q.sort_custom(func(a: int, b: int) -> bool: return n[a] > n[b] or n[a] == n[b] and a > b); var note := func(cat: int, h: Array) -> int:
		var v := cat
		for i in 5: v = v << 4 | (int(h[i]) if i < h.size() else 0)
		return v
	var suite := func(x: Array) -> int:
		var s := x.duplicate(); if 14 in s: s.append(1)
		for h in range(14, 4, -1): if range(5).all(func(i: int) -> bool: return h - i in s): return h
		return 0
	for c: Array in coul:
		if c.size() >= 5: var h: int = suite.call(c); if h > 0: return [note.call(8, [h]), "Quinte flush royale" if h == 14 else "Quinte flush"]
	var a: int = q[0]; var b: int = q[1] if q.size() > 1 else 0; var sans := func(x: Array) -> Array: return r.filter(func(k: int) -> bool: return not k in x)
	if n[a] == 4: return [note.call(7, [a, sans.call([a])[0]]), "Carré de " + PLURIEL[a] if a != 14 else "Carré d'as"]
	if n[a] == 3 and b > 0 and n[b] >= 2: return [note.call(6, [a, b]), "Full aux %s par les %s" % [PLURIEL[a], PLURIEL[b]]]
	for c: Array in coul: if c.size() >= 5: c.sort(); c.reverse(); return [note.call(5, c.slice(0, 5)), "Couleur"]
	var h: int = suite.call(r); if h > 0: return [note.call(4, [h]), "Suite"]
	if n[a] == 3: var s: Array = sans.call([a]); return [note.call(3, [a] + s.slice(0, 2)), ("Brelan de " + PLURIEL[a]) if a != 14 else "Brelan d'as"]
	if n[a] == 2 and b > 0 and n[b] == 2: return [note.call(2, [a, b, sans.call([a, b])[0]]), "Deux paires, %s et %s" % [PLURIEL[a], PLURIEL[b]]]
	if n[a] == 2: return [note.call(1, [a] + (sans.call([a]) as Array).slice(0, 3)), ("Paire de " + PLURIEL[a]) if a != 14 else "Paire d'as"]
	return [note.call(0, r.slice(0, 5)), "Carte haute"]
static func vingtetun(l: Array) -> Array:   # [total, souple]
	var t := 0; var a := 0
	for c: int in l: var v := c % 13; t += 11 if v == 0 else mini(v + 1, 10); a += int(v == 0)
	while t > 21 and a > 0: t -= 10; a -= 1
	return [t, a > 0]
