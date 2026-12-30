class_name Boisson
## Une boisson : ce qu'on a verse, de quoi elle a l'air, et ce qu'elle fait a celui qui la boit.
const INGR := [["Rhum", Color("c98a3c"), .4, 0, "carre", "7a2a1c"], ["Gin", Color("d6e8e2"), .4, 0, "trapu", "1d4a6a"], ["Vodka", Color("e4ecee"), .4, 0, "longue", "30343c"], ["Tequila", Color("e2c477"), .4, 0, "carre", "2c6a4a"], ["Jus d'orange", Color("f0921c"), 0., 0, "carafe", "d2691a"], ["Citron vert", Color("cbd977"), 0., 0, "carafe", "4d7a22"], ["Cranberry", Color("b3142c"), 0., 0, "carafe", "7a1024"], ["Grenadine", Color("c00f28"), 0., 1, "longue", "9a1430"], ["Menthe", Color("1c9c56"), 0., 1, "longue", "14663a"], ["Limonade", Color("e6f0e4"), 0., 0, "vin", "c79a24"], ["Cola", Color("34130a"), 0., 0, "vin", "8a1a16"], ["Piquant", Color("d62a12"), 0., 0, "fiole", "20100c"]]
const VERRES := [40., 18., 14., 12.]   # pinte, verre haut, verre bas, coupe : ce qu'ils contiennent, en cl
const DECOS := ["rien", "menthe", "rondelle", "ombrelle"]; const PIQUANT := 11; const BIERE := 255
const RECETTES := [["Mojito", 1, {0: 4, 5: 3, 9: 9}, 3, 1, true], ["Gin fizz", 1, {1: 4, 5: 3, 9: 9}, 2, 2, true], ["Cuba libre", 1, {0: 4, 10: 11, 5: 1}, 3, 2, false], ["Tequila sunrise", 1, {3: 4, 4: 10, 7: 2}, 2, 3, false], ["Cosmopolitan", 3, {2: 4, 6: 4, 5: 2}, 0, 2, true], ["Mojito sans alcool", 1, {5: 3, 8: 1, 9: 12}, 3, 1, true], ["Shirley Temple", 1, {9: 13, 7: 2}, 2, 3, false], ["Coucher de soleil", 2, {4: 8, 6: 3, 7: 1}, 2, 2, false], ["Diabolo menthe", 1, {9: 13, 8: 3}, 0, 0, true], ["Cola citron", 2, {10: 10, 5: 1}, 3, 2, false]]
static func alcoolisee(r: int) -> bool: return RECETTES[r][2].keys().any(func(i: int) -> bool: return INGR[i][2] > 0.)
static func nom(d: Dictionary) -> String: return "Un cornet de frites" if d.r == Friterie.FRITES else "Une bière" if d.r == BIERE else RECETTES[d.r][0] if d.r < RECETTES.size() else "Un mélange maison"
static func _moyenne(q: Array, lourd: float) -> Color:   # les couleurs s'absorbent l'une l'autre, comme de vrais liquides
	var s := Vector3.ZERO; var t := 0.
	for i in q.size():
		var w: float = q[i] * (lourd if INGR[i][3] == 1 else 1.); if w <= 0.: continue
		var c: Color = INGR[i][1]; s += Vector3(log(maxf(c.r, .02)), log(maxf(c.g, .02)), log(maxf(c.b, .02))) * w; t += w
	return Color.WHITE if t <= 0. else Color(exp(s.x / t), exp(s.y / t), exp(s.z / t))
static func faire(q: Array, v: int, glace: int, deco: int, melange: float, r: int) -> Dictionary:
	var t: float = q.reduce(func(a: float, b: float) -> float: return a + b, 0.); var m := _moyenne(q, 1.); var a := 0.; for i in q.size(): a += q[i] * INGR[i][2]
	var haut := _moyenne(q, .04).lerp(m, melange); var bas := _moyenne(q, 9.).lerp(m, melange); return {"v": v, "g": glace, "d": deco, "p": q[PIQUANT] > .5, "b": bas, "h": haut, "a": clampf(a / maxf(t, 1.) * 10., 0., 1.), "r": r}
static func biere() -> Dictionary: return {"v": 0, "g": 0, "d": 0, "p": false, "b": Color("e39a1c"), "h": Color("e39a1c"), "a": .55, "r": BIERE}
static func recette(r: int) -> Dictionary:
	var x: Array = RECETTES[r]; var q := []; q.resize(INGR.size()); q.fill(0.); for i: int in x[2]: q[i] = float(x[2][i])
	return faire(q, x[1], x[3], x[4], 1. if x[5] else 0., r)
static func note(q: Array, glace: int, deco: int, melange: float, r: int) -> float:   # 0 imbuvable, 1 parfait
	if r < 0 or r >= RECETTES.size(): return .5
	var x: Array = RECETTES[r]; var ecart := 0.; var tot := 0.
	for i in q.size(): var v := float(x[2].get(i, 0)); tot += v; ecart += maxf(absf(q[i] - v) - .35, 0.) * (1. if v > 0. else 1.6)
	return clampf(1. - ecart / tot * 1.7 - .06 * absi(glace - int(x[3])) - (.14 if deco != x[4] else 0.) - .22 * absf((1. if x[5] else 0.) - melange), 0., 1.)
static func _565(c: Color) -> int: return roundi(clampf(c.r, 0., 1.) * 31.) << 11 | roundi(clampf(c.g, 0., 1.) * 63.) << 5 | roundi(clampf(c.b, 0., 1.) * 31.)
static func _coul(n: int) -> Color: return Color((n >> 11 & 31) / 31., (n >> 5 & 63) / 63., (n & 31) / 31.)
static func coder(d: Dictionary) -> PackedByteArray: var b := PackedByteArray(); b.resize(7); b[0] = d.v | d.g << 2 | d.d << 4 | int(d.p) << 6; b.encode_u16(1, _565(d.b)); b.encode_u16(3, _565(d.h)); b[5] = roundi(d.a * 255.); b[6] = d.r; return b
static func lire(b: PackedByteArray) -> Dictionary: return biere() if b.size() < 7 else {"v": b[0] & 3, "g": b[0] >> 2 & 3, "d": b[0] >> 4 & 3, "p": b[0] >> 6 & 1 == 1, "b": _coul(b.decode_u16(1)), "h": _coul(b.decode_u16(3)), "a": b[5] / 255., "r": b[6]}
