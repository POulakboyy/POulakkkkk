class_name Perso extends Node3D
## Un personnage : tenue, matieres, et animation entierement calculee (pas d'images cles).
## Repere local : +z devant, +x a sa gauche ("G"). Les pieds sont fixes dans le monde pendant l'appui.
const COULEURS := {"peau": "d99a92", "truffe": "2a1c1a", "blanc": "f2efe8", "iris": "7a4a20", "pupille": "0a0a0a", "bouche": "5a1c1c", "langue": "c8646a", "dent": "f0e9da", "corne": "f09a2a", "haut": "2f5d8c", "haut2": "e9dfc8", "bord": "23344a", "bas": "2b3a58", "bas2": "6b7c98", "metal": "c9a24a", "chaus": "e9e4d8", "semelle": "f6f3ea", "lacet": "ffffff", "chap": "9c2f2a", "chap2": "f0e6d0", "monture": "1c1a1a", "verre": "1a2026", "or": "e0aa3a", "mousta": "2a1a12", "noir": "101010"}
const MATIERES := ["poil", "poil2", "poil3", "peau", "truffe", "blanc", "iris", "pupille", "bouche", "langue", "dent", "corne", "haut", "haut2", "bord", "bas", "bas2", "metal", "chaus", "semelle", "lacet", "chap", "chap2", "monture", "verre", "or", "mousta", "noir"]
const RUGOSITE := [.85, .85, .85, .55, .28, .1, .1, .1, .35, .3, .2, .35, .92, .92, .9, .88, .88, .3, .42, .6, .8, .85, .85, .3, .06, .22, .8, .5]
const PELAGES := {"ours": {"poil": "5f3e27", "poil2": "b98a5e", "poil3": "3a2618", "iris": "6a3c1a"}, "chat": {"poil": "c67a3a", "poil2": "efe2cf", "poil3": "7a3f1c", "truffe": "c9807a", "iris": "8fa83a"}, "lapin": {"poil": "a89a8c", "poil2": "f2ece2", "poil3": "6b5d52", "truffe": "c9807a", "iris": "5a3a22"}, "cochon": {"poil": "e3a296", "poil2": "c98a7c", "poil3": "cc9988", "truffe": "d98a80", "iris": "4a78a0"}, "canard": {"poil": "f3efe4", "poil2": "e8dcc0", "poil3": "cc99bb", "truffe": "f09a2a", "corne": "d9791a", "iris": "3b2a1c"}}
const TENUES := {"ours": [["h_hoodie", "b_jean", "chaussures", "c_casquette", "a_chaine"], {"haut": "56663a"}], "chat": [["h_veste", "b_jean", "chaussures", "l_rondes"], {"haut": "7a2330"}], "lapin": [["h_chemise", "avantbras", "b_short", "mollets", "chaussures", "m_guidon"], {"haut": "1f5f6b"}], "cochon": [["h_tshirt", "avantbras", "b_short", "mollets", "chaussures", "c_feutre", "l_soleil"], {"haut": "d9952f", "chap": "4a3526"}], "canard": [["h_chemise", "avantbras", "b_short", "mollets", "pieds", "c_bonnet"], {"haut": "b03a30", "bas": "c8b48c"}]}
const TAILLES := {"ours": 1.12, "chat": 1.12, "lapin": 1.12, "cochon": 1.10, "canard": 1.10}

var espece: String; var modele: ModelePerso; var sk := Skeleton3D.new(); var corps := MeshInstance3D.new(); var poils: Array[MeshInstance3D] = []
var mc := ShaderMaterial.new(); var mp := ShaderMaterial.new(); var couleurs := {}; var ech := 1.0
var N := {}; var R: Array[Vector3] = []; var pere: Array[int] = []; var Q: Array[Quaternion] = []; var P: Array[Vector3] = []   # noms, repos, parents, rotations et positions
var lc := 0.0; var lt := 0.0; var la := 0.0; var lb := 0.0; var ecart := .2; var haut_cheville := .08; var avant := Vector3.ZERO
# --- ce que le jeu demande
var vitesse := Vector3.ZERO; var au_sol := true; var accroupi := 0.0; var nage := 0.0; var regard: Variant = null; var parole := 0.0; var humeur := 0.0
var incline := 0.                   # buste penche en avant, pour atteindre un guidon
var ecarte := 0.                    # a califourchon : genoux ouverts
var assise: Variant = null          # Transform3D du siege (monde), ou null
var buts := {"G": null, "D": null}  # prise : {pos, doigts, pouce, w, serre} dans le monde
var pente := Callable()             # hauteur du sol sous un point du monde
# --- etat
var pieds := {"G": Pied.new(), "D": Pied.new()}; var phase := 0.0; var temps := 0.0; var marche := false; var course := 0.0; var pas := .5; var appui := .6
var grosse := 0.; var _tg := 1.; var penche := Ressort.new(70, 13); var roule := Ressort.new(70, 12); var tasse := Ressort.new(190, 15); var bassin := Ressort.new(480, 38); var tete_y := Ressort.new(90, 16); var tete_x := Ressort.new(90, 16); var buste_y := Ressort.new(60, 14)
var _vp := Vector3.ZERO; var _acc := Vector3.ZERO; var _cap_p := 0.0; var _rot := 0.0; var _pw := {"G": 0.0, "D": 0.0}; var _mou := {}; var _clin := 2.0; var _sac := Vector2.ZERO; var _sac_t := 0.0; var _air := 0.0; var _ass := 0.0; var _oeil := Vector2.ZERO; var couche_vue := 0; var gene := Vector3.ZERO   # gene : vers ou s'ecarter quand quelqu'un est tout pres

func _init(e := "ours", tenue: Variant = null, teintes := {}) -> void:
	espece = e; modele = ModelePerso.lire(e); ech = TAILLES[e]; name = e; sk.scale = Vector3.ONE * ech; add_child(sk)
	for o: Array in modele.infos.os:
		var i := sk.add_bone(o[0]); N[o[0]] = i; pere.append(int(o[1])); R.append(Vector3(o[2][0], o[2][1], o[2][2])); Q.append(Quaternion.IDENTITY); P.append(R[i])
	for i in R.size(): sk.set_bone_parent(i, pere[i]); sk.set_bone_rest(i, Transform3D(Basis(), R[i] - (R[pere[i]] if pere[i] >= 0 else Vector3.ZERO))); sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin)
	lc = R[N.cuisseG].distance_to(R[N.tibiaG]); lt = R[N.tibiaG].distance_to(R[N.piedG]); la = R[N.brasG].distance_to(R[N.avantG]); lb = R[N.avantG].distance_to(R[N.mainG]); haut_cheville = R[N.piedG].y; avant = R[N.orteilG] - R[N.piedG]; avant.x = 0; ecart = R[N.piedG].x
	mc.shader = load("res://perso/corps.gdshader"); mp.shader = load("res://perso/poils.gdshader"); Decor.reflets(mc)
	for m: ShaderMaterial in [mc, mp]:
		m.set_shader_parameter("lut", Textures.lire("lut")); m.set_shader_parameter("fil", Textures.lire("fil"))
		for i in 3: m.set_shader_parameter("so%d" % i, Textures.lire("sonde%d" % i))
	mc.set_shader_parameter("motif", Textures.lire("motif")); mc.set_shader_parameter("pelage", .45 if e == "cochon" else 1.0); mc.set_shader_parameter("fente", 1.0 if e == "chat" else 0.0); mp.set_shader_parameter("finesse", {"ours": 19., "canard": 30., "cochon": 34.}.get(e, 25.)); mc.set_shader_parameter("grain", {"ours": 19., "canard": 30., "cochon": 34.}.get(e, 25.)); mp.set_shader_parameter("couche", .5 if e == "cochon" else 1.15)
	corps.material_override = mc; sk.add_child(corps)
	for i in 2: var mi := MeshInstance3D.new(); mi.material_override = mp; sk.add_child(mi); poils.append(mi)
	poils[0].visibility_range_end = 4.2; poils[1].visibility_range_begin = 4.2; poils[1].visibility_range_end = 11.0
	var t: Array = TENUES[e] if tenue == null else [tenue, teintes]; habiller(t[0], t[1])
	for c: String in ["oreilbG", "oreilbD", "queue0", "queue1", "queue2", "queue3"]:
		if N.has(c): _mou[c] = {"p": Vector3.INF, "v": Vector3.ZERO}

func habiller(pieces: Array, teintes := {}) -> void:
	var l: Array = ["tete", "yeux", "paupieres", "mains", "leves", "queue"] + pieces; var peau := Skin.new()
	for i in R.size(): peau.add_named_bind(sk.get_bone_name(i), Transform3D(Basis(), -R[i]))
	set_meta("pieces", l); corps.mesh = modele.corps(l); corps.skin = peau; mc.set_shader_parameter("imprime", 1 if "h_chemise" in pieces else 0)
	for i in 2: poils[i].mesh = modele.poils(l, [14, 7][i]); poils[i].skin = peau
	for mi: MeshInstance3D in [corps] + poils: mi.custom_aabb = AABB(Vector3(-1.2, -.6, -1.2), Vector3(2.4, 3.2, 2.4)); mi.skeleton = NodePath("..")
	couleurs = COULEURS.duplicate(); couleurs.merge(PELAGES[espece], true); couleurs.merge(teintes, true); var pal := PackedVector4Array()
	for i in MATIERES.size(): var c := Color(couleurs[MATIERES[i]]).srgb_to_linear(); pal.append(Vector4(c.r, c.g, c.b, RUGOSITE[i]))
	_pal = pal; mc.set_shader_parameter("pal", pal); mp.set_shader_parameter("pal", pal); _hv = -1.; Coffre.coiffer(self, pieces)

func qualite(q: int) -> void:   # portee de la vraie fourrure selon la machine
	poils[0].visibility_range_end = [2.0, 3.0, 4.2, 6.5][q]; poils[1].visibility_range_begin = poils[0].visibility_range_end; poils[1].visibility_range_end = [6., 8., 11., 16.][q]

# ------------------------------------------------------------------ outils
func _arc(a: Vector3, b: Vector3) -> Quaternion: return Quaternion(a, b) if a.dot(b) > -.9999 else Quaternion(Vector3.UP, PI)
func _repere(d: Vector3, p: Vector3) -> Basis: var x := d.cross(p).normalized(); return Basis(x, d, x.cross(d))   # d : axe de l'os, p : cote du pli
func _os(nom: String, q: Quaternion) -> void: var i: int = N[nom]; var j := pere[i]; Q[i] = q; P[i] = P[j] + Q[j] * (R[i] - R[j])
func _local(nom: String, q: Quaternion) -> void: _os(nom, Q[pere[N[nom]]] * q)
func monde(p: Vector3) -> Vector3: return global_transform * (p * ech)
func vers_local(p: Vector3) -> Vector3: return (global_transform.affine_inverse() * p) / ech
func os_monde(nom: String) -> Transform3D: return global_transform * Transform3D(Basis(Q[N[nom]]).scaled(Vector3.ONE * ech), P[N[nom]] * ech)
func _pli(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:   # place le genou ou le coude
	var d := b - a; var l := clampf(d.length(), absf(l1 - l2) + .01, (l1 + l2) * .9995); var u := d.normalized(); var x := (l1 * l1 - l2 * l2 + l * l) / (2 * l); var h := sqrt(maxf(l1 * l1 - x * x, 0)); return a + u * x + (pole - u * pole.dot(u)).normalized() * h

func placer(t: Transform3D) -> void:   # apparition : pieds poses sous le corps
	global_transform = t; _cap_p = rotation.y; _vp = Vector3.ZERO; vitesse = Vector3.ZERO
	for c: String in pieds: var f: Pied = pieds[c]; f.pose = true; f.p = _ideal(c); f.pt = f.p; f.cap = global_rotation.y
	for k in _mou: _mou[k].p = Vector3.INF

func decaler(s: Vector3) -> void:   # la carte a glisse sous nos pieds : on garde la pose
	global_position += s; for c: String in pieds: var f: Pied = pieds[c]; f.p += s; f.pt += s; f.de += s
	for k in _mou: if (_mou[k].p as Vector3) != Vector3.INF: _mou[k].p += s
	if regard is Vector3: regard += s
	if chute != null: for n: String in chute.corps: (chute.corps[n] as RigidBody3D).global_position += s
	buts = {"G": null, "D": null}; reset_physics_interpolation()
func _ideal(c: String, serre := 1.08) -> Vector3: var s := 1.0 if c == "G" else -1.0; var p := monde(Vector3(s * ecart * serre, 0, avant.z + R[N.piedG].z + (.02 if s > 0 else -.03) * (1. if serre > 1. else 0.))); p.y = _sol(p); return p
func _sol(p: Vector3) -> float: return pente.call(p) if pente.is_valid() else global_position.y

# ------------------------------------------------------------------ gestes
# 1 salut, 2 applaudir, 3 danser (la derniere danse), 4 crier, 5 montrer, 6 jeter, 7 trinquer, 8 doigt, 9 deux doigts, 10 pouce leve, 11 pouce baisse, 12 consterne, 13 mort de rire, 14 je sais pas, 15 je t'ai a l'oeil, 16 cornes, 17 pleurer, 18 bras d'honneur, 19 gifle, 20 batte, 21 tir, 22 aie, 24 a 31 les danses
const DUREES := [0., 2.0, 2.4, 0., 1.3, 1.6, .62, 1.5, 2.2, 2.6, 1.7, 1.7, 2.3, 2.8, 1.9, 2.8, 2.8, 3.0, 1.8, .66, .72, .45, 1.1, 2.4, 1e9, 1e9, 1e9, 1e9, 1e9, 1e9, 1e9, 1e9]
const DANSES := ["le pas de côté", "le disco", "les bras en l'air", "le robot", "le twist", "le charleston", "la toupie", "la poule"]
enum {BX, BY, BZ, HL, HR, BP, BL, BR, TP, TL, TR, OEIL, BOU}   # bassin, hanches (lacet, roulis), buste (tangage, lacet, roulis), tete, paupieres, bouche
var geste := 0; var _serie := 0; var _g := 0.0; var _danse := 0.0; var _humide := 0.0; var _hv := -1.0; var _pal := PackedVector4Array(); var danse := 0; var tenu := {"G": false, "D": false}; var leve_tenu := {"G": Vector3.ZERO, "D": Vector3.ZERO}; var leve := {"G": Vector3.ZERO, "D": Vector3.ZERO}; var _lv := {"G": Vector3.ZERO, "D": Vector3.ZERO}
var _ex := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0.]); var _vx := _ex.duplicate(); var _tour := 0.0; var _pd := {"G": [0., 0., 0., 0., 0.], "D": [0., 0., 0., 0., 0.]}
static var cadence := 1.95; static var mesure := 0.0; static var battu := -9   # temps de musique par seconde, et temps ecoules : tout le monde danse sur la meme mesure
func gesticuler(n: int) -> void:
	if n == 3: n = 0 if geste >= 24 else 24 + danse
	elif n >= 24 and geste == n: n = 0
	if n >= 24: danse = n - 24
	if n == 18 and (tenu.G or tenu.D): n = 8
	_rendre(); geste = n; _g = 0.; _serie = (_serie + 1) & 7
	if n == 4: Son.bruit("voix_" + espece, monde(P[N.tete]), .9)
	elif n == 2: Son.bruit("bravo", monde(P[N.poitrine]), .35)
	elif n == 7: Son.bruit("trinque", monde(P[N.poitrine]), .6)
	elif n == 13: Son.bruit("rire", monde(P[N.tete]), .8)
	elif n in [19, 20]: Son.bruit("lance", monde(P[N.poitrine]), .7)
func code_geste() -> int: return _serie << 5 | geste
func _rendre() -> void:   # les mains libres reviennent au corps ; ce qu'on tient reste tenu
	for c: String in buts: if not tenu[c]: buts[c] = null
	leve = {"G": Vector3.ZERO, "D": Vector3.ZERO}
var _lp := {"G": 1., "D": 1.}
func leve_pouce(c: String) -> bool: return buts[c] != null and float(buts[c].get("pl", 0.)) < -.5
func main_libre() -> String: return "D" if not tenu.D else "G"
func _main(c: String, pos: Vector3, doigts: Vector3, paume: Vector3, serre := .1, plus := {}) -> void:   # place une main en disant ou regarde la paume
	var d := doigts.normalized(); var b := {"pos": pos, "doigts": d, "pouce": pouce_pour(c, d, paume), "w": 1., "serre": serre, "src": 1 + _serie, "vite": 6.}; b.merge(plus, true); buts[c] = b
static func _alt(b: float, v := .55) -> float: var i := floorf(b); var a := 1. if posmod(int(i), 2) == 0 else -1.; return lerpf(-a, a, smoothstep(0., v, b - i))   # change de cote a chaque temps
static func _arche(q: float, t: float, d := .55) -> float: return sin(PI * clampf((q - t) / d, 0., 1.))
func _gestes(dt: float) -> void:
	_vx.fill(0.); _danse = move_toward(_danse, 1. if geste >= 24 else 0., dt * 3.)
	if geste < 24: _tour = move_toward(wrapf(_tour, -PI, PI), 0., dt * 6.)
	if geste != 0:
		_g += dt
		if _g > DUREES[geste] or geste >= 24 and vitesse.length() > .9: geste = 0; _rendre()
		elif geste >= 24: _danser(geste - 24, mesure)
		else: _geste()
	if assise != null: _vx[TP] += incline * .5; _vx[BP] += incline
	var k := 1. - exp(-dt * (26. if geste >= 24 or geste in [19, 20, 21] else 12.))
	for i in _ex.size(): _ex[i] = lerpf(_ex[i], _vx[i], k)
	for c: String in _lv: if tenu[c] and leve_tenu[c] != Vector3.ZERO: leve[c] = leve_tenu[c]
	for c: String in _lv: _lv[c] = (_lv[c] as Vector3).move_toward(leve[c], dt * 9.)

func _geste() -> void:
	var b := global_basis.orthonormalized(); var po := monde(P[N.poitrine]); var L := (la + lb) * ech; var la_: float = float(modele.infos.mesures.p[0]) * ech; var ep: float = float(modele.infos.mesures.p[1]) * ech; var u := _g / float(DUREES[geste]); var H := Vector3.UP
	var c := main_libre(); var s := 1. if c == "G" else -1.; var ext := b.x * s; var vers: Vector3 = ((regard as Vector3) - po).normalized() if regard != null and ((regard as Vector3) - po).dot(b.z) > .15 else b.z; var saut := 1. + exp(-_g * 7.) * -cos(_g * 17.)   # arrive, depasse un peu, se pose
	match geste:
		1: var o := sin(_g * 12.) * .09; _main(c, po + ext * (la_ + L * .34 + o) + H * L * .74 + b.z * L * .25, H + ext * (o * 3.), b.z, 0.); _vx[TR] = -s * .10; _vx[BR] = -s * .05
		2:
			for m: String in ["G", "D"]:
				var t := 1. if m == "G" else -1.; var e := .015 + .11 * absf(sin(_g * 10.))
				if not tenu[m]: _main(m, po + b.z * (ep + L * .42) + b.x * t * e + H * .05, b.z * .55 + H * .75, b.x * -t, .05)
			_vx[BY] = -.012 * absf(sin(_g * 10.)); _vx[TP] = .06 * sin(_g * 10.)
		4: parole = maxf(parole, absf(sin(_g * 15.)) * smoothstep(1.3, .9, _g)); tasse.v += sin(_g * 30.) * get_process_delta_time() * 9.; _vx[TP] = -.22; _vx[BP] = -.10; _vx[BOU] = 1.1; _vx[OEIL] = .5
		5: leve[c] = Vector3(1, 0, 0); _main(c, po + ext * la_ * .6 + vers * L * .90 + H * .06, vers, ext * -.4 - H, 1.3); _vx[BL] = s * -.25; _vx[BP] = .06
		6: var k := smoothstep(.1, .75, u); _main(c, po + ext * la_ * 1.1 + H * L * lerpf(.55, .30, k) + b.z * L * lerpf(-.05, .85, k), H * (1. - k) + b.z * (.2 + k), b.z * (1. - k) - H * k, .8 * (1. - k), {"vite": 9.}); _vx[BL] = s * lerpf(.35, -.35, k); _vx[BP] = .16 * k
		7: if buts.D != null: var k := sin(PI * minf(u * 1.3, 1.)); buts.D.pos += (b.z * .24 + H * .22) * k * ech; _vx[TP] = -.10 * k
		8:   # il monte d'un coup, puis insiste
			leve[c] = Vector3(0, 1, 0); var coup := maxf(sin((_g - .55) * 11.), 0.) * .05 if _g > .55 else 0.; _main(c, po + ext * (la_ * .80 + L * .34) + vers * (L * .56 + coup) + H * L * (.04 + .30 * saut + coup), H - vers * .10, -vers, 1.5); _vx[TR] = s * .10; _vx[BP] = -.05; _vx[TP] = -.06; _vx[OEIL] = .28
		9:
			for m: String in ["G", "D"]:
				var t := 1. if m == "G" else -1.
				if tenu[m] and m != c: continue
				leve[m] = Vector3(0, 1, 0); var ph := .5 + .5 * sin(_g * 9. + (0. if t > 0. else PI)); _main(m, po + b.x * t * (la_ * .7 + L * .30) + vers * L * (.62 + .10 * ph) + H * L * (.18 + .24 * ph), H + b.x * t * .16, -vers, 1.5)
			_vx[BX] = sin(_g * 9.) * .03; _vx[BR] = sin(_g * 9.) * .07; _vx[TP] = -.12; _vx[BOU] = .5
		10: _main(c, po + ext * (la_ * .8 + L * .22) + vers * L * .72 + H * L * .16 * saut, vers * .75 - ext * .65, -ext * .75 - vers * .65, 1.4, {"pouce": H, "pl": -1.1}); _vx[TP] = .12 * maxf(sin(_g * 7.), 0.); _vx[BOU] = .35
		11: _main(c, po + ext * (la_ * .8 + L * .24) + vers * L * .70 + H * L * (.26 - .16 * saut), vers * .75 - ext * .65, ext * .75 + vers * .65, 1.4, {"pouce": -H, "pl": -1.1}); _vx[TL] = sin(_g * 7.) * .16; _vx[TP] = .10; _vx[OEIL] = .35
		12: var d := devant(); var e := smoothstep(.1, .45, _g); _main(c, levres() + H * .055 * ech + d * lerpf(.16, .035, e) - ext * .01, H - ext * .30, -d, .12); _vx[TP] = .34 * e; _vx[TL] = sin(_g * 4.5) * .13 * e; _vx[OEIL] = 1. * e; _vx[BP] = .12 * e; _vx[BY] = -.03 * e
		13:
			for m: String in ["G", "D"]: if not tenu[m]: var t := 1. if m == "G" else -1.; _main(m, po + b.x * t * L * .13 + b.z * (float(modele.infos.mesures.v[0]) * ech + .03) - H * L * (.42 - .02 * t), b.x * -t - H * .15, -b.z, .12)
			var h := absf(sin(_g * 13.)); _vx[TP] = lerpf(-.38, .30, smoothstep(-.3, .3, sin(_g * 2.6))) + .05 * h; _vx[BP] = lerpf(-.14, .36, smoothstep(-.3, .3, sin(_g * 2.6))); _vx[BY] = -.035 * h - .03; _vx[OEIL] = 1.; _vx[BOU] = .7 + .6 * h
		14:
			var e := smoothstep(0., .22, _g) * (1. - smoothstep(1.35, 1.8, _g)); for m: String in ["G", "D"]: if not tenu[m]: var t := 1. if m == "G" else -1.; _main(m, po + b.x * t * (la_ + L * .34) + b.z * L * .44 + H * L * lerpf(-.35, .02, e), b.x * t + b.z * .45 + H * .15, H, .08)
			_vx[TR] = .22 * e; _vx[BY] = .012 * e; _vx[TP] = -.05 * e; _vx[BOU] = -.15
		15:   # deux doigts vers ses yeux, puis vers l'autre, deux fois
			leve[c] = Vector3(1, 1, 0); var q := fposmod(_g, 1.4); var k := smoothstep(.55, .78, q) * (1. - smoothstep(1.2, 1.4, q)); var d := devant(); var oe := levres() + H * .085 * ech + d * .10; _main(c, oe.lerp(po + ext * la_ * .35 + vers * L * .92 + H * L * .22, k), (-d + H * .25).lerp(vers, k), (-H).lerp(-H, k), 1.5); _vx[TP] = .08; _vx[BP] = .05 + .10 * k; _vx[OEIL] = .42; _vx[BL] = -s * .15 * k
		16:
			for m: String in ["G", "D"]:
				if tenu[m] and m != c: continue
				var t := 1. if m == "G" else -1.; leve[m] = Vector3(1, 0, 1); _main(m, po + b.x * t * (la_ + L * .20) + b.z * L * .30 + H * L * (.78 + .05 * sin(_g * 12.)), H + b.x * t * .2, b.z, 1.5)
			var h := .5 + .5 * sin(_g * 12.); _vx[TP] = lerpf(-.20, .42, h); _vx[BP] = .16 * h; _vx[BY] = -.05 * h; _vx[BOU] = .9
		17:
			var d := devant(); for m: String in ["G", "D"]: if not tenu[m]: var t := 1. if m == "G" else -1.; var r := _g * 9. + t; _main(m, levres() + H * (.085 + .012 * sin(r)) * ech + b.x * t * (.062 + .010 * cos(r)) * ech + d * .055, H * .6 - b.x * t * .5 + d * .3, -d, 1.15)
			_vx[TP] = .22; _vx[BP] = .18 + .03 * sin(_g * 14.); _vx[BY] = -.05 - .012 * absf(sin(_g * 7.)); _vx[OEIL] = 1.; _vx[BOU] = .6
		18:   # la main gauche claque dans le pli du bras droit, le poing monte
			var e := smoothstep(.16, .30, _g); var poing := po - b.x * la_ * .55 + b.z * L * .56; _main("D", poing + H * L * lerpf(-.10, .52, e) + b.z * L * .04 * sin(_g * 9.), H + b.z * .15, b.x * .4 - b.z, 1.4, {"vite": 9.}); _main("G", poing + H * L * lerpf(.22, .02, e) + b.z * .02 + b.x * L * lerpf(.35, .02, e), -b.x + b.z * .4, -H * .6 - b.z * .5, .5, {"vite": 9.}); _vx[BP] = .10 * e; _vx[TP] = -.08; _vx[BL] = -.18 * e; _vx[BOU] = .5
		19:   # l'elan, puis la main traverse
			var k := smoothstep(.17, .31, _g); var a := lerpf(1.45 * smoothstep(0., .15, _g), -1.0, k); var dir := (vers * cos(a) + ext * sin(a)).normalized(); var haut: float = clampf(((regard as Vector3).y - po.y) if regard != null else .2, -.1, L * .75); _main(c, po + dir * L * .97 + H * (haut + .05), dir + H * .12, vers * sin(a) - ext * cos(a), .0, {"vite": 14.}); _vx[BL] = s * lerpf(.55 * smoothstep(0., .15, _g), -.65, k); _vx[HL] = s * lerpf(.2, -.25, k); _vx[BP] = .10 * k
		20: var k := smoothstep(.20, .34, _g); _vx[BL] = lerpf(-.75 * smoothstep(0., .2, _g), .85, k); _vx[HL] = lerpf(-.25, .35, k); _vx[BP] = .14 * k; _vx[BX] = lerpf(-.05, .06, k); _vx[TP] = -.05; _vx[OEIL] = .3
		21: _vx[BP] = -.10 * exp(-_g * 7.); _vx[BL] = .20; _vx[OEIL] = .35
		22: _main(c, levres() + H * .035 * ech + ext * .085 * ech + devant() * .01, H + b.z * .2, -ext, .1, {"vite": 7.}); _vx[TR] = s * .20; _vx[OEIL] = .8 * (1. - smoothstep(.6, 1.1, _g)); _vx[BOU] = .5; _vx[BP] = .10
		23:   # la main fouille sous la table ou dans la manche pendant que la tete fait le guet
			var e := smoothstep(0., .25, _g) * (1. - smoothstep(2.0, 2.35, _g)); var gu := sin(_g * 5.2); _main("D" if not tenu.D else c, po + b.z * L * .36 - H * L * (.40 - .05 * sin(_g * 13.)) + b.x * L * .14 * sin(_g * 9.), b.x * .8 + b.z * .3, -H, .3); _vx[TL] = clampf(gu * 1.8, -1., 1.) * .62 * e; _vx[TP] = -.02 * e; _vx[BP] = .20 * e; _vx[BY] = -.03 * e; _vx[TR] = .05 * gu * e; _vx[OEIL] = -.15; _vx[BOU] = -.2

# ------------------------------------------------------------------ danses : n la danse, b le temps ; les pieds, les hanches, le buste, la tete et les bras ont chacun leur partition
func _pied(c: String, x: float, z := 0., h := 0., cap := 0., tan_ := 0.) -> void: _pd[c] = [x, z, h, cap, tan_]
func _danser(n: int, b: float) -> void:
	var t := 0.; var q := fposmod(b, 4.); var bond := .5 + .5 * cos(TAU * b); var al := _alt(b); var L := (la + lb) * ech; var la_: float = float(modele.infos.mesures.p[0]) * ech; var ve: float = float(modele.infos.mesures.v[0]) * ech; var H := Vector3.UP; var gros := clampf(ecart / .11, .8, 1.5); _pied("G", 0.); _pied("D", 0.); leve = {"G": Vector3.ZERO, "D": Vector3.ZERO}
	if n == 6: var r := fposmod(b, 8.); t = TAU * smoothstep(5.8, 7.5, r)
	_tour = t; var B := global_basis.orthonormalized() * Basis(H, t); var po := monde(P[N.poitrine]); var bras := {}   # cote -> [dehors, haut, devant, doigts, paume, serre]
	match n:
		0:   # un pas dehors, on ramene, on tape dans les mains
			var d := smoothstep(0., .5, q) - smoothstep(3., 3.5, q); var g := smoothstep(1., 1.5, q) - smoothstep(2., 2.5, q); var w := .30; _pied("D", -w * d, .02 * d, .07 * (_arche(q, 0.) + _arche(q, 3.)), -.25 * d); _pied("G", -w * g, 0., .07 * (_arche(q, 1.) + _arche(q, 2.)), 0.); _vx[BX] = -w * (d + g) * .5; _vx[BY] = -.055 * bond - .01; _vx[HR] = (g - d) * .16; _vx[BR] = (d - g) * .12; _vx[BL] = (g + d - 1.) * .22; _vx[TR] = (d - g) * .14; _vx[TP] = .10 * bond
			var e := absf(cos(PI * b * .5)); for s: float in [1., -1.]: bras[s] = [.018 + L * .50 * e, L * (.12 + .16 * e), L * (.66 - .16 * e), Vector3(.25 * e, .8, .5), Vector3(-1, 0, 0), .06]
		1:   # le doigt au plafond, puis a la hanche opposee ; on change de bras toutes les huit mesures
			var m := -1. if fposmod(b, 16.) < 8. else 1.; var k := .5 + .5 * al; _vx[BX] = -al * m * -.075 * gros; _vx[BY] = -.045 - .03 * bond; _vx[HR] = al * m * .20; _vx[BR] = -al * m * .16; _vx[HL] = al * m * .16; _vx[BL] = -al * m * .30; _vx[TL] = al * m * .35; _vx[TP] = lerpf(.12, -.22, k)
			_pied("G" if m > 0. else "D", 0., .05 * k, .0, .25, 0.); _pied("D" if m > 0. else "G", .03 * m, .0, .0, -.2, -.45 * k); leve["G" if m > 0. else "D"] = Vector3(1, 0, 0)
			bras[m] = [lerpf(-la_ * .5, la_ + L * .42, k), L * lerpf(-.42, .84, k), L * lerpf(.44, .20, k), Vector3(lerpf(-.7, .55, k), lerpf(-.8, 1., k), .25), Vector3(-.3, -.2, 1.), 1.4]; bras[-m] = [ve + .055, -L * .52, .02, Vector3(-.5, -.5, .4), Vector3(-1, 0, 0), .7]
		2:   # on saute sur chaque temps
			var j := maxf(sin(PI * fposmod(b, 1.)), 0.); var saut := .13 * j; _pied("G", .03, 0., saut, .05, -.35 * j); _pied("D", -.03, 0., saut, -.05, -.35 * j); _vx[BY] = .02 * j - .11 * bond; _vx[BR] = _alt(b * .5, .8) * .10; _vx[TP] = .16 * bond - .16; _vx[TL] = _alt(b * .25, .5) * .3; _vx[BOU] = .7; var ba := sin(PI * b) * .16
			for s: float in [1., -1.]: bras[s] = [la_ * .95 + ba * s * L, L * (.90 - .10 * bond), L * .12, Vector3(ba * s * 3. + .1, 1., .1), Vector3(0, 0, 1), .05]
		3:   # des poses nettes, un arret a chaque temps
			var POSES := [[Vector3(.40, .10, .50), Vector3(.30, -.50, .45)], [Vector3(.34, .62, .30), Vector3(.42, .02, .52)], [Vector3(.62, .06, .10), Vector3(.62, .06, .10)], [Vector3(.10, .12, .62), Vector3(.36, .60, .28)], [Vector3(.30, -.50, .45), Vector3(.40, .10, .50)], [Vector3(.58, .02, .30), Vector3(.20, .30, .60)], [Vector3(.36, .64, .20), Vector3(.36, .64, .20)], [Vector3(.28, -.48, .40), Vector3(.28, -.48, .40)]]; var i := posmod(int(floorf(b)), 8); var f := fposmod(b, 1.); var k := smoothstep(0., .15, f) + sin(minf(f * 14., PI * 2.)) * .05 * (1. - minf(f * 2.2, 1.)); var A: Array = POSES[posmod(i - 1, 8)]; var Z: Array = POSES[i]
			for s: float in [1., -1.]: var v: Vector3 = (A[0 if s > 0. else 1] as Vector3).lerp(Z[0 if s > 0. else 1], k); bras[s] = [la_ * .45 + v.x * L, v.y * L, v.z * L, Vector3(v.x * .4, v.y * .9 + .2, v.z), Vector3(-1, -.2, 0), .0]
			var TT := [.0, .55, .0, -.55, .3, -.3, .0, .0]; _vx[TL] = lerpf(TT[posmod(i - 1, 8)], TT[i], k); _vx[BL] = lerpf(TT[posmod(i + 2, 8)], TT[posmod(i + 3, 8)], k) * .6; _vx[BY] = -.03 - .02 * (1. if i % 2 == 0 else 0.) * k; _vx[TR] = lerpf(TT[posmod(i + 1, 8)], TT[posmod(i + 2, 8)], k) * .3; var c := "G" if i % 2 == 0 else "D"; _pied(c, 0., 0., .09 * _arche(f, 0., .35)); _vx[BX] = (-.03 if i % 2 == 0 else .03) * k; _vx[OEIL] = .15
		4:   # les pieds pivotent, les epaules partent de l'autre cote, on descend et on remonte
			var w := sin(PI * b * 2. * .5); var bas := .5 - .5 * cos(TAU * b / 16.); for c: String in ["G", "D"]: _pied(c, w * .035, 0., 0., w * .75, -.30)
			_vx[HL] = w * .42; _vx[BL] = -w * .85; _vx[BX] = -w * .035; _vx[BY] = -.07 - .15 * bas; _vx[BP] = .10 + .22 * bas; _vx[TL] = w * .28; _vx[TP] = -.12 * bas; _vx[HR] = w * .06
			for s: float in [1., -1.]: bras[s] = [la_ * .75 - w * s * L * .26, -L * .08 + L * .07 * absf(w), L * (.52 + .16 * w * s), Vector3(-w * s * .5, .25, 1.), Vector3(-1, 0, 0), 1.1]
		5:   # un pas, un coup de pied
			var kd := _arche(q, .85, .95); var kg := _arche(q, 2.85, .95) + _arche(q + 4., 2.85 + 4. - .0, .95) * 0.; _pied("D", 0., .42 * kd - .10 * _arche(q, 1.9, .8), .30 * kd + .05 * _arche(q, 1.9, .4), -.1, .55 * kd); _pied("G", 0., .42 * kg - .10 * _arche(q, 3.9, .8), .30 * kg + .05 * _arche(q, 3.9, .4), .1, .55 * kg); _vx[BX] = (kd - kg) * .065 * gros; _vx[BP] = -.16 * (kd + kg) + .10 * bond; _vx[BY] = -.04 - .04 * bond; _vx[HL] = (kd - kg) * .25; _vx[BL] = (kg - kd) * .45; _vx[TP] = .10 * (kd + kg); _vx[BOU] = .4
			for s: float in [1., -1.]: var k := kd if s > 0. else kg; var a := kg if s > 0. else kd; bras[s] = [la_ + L * .16, L * (-.42 + .52 * k + .12 * a), L * (.10 + .60 * k - .45 * a), Vector3(.2, -.3 + k, .6 + k), Vector3(-1, 0, 0), .35]
		6:   # on roule les bras, puis le tour complet
			var r := fposmod(b, 8.); var v := smoothstep(5.4, 5.9, r) * (1. - smoothstep(7.4, 7.9, r)); _vx[BX] = al * .07 * gros * (1. - v); _vx[HR] = -al * .14 * (1. - v); _vx[BR] = al * .10 * (1. - v); _vx[BY] = -.05 * bond - .02 + .03 * v; _vx[BP] = .12 * (1. - v); _vx[TP] = .06; _vx[TR] = al * .10; var pi_ := _alt(b * 4., .9); _pied("G", -.03 * v, 0., maxf(pi_, 0.) * .06 * v, 0., -.35 * v if v > 0. else minf(al, 0.) * .4); _pied("D", .03 * v, 0., maxf(-pi_, 0.) * .06 * v, 0., -.35 * v if v > 0. else minf(-al, 0.) * .4)
			for s: float in [1., -1.]: var a := TAU * b + (0. if s > 0. else PI); bras[s] = [lerpf(.02, la_ + L * .48, v), lerpf(L * (.02 + .16 * sin(a)), L * .22, v), lerpf(L * (.56 + .16 * cos(a)), L * .16, v), Vector3(lerpf(-1., 1., v), .0, .2), Vector3(0, -1, 0).lerp(Vector3(0, -1, .2), v), lerpf(1.1, .0, v)]
		7:   # le bec, les ailes, le croupion, et on tape dans les mains
			var r := fposmod(b, 16.); var i := int(r / 4.); var f := absf(sin(PI * b * 2. * .5)); _vx[BY] = -.05 - .03 * bond
			match i:
				0: _vx[TP] = -.10 + .22 * bond; _vx[TL] = al * .18; for s: float in [1., -1.]: bras[s] = [la_ * .55, L * .22, L * .42, Vector3(-.2, .3, 1.), Vector3(-.4, -1, 0), lerpf(.1, .9, f)]
				1: _vx[BP] = .20; _vx[TP] = -.18; for s: float in [1., -1.]: bras[s] = [la_ * .86, L * .10, L * .12, Vector3(-.8, -.1, .5), Vector3(0, -1, -.2), .9, Vector3(1.3, lerpf(-.9, .95, f), -.25)]
				2: _vx[BP] = .42; _vx[BZ] = -.09; _vx[HL] = al * .45; _vx[HR] = al * .14; _vx[BL] = -al * .4; _vx[BY] = -.12 - .06 * absf(sin(PI * b * .25)); _vx[TP] = -.30; for s: float in [1., -1.]: bras[s] = [la_ * .80, -L * .02, L * .26, Vector3(-.6, -.2, .7), Vector3(0, -1, -.2), .9, Vector3(1.2, .1 + .3 * al * s, -.4)]
				3: _vx[BX] = al * .05; _vx[BR] = -al * .08; _vx[TP] = .1 * bond; for s: float in [1., -1.]: bras[s] = [.015 + L * .30 * f, L * .34, L * .52, Vector3(.1, 1., .4), Vector3(-1, 0, 0), .05]
	for s: float in bras:
		var c := "G" if s > 0. else "D"; var a: Array = bras[s]; var d: Vector3 = a[3]; var pa: Vector3 = a[4]
		if tenu[c]: leve[c] = Vector3.ZERO; continue
		_main(c, po + B * Vector3(s * float(a[0]), a[1], a[2]), B * Vector3(s * d.x, d.y, d.z), B * Vector3(s * pa.x, pa.y, pa.z), a[5], {"vite": 5., "src": 40 + n, "pole": Vector3(s * (a[6] as Vector3).x, (a[6] as Vector3).y, (a[6] as Vector3).z)} if a.size() > 6 else {"vite": 5., "src": 40 + n})
func _pieds_danse(dt: float) -> void:
	for c: String in pieds:
		var f: Pied = pieds[c]; var d: Array = _pd[c]; var i := _ideal(c); var o := (i - global_position) + global_basis.orthonormalized() * Vector3(d[0], 0, d[1]) * ech; o = o.rotated(Vector3.UP, _tour); var p := global_position + o; p.y = _sol(p) + float(d[2]) * ech; f.pose = true; f.pt = f.pt.lerp(p, 1. - exp(-dt * 26.)); f.p = f.pt; f.p.y = _sol(f.pt); f.cap = global_rotation.y + _tour + float(d[3]) + (.10 if c == "G" else -.10); f.tangage = lerpf(f.tangage, float(d[4]), 1. - exp(-dt * 26.))
func mouiller() -> void: _humide = 1.
func _secher(dt: float) -> void:   # poil et tissu mouilles : plus sombres, plus brillants, puis ca seche
	if _humide <= 0. and _hv <= 0.: return
	_humide = maxf(_humide - dt / 38., 0.)
	if absf(_humide - _hv) < .02 and _humide > 0.: return
	_hv = _humide; var l := PackedVector4Array(); var k := smoothstep(0., .5, _humide)
	for c in _pal: l.append(Vector4(c.x, c.y, c.z, c.w) * Vector4(1. - .42 * k, 1. - .42 * k, 1. - .38 * k, 1. - .55 * k))
	mc.set_shader_parameter("pal", l); mp.set_shader_parameter("pal", l)

func atterrir(choc: float) -> void: tasse.v -= clampf(choc, 0., 9.) * .42
func bousculer(v: Vector3) -> void: var l := global_basis.inverse() * v; penche.v += l.z * 1.1; roule.v -= l.x * 1.1

# ------------------------------------------------------------------ animation
func tomber(elan: Vector3, tour := Vector3.ZERO) -> void:
	if chute == null: chute = Chute.new(); add_child(chute); chute.lancer(self, elan, tour)

func relever() -> void:   # repart de la position du corps au sol et fond vers l'animation
	var mo := []
	for i in R.size(): mo.append([monde(P[i]), global_basis.orthonormalized().get_rotation_quaternion() * Q[i]])
	var c := chute.centre(); global_position = Vector3(c.x, _sol(c), c.z); rotation.y = chute.cap(); chute.queue_free(); chute = null; placer(global_transform); var gi := global_basis.orthonormalized().get_rotation_quaternion().inverse(); _fondu.clear(); accroupi = 1.3
	for i in R.size(): _fondu.append([vers_local(mo[i][0]), gi * (mo[i][1] as Quaternion)])
	_fond = 1.0

var chute: Chute = null; var _fondu := []; var _fond := 0.0

func animer(dt: float) -> void:
	if chute != null: chute.suivre(dt); _appliquer(); return
	temps += dt; var cap := global_rotation.y; var vh := Vector3(vitesse.x, 0, vitesse.z); var v := vh.length(); var L := (lc + lt) * ech
	_acc = _acc.lerp((vh - _vp) / maxf(dt, 1e-4), 1.0 - exp(-dt * 12)); _vp = vh; _rot = lerpf(_rot, wrapf(cap - _cap_p, -PI, PI) / maxf(dt, 1e-4), 1.0 - exp(-dt * 10)); _cap_p = cap
	_air = move_toward(_air, 0.0 if au_sol or assise != null else 1.0, dt * (9.0 if au_sol else 6.0)); _ass = move_toward(_ass, 1.0 if assise != null else 0.0, dt * 2.6)
	var fr := v * v / (9.8 * L); course = lerpf(course, smoothstep(.62, 1.7, fr), 1.0 - exp(-dt * 8)); pas = L * lerpf(1.20, 1.28, course) * pow(maxf(fr, .02), .26); appui = lerpf(.60, .37, course)
	if _ass < .5 and au_sol: _cycle(dt, vh, v)
	_gestes(dt); _secher(dt); _corps(dt, vh, v, L); _jambes(L); _bras(dt, v); _tete(dt); _souple(dt)
	if _fond > 0.:
		_fond = maxf(_fond - dt / .85, 0.); var w := smoothstep(0., 1., _fond); P[0] = P[0].lerp(_fondu[0][0], w)
		for i in R.size(): Q[i] = Q[i].slerp(_fondu[i][1], w); P[i] = P[pere[i]] + Q[pere[i]] * (R[i] - R[pere[i]]) if i > 0 else P[0]
	_appliquer()

func _cycle(dt: float, vh: Vector3, v: float) -> void:
	var dir := vh.normalized() if v > .05 else global_basis.z; var G: Pied = pieds.G; var D: Pied = pieds.D
	if v > .18 and not marche:   # premier pas : du pied le plus en retard
		marche = true; phase = appui if (G.p - D.p).dot(dir) <= 0 else fposmod(appui + .5, 1.0)
	elif v < .10 and marche: marche = false
	if marche:
		var T := 2.0 * pas / maxf(v, .3); phase = fposmod(phase + dt / T, 1.0)
		for c: String in pieds:
			var f: Pied = pieds[c]; var p := fposmod(phase + (0.0 if c == "G" else .5), 1.0)
			if p >= appui:
				if f.pose: f.lever()
				f.u = maxf(f.u, (p - appui) / (1.0 - appui)); var reste := (1.0 - p) * T
				var c2 := _ideal(c, lerpf(.92, .70, course)) + vh * reste + dir * appui * pas * 2. * lerpf(.35, .30, course); c2.y = _sol(c2); f.p = c2; f.cap = atan2(dir.x, dir.z) if dir.dot(global_basis.z) > -.2 else global_rotation.y
			elif not f.pose: f.pose = true; f.p = f.pt; f.p.y = _sol(f.p)
			_montrer(f, p / appui if f.pose else f.u)
	elif _danse > .02: _pieds_danse(dt)
	else:
		var ecarts := {}
		for c: String in pieds:
			var f: Pied = pieds[c]
			if not f.pose:
				f.u += dt / .26; f.p = _ideal(c); f.cap = global_rotation.y + (.16 if c == "G" else -.16)
				if f.u >= 1.0: f.pose = true; f.u = 1.0
			ecarts[c] = f.pt.distance_to(_ideal(c)) / ((lc + lt) * ech) + absf(wrapf(global_rotation.y - f.cap, -PI, PI)) * .45 if f.pose else 0.0
		if G.pose and D.pose and maxf(ecarts.G, ecarts.D) > .30: (G if ecarts.G > ecarts.D else D).lever()
		for c: String in pieds: _montrer(pieds[c], .4 if pieds[c].pose else pieds[c].u)

func _montrer(f: Pied, u: float) -> void:   # u : avancement de l'appui ou du vol
	if f.pose:   # talon, pied a plat, puis le talon se leve ; _jambes ajoute ce qu'il faut pour que la jambe reste tendue derriere
		f.pt = f.p; f.tangage = lerpf(lerpf(.30, .08, course), 0, smoothstep(0., .20, u)) - lerpf(.34, .80, course) * smoothstep(.55, 1., u) if marche else lerpf(f.tangage, 0., .22)
	else:
		var e := smoothstep(0., 1., u); var L := (lc + lt) * ech; var h := L * lerpf(.050, .30, course) if marche else L * .07
		f.pt = f.de.lerp(f.p, lerpf(u, e, .8)); f.pt.y += h * sin(PI * pow(u, .85)); f.cap = lerp_angle(f.de_cap, f.cap, e)
		f.tangage = lerpf(f.de_tan - lerpf(.10, .45, course) * sin(PI * minf(u * 1.6, 1.)), lerpf(.30, .08, course), smoothstep(.10, .92, u)) if marche else -.22 * sin(PI * u)

func _corps(dt: float, vh: Vector3, v: float, L: float) -> void:
	var m := minf(v / 1.2, 1.0) * (1. - _air) * (1. - _ass); var ph := TAU * phase; var mi := TAU * (phase - appui * .5); var dandine := 2.1 if espece == "canard" else 1.35 if espece == "ours" else 1.0; var al := global_basis.inverse() * _acc; var vl := global_basis.inverse() * vh; var gl := global_basis.orthonormalized().inverse() * gene
	var av := penche.vers(clampf(al.z * .022 + vl.z * .026 + course * .11, -.35, .42) * (1. - _ass) + accroupi * .35 + gl.z * .16, dt); var ro := roule.vers(clampf(-_rot * vl.z * .022 - al.x * .018, -.3, .3) - gl.x * .16, dt); var ta := tasse.vers(0., dt)
	var souf := sin(temps * 1.55); var repos := (1. - m) * (1. - _ass); var bal := sin(temps * .47) * .6 + sin(temps * .31 + 1.) * .4
	var x := cos(mi) * ecart * lerpf(.26, .10, course) * dandine * m + bal * ecart * .10 * repos; var y := (cos(2. * mi) * lerpf(.018, -.062, course) - lerpf(.012, .075, course)) * (lc + lt) * m - .014 * (lc + lt) + souf * .0025 + ta * .6 - accroupi * .33 * (lc + lt)
	x += _ex[BX]; y += _ex[BY] * (1. - _ass)
	# le bassin ne monte jamais plus haut que ce que les jambes posees permettent
	var plafond := R[0].y + y
	if au_sol and _ass < .5:
		for c: String in pieds:
			var f: Pied = pieds[c]
			if f.pose and marche and f.tangage < 0.: continue   # la jambe arriere pousse sur la pointe : elle ne tire pas le corps vers le bas
			var a := _cheville(f); var h := (R[N["cuisse" + c]] - R[0]).rotated(Vector3.UP, _tour); var hx := Vector2(a.x - x - h.x, a.z - h.z + av * .10).length(); plafond = minf(plafond, a.y + sqrt(maxf(pow((lc + lt) * .985, 2) - hx * hx, .02)) - h.y + (0. if f.pose else (1. - f.u) * .5 * (lc + lt)))
	var by := bassin.vers(plafond - R[0].y, dt) if _air < .5 else bassin.vers(y, dt)
	if _air < .1 and _ass < .1: by = minf(by, plafond - R[0].y + .004)
	P[0] = Vector3(x, R[0].y + by, -av * .10 + _ex[BZ]); var lacet := -cos(ph) * lerpf(.13, .20, course) * m; var rb := cos(mi) * .055 * dandine * m + bal * .02 * repos
	Q[0] = Quaternion(Vector3.UP, lacet + _tour + _ex[HL]) * Quaternion(Vector3.BACK, -rb + ro * .4 + _ex[HR]) * Quaternion(Vector3.RIGHT, av * .35 + nage * 1.15)
	if _ass > 0.: _asseoir()
	var bu := buste_y.vers(clampf(_vers_regard().x * .30, -.5, .5) * (1. - m * .6) * (1. - _danse), dt)
	_local("dos", Quaternion(Vector3.UP, -lacet * .8 + bu * .5 + _ex[BL] * .45) * Quaternion(Vector3.BACK, rb * .9 + ro * .3 + _ex[BR] * .5) * Quaternion(Vector3.RIGHT, _ex[BP] * .5 + av * .35 + ta * -.5 + .03 * _ass)); _local("poitrine", Quaternion(Vector3.UP, -lacet * 1.1 + bu * .5 + _ex[BL] * .55) * Quaternion(Vector3.BACK, rb * .35 + ro * .3 + _ex[BR] * .5) * Quaternion(Vector3.RIGHT, _ex[BP] * .5 + av * .3 - souf * .012 + sin(2. * mi) * .02 * m))

func _asseoir() -> void:
	var t: Transform3D = assise if assise != null else _dernier; _dernier = t; var p := vers_local(t.origin); var e := smoothstep(0., 1., _ass); P[0] = P[0].lerp(p + Vector3(0, .02 + .06 * sin(PI * e), 0), e); Q[0] = Q[0].slerp(Quaternion(Vector3.RIGHT, -.10), e)
var _dernier := Transform3D()

func _derouler(f: Pied, h: Vector3) -> void:   # souleve le talon juste assez pour que la jambe atteigne le sol sans plier le corps
	var l := (lc + lt) * .992
	if not f.pose or not marche or _air > 0. or _ass > 0. or _cheville(f).distance_to(h) <= l: return
	var a := minf(f.tangage, 0.); var b := -1.25; f.tangage = b
	if _cheville(f).distance_to(h) > l: return
	for i in 7:
		var k := (a + b) * .5; f.tangage = k
		if _cheville(f).distance_to(h) > l: a = k
		else: b = k
	f.tangage = b

func _cheville(f: Pied) -> Vector3:   # cheville pour un appui donne : le pied pivote sur l'avant, ou sur le talon a la pose
	var c := wrapf(f.cap - global_rotation.y, -PI, PI); var q := Quaternion(Vector3.UP, c) * Quaternion(Vector3.RIGHT, -f.tangage); var b := vers_local(f.pt); var o := Vector3(0, haut_cheville, -avant.z); var piv := Vector3.ZERO if f.tangage < 0. else Vector3(0, 0, -avant.z * 1.6); return b + Quaternion(Vector3.UP, c) * piv + q * (o - piv)

func _jambes(_L: float) -> void:
	for c: String in pieds:
		var s := 1.0 if c == "G" else -1.0; var f: Pied = pieds[c]; var i: int = N["cuisse" + c]; var h := P[0] + Q[0] * (R[i] - R[0]); _derouler(f, h); var a := _cheville(f); var cap := wrapf(f.cap - global_rotation.y, -PI, PI); var qp := Quaternion(Vector3.UP, cap) * Quaternion(Vector3.RIGHT, -f.tangage)
		if _air > 0. or nage > 0.:
			var mo := clampf(vitesse.y * .16, -1., 1.); var k := .5 + .5 * mo; var b := h + Vector3(s * .015, -(lc + lt) * lerpf(.90, .60 if s > 0 else .84, k), (lc + lt) * (.22 if s > 0 else -.16) * (.6 + k)); var qa := Quaternion(Vector3.RIGHT, .5 * k + .15)
			if nage > 0.: var bt := sin(temps * 7. + (0. if s > 0 else PI)); b = b.lerp(h + Q[0] * Vector3(s * .03, -(lc + lt) * .93, bt * .16), nage); qa = qa.slerp(Q[0] * Quaternion(Vector3.RIGHT, .9), nage)
			var w := maxf(_air, nage); a = a.lerp(b, w); qp = qp.slerp(qa, w)
			if w > .6: f.pt = monde(a - Vector3(0, haut_cheville, -avant.z)); f.p = f.pt; f.cap = global_rotation.y; f.pose = true; f.p.y = _sol(f.p)
		if _ass > 0.:
			var e := smoothstep(0., 1., _ass); var g := h + Vector3(s * (.05 + ecarte), .0, lc * .96); var b := Vector3(g.x, maxf(h.y - lt * .96, haut_cheville + (vers_local(Vector3(global_position.x, _sol(global_position), global_position.z))).y), g.z + .03); a = a.lerp(b, e); qp = qp.slerp(Quaternion(Vector3.UP, s * .12) * Quaternion(Vector3.RIGHT, .12), e); f.pt = monde(a - Vector3(0, haut_cheville, -avant.z)); f.p = f.pt; f.pose = true; f.cap = global_rotation.y
		var pole := Quaternion(Vector3.UP, _tour + wrapf(cap - _tour, -PI, PI) * .6 + s * .10) * Vector3(0, .15, 1); var g2 := _pli(h, a, lc, lt, pole); P[i] = h
		var r0 := _repere((R[N["tibia" + c]] - R[i]).normalized(), Vector3.BACK); var r1 := _repere((R[N["pied" + c]] - R[N["tibia" + c]]).normalized(), Vector3.BACK); var pl := (g2 - (h + a) * .5); pl = pl if pl.length() > .004 else pole
		if not f.pose and _air < .1 and _ass <= 0.:   # en l'air, la cheville ne plie pas plus que la vraie : le talon ne rentre pas dans le mollet
			var ti := Quaternion(Vector3.UP, -cap) * (g2 - a); var neutre := atan2(ti.z, ti.y); qp = Quaternion(Vector3.UP, cap) * Quaternion(Vector3.RIGHT, clampf(-f.tangage, neutre - .35, neutre + .30))
		Q[i] = (_repere((g2 - h).normalized(), pl) * r0.inverse()).get_rotation_quaternion(); _os("tibia" + c, (_repere((a - g2).normalized(), pl) * r1.inverse()).get_rotation_quaternion()); _os("pied" + c, qp); _os("orteil" + c, qp * Quaternion(Vector3.RIGHT, minf(f.tangage, 0.) * .85 if f.pose and _air < .5 else 0.))

func _bras(dt: float, v: float) -> void:
	var me: Dictionary = modele.infos.mesures; var T: int = N.poitrine; var ouv := clampf((float(me.v[0]) + float(me.br[1]) * .75 - R[N.brasG].x) / (la + lb * .7), .10, .62); var m := minf(v / 1.2, 1.) * (1. - _air)
	for c: String in pieds:
		var s := 1.0 if c == "G" else -1.0; var i: int = N["bras" + c]; var ep := P[T] + Q[T] * (R[i] - R[T]); var th := -s * cos(TAU * phase) * lerpf(.42, .85, course) * m; var fl := lerpf(.24 + sin(temps * 1.55 + s) * .015, lerpf(.42, 1.55, course), m) + .25 * maxf(th, 0.) * m; var o := ouv * (1. - .45 * minf(gene.length(), 1.)) + .5 * _air + .06 * course
		if _air > 0.: th = lerpf(th, .55 + clampf(-vitesse.y * .06, -.3, .9), _air); fl = lerpf(fl, .7, _air)
		var qb := Q[T].slerp(Quaternion(Vector3.UP, _tour), .35); var u := qb * (Quaternion(Vector3.BACK, s * o) * Quaternion(Vector3.RIGHT, -th) * Vector3.DOWN); var a := qb * (Quaternion(Vector3.BACK, s * o * .55) * Quaternion(Vector3.RIGHT, -th - fl) * Vector3.DOWN)
		if nage > 0.: var br := temps * 3.4 + (0. if s > 0 else PI); u = u.slerp((Q[0] * Vector3(s * .45, cos(br) * .9 + .1, .3 + sin(br) * .8)).normalized(), nage); a = a.slerp((Q[0] * Vector3(s * .1, cos(br) * .9 + .3, .5)).normalized(), nage)
		var cd := ep + u * la; var ma := cd + a * lb; var pole := cd - (ep + ma) * .5; pole = pole if pole.length() > .01 else Vector3(s * .3, -.2, -1); var doigts := a.slerp(qb * Vector3.DOWN, .15).normalized(); var pouce := (qb * Vector3(-s * .35, 0, 1)).normalized(); var serre := .35 + .35 * course * m
		var b: Variant = buts[c]; _pw[c] = move_toward(_pw[c], float(b.get("w", 1.)) if b != null else 0., dt * (float(b.get("vite", 3.2)) if b != null else 3.2)); var w := smoothstep(0., 1., _pw[c]); var poing := serre
		if b != null: _garde[c] = b.duplicate()
		if w > 0.:
			var g: Dictionary = _garde[c]; var gi := global_basis.inverse(); var but := vers_local(g.pos) - (gi * (g.doigts as Vector3)).normalized() * _paume; var dg := (gi * (g.doigts as Vector3)).normalized(); var pg := (gi * (g.pouce as Vector3)).normalized(); var sg := float(g.get("serre", .8)); var pl := float(g.get("pl", sg)); var po_: Vector3 = g.get("pole", Vector3(s * .75, -.75, -.45)); var src: int = g.get("src", 0)
			if _vu[c].src != src: _vu[c].k = 1. if _pw[c] > .15 else 0.; _vu[c].de = _vu[c].a; _vu[c].src = src   # d'un geste a l'autre la main voyage, elle ne saute pas
			_vu[c].k = move_toward(_vu[c].k, 0., dt * maxf(float(g.get("vite", 3.2)), 3.8)); var k := smoothstep(0., 1., _vu[c].k)
			if k > 0. and not _vu[c].de.is_empty(): var de: Array = _vu[c].de; but = but.lerp(de[0], k); dg = dg.lerp(de[1], k).normalized(); pg = pg.lerp(de[2], k).normalized(); sg = lerpf(sg, de[3], k); pl = lerpf(pl, de[4], k); po_ = po_.lerp(de[5], k)
			_vu[c].a = [but, dg, pg, sg, pl, po_]; doigts = doigts.slerp(dg, w); pouce = pouce.slerp(pg, w); ma = ma.lerp(but, w); pole = pole.lerp(po_.rotated(Vector3.UP, _tour), w); poing = lerpf(serre, pl, w); serre = lerpf(serre, sg, w)
		cd = _pli(ep, ma, la, lb, pole); ma = cd + (ma - cd).normalized() * lb; P[i] = ep; var d1 := (R[N["avant" + c]] - R[i]).normalized(); var d2 := (R[N["main" + c]] - R[N["avant" + c]]).normalized(); var pr := (cd - (ep + ma) * .5); pr = pr if pr.length() > .006 else pole; var pr0 := Vector3(0, 0, -1)
		Q[i] = (_repere((cd - ep).normalized(), pr) * _repere(d1, pr0).inverse()).get_rotation_quaternion(); var qa := (_repere((ma - cd).normalized(), pr) * _repere(d2, pr0).inverse()).get_rotation_quaternion()
		var z: Array = modele.infos.z; var q0: Array = modele.infos.q; var r0 := _repere(Vector3(-s * float(q0[0]) , q0[1], q0[2]).normalized(), Vector3(s * float(z[0]), z[1], z[2])); var qm := (_repere(doigts, pouce) * r0.inverse()).get_rotation_quaternion()
		_os("avant" + c, qa.slerp(qm, .28)); _os("main" + c, qm); var ax := (Vector3(s * float(z[0]), z[1], z[2])).normalized(); _os("doigts" + c, qm * Quaternion(ax, -s * serre * 1.25)); _os("pouce" + c, qm * Quaternion(Vector3(-s * float(q0[0]), q0[1], q0[2]).normalized(), s * poing * .5))
		for j in 3: var x: float = _lv[c][j]; _os(LEVES[j] + c, qm * Quaternion(ax, -s * (1. - x) * 1.3))
const LEVES := ["index", "majeur", "auri"]; var _vu := {"G": {"src": 0, "k": 0., "de": [], "a": []}, "D": {"src": 0, "k": 0., "de": [], "a": []}}
var _garde := {}; var _paume := .0

func _vers_regard() -> Vector2:   # lacet et tangage vers ce qu'il regarde, dans le repere du corps
	if regard == null: return Vector2.ZERO
	var d := vers_local(regard) - (P[N.tete] + Vector3(0, .1, 0)); return Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func _tete(dt: float) -> void:
	var r := _vers_regard(); var hors := absf(r.x) > 2.0; var but := Vector2.ZERO if hors else Vector2(clampf(r.x, -1.25, 1.25), clampf(r.y, -.6, .7)); var ty := tete_y.vers(but.x * .82, dt); var tx := tete_x.vers(but.y * .8, dt)
	var qt := Quaternion(Vector3.UP, ty * (1. - _danse * .7) + _tour + _ex[TL]) * Quaternion(Vector3.RIGHT, _ex[TP] - tx - tasse.x * .5 + parole * .05 - .7 * nage) * Quaternion(Vector3.BACK, roule.x * -.25 + sin(temps * .6) * .015 + humeur * .10 + _ex[TR]); _os("cou", Q[N.poitrine].slerp(qt, .45)); _os("tete", qt)
	_sac_t -= dt
	if _sac_t < 0.: _sac_t = randf_range(.5, 2.4); _sac = Vector2(randf_range(-.10, .10), randf_range(-.06, .06))
	_oeil = _oeil.lerp(Vector2(clampf(but.x - ty, -.42, .42), clampf(but.y - tx, -.3, .3)) + _sac, 1. - exp(-dt * 38)); _clin -= dt
	if _clin < -.16: _clin = randf_range(1.6, 5.2) if randf() > .15 else .12
	var ferme := smoothstep(0., .06, -_clin) * (1. - smoothstep(.08, .16, -_clin)) if _clin < 0. else 0.; ferme = maxf(ferme, clampf(_ex[OEIL], 0., 1.)); var ouv := (1. - ferme) * (OUVERT + _oeil.y * .35)
	for c: String in pieds:
		_local("oeil" + c, Quaternion(Vector3.UP, _oeil.x) * Quaternion(Vector3.RIGHT, -_oeil.y)); _local("paup" + c, Quaternion(Vector3.RIGHT, -ouv)); _local("sous" + c, Quaternion(Vector3.RIGHT, ouv * .42)); _local("oreille" + c, Quaternion(Vector3.RIGHT, -.25 * course - .1 * _air)); _local("oreilb" + c, Quaternion.IDENTITY)
	_local("machoire", Quaternion(Vector3.RIGHT, BOUCHE + maxf(parole, _ex[BOU]) * .30)); 
	for i in 4:
		if N.has("queue%d" % i): _local("queue%d" % i, Quaternion(Vector3.UP, sin(temps * 1.7 - i * .7) * (.16 if espece == "chat" else .05)))
const OUVERT := .76; const BOUCHE := -.10

func _souple(dt: float) -> void:   # oreilles et queue : elles suivent avec du retard
	for c: String in _mou:
		var i: int = N[c]; var d: Dictionary = _mou[c]; var suite := R.find(R[i]); var bout := Vector3(0, .13, -.02) if c.begins_with("oreilb") else Vector3(0, .0, -.12)
		if c.begins_with("queue") and N.has("queue%d" % (int(c[5]) + 1)): bout = R[N["queue%d" % (int(c[5]) + 1)]] - R[i]
		var j := pere[i]; P[i] = P[j] + Q[j] * (R[i] - R[j]); var l := bout.length(); var base := monde(P[i]); var but := monde(P[i] + Q[i] * bout); var p: Vector3 = d.p
		if p == Vector3.INF or p.distance_to(but) > 1.: d.p = but; d.v = Vector3.ZERO; continue
		var k := 260. if c.begins_with("oreilb") else 150.; var n := maxi(1, ceili(dt * 120.)); var h := dt / n
		for q in n: d.v += ((but - d.p) * k - d.v * 13.) * h; d.p += d.v * h
		var dir := ((d.p as Vector3) - base).normalized(); d.p = base + dir * l * ech; Q[i] = (_arc((global_basis * (Q[i] * bout)).normalized(), dir) if false else Quaternion((Q[i] * bout).normalized(), (global_basis.inverse() * dir).normalized())) * Q[i]

func _appliquer() -> void:
	sk.set_bone_pose_position(0, P[0]); sk.set_bone_pose_rotation(0, Q[0])
	if grosse > 0. or _tg > 1.001: grosse -= get_process_delta_time(); _tg = lerpf(_tg, 1.75 if grosse > 0. else 1., .10); sk.set_bone_pose_scale(N.tete, Vector3.ONE * _tg)
	for i in range(1, R.size()): sk.set_bone_pose_rotation(i, (Q[pere[i]].inverse() * Q[i]).normalized())
	for c: String in _lv:
		for j in 3: sk.set_bone_pose_scale(N[LEVES[j] + c], Vector3.ONE * maxf(_lv[c][j], .002))
		_lp[c] = lerpf(_lp[c], 1.38 if geste in [10, 11] and leve_pouce(c) else 1., .2); sk.set_bone_pose_scale(N["pouce" + c], Vector3.ONE * _lp[c])   # replies, ils sont dans le poing sculpte

# ------------------------------------------------------------------ mains
func main_repos(c: String) -> Array:   # doigts, pouce, creux de la paume au repos, dans le repere de l'os
	var s := 1.0 if c == "G" else -1.0; var z: Array = modele.infos.z; return [Vector3(s * .705, -.705, .08).normalized(), Vector3(s * float(z[0]), z[1], z[2]), Vector3(-s * .707, -.707, 0)]
func creux(c: String) -> Vector3: var k: Array = modele.infos.mainc; return Vector3(float(k[0]) * (1. if c == "G" else -1.), k[1], k[2]) - R[N["main" + c]]
func pouce_pour(c: String, doigts: Vector3, paume: Vector3) -> Vector3: return (doigts.cross(paume) * (-1. if c == "G" else 1.)).normalized()
func viser_objet(c: String, ou: Vector3, doigts: Vector3, pouce: Vector3, prise: Vector3, serre := .8) -> void:   # amene un objet tenu (prise : place dans la main) a un point du monde
	var r := main_repos(c); var h := _repere(doigts.normalized(), pouce) * _repere(Vector3(-(-1. if c == "D" else 1.) * float(modele.infos.q[0]), modele.infos.q[1], modele.infos.q[2]).normalized(), r[1]).inverse(); buts[c] = {"pos": ou - h * prise * ech, "doigts": doigts, "pouce": pouce, "w": 1., "serre": serre}
func levres() -> Vector3: var l: Array = modele.infos.levres; return os_monde("tete") * (Vector3(l[0], l[1], l[2]) - R[N.tete])
func devant() -> Vector3: return (os_monde("tete").basis.z).normalized()

func capsules(a: PackedVector4Array, b: PackedVector4Array) -> void:   # volumes qui font de l'ombre au decor
	var me: Dictionary = modele.infos.mesures; var h := monde(P[0]); var t := monde(P[N.tete]); a.append(Vector4(h.x, h.y, h.z, float(me.v[0]) * .82 * ech)); b.append(Vector4(t.x, t.y, t.z, 0))
	for c: String in pieds: var g := monde(P[N["cuisse" + c]]); var p := monde(P[N["pied" + c]]); a.append(Vector4(p.x, p.y, p.z, float(me.ja[1]) * .85 * ech)); b.append(Vector4(g.x, g.y, g.z, 0))
