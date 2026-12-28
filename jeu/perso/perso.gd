class_name Perso extends Node3D
## Un personnage : tenue, matieres, et animation entierement calculee (pas d'images cles).
## Repere local : +z devant, +x a sa gauche ("G"). Les pieds sont fixes dans le monde pendant l'appui.
const COULEURS := {"peau": "d99a92", "truffe": "2a1c1a", "blanc": "f2efe8", "iris": "7a4a20", "pupille": "0a0a0a", "bouche": "5a1c1c", "langue": "c8646a", "dent": "f0e9da", "corne": "f09a2a", "haut": "2f5d8c", "haut2": "e9dfc8", "bord": "23344a", "bas": "2b3a58", "bas2": "6b7c98", "metal": "c9a24a", "chaus": "e9e4d8", "semelle": "f6f3ea", "lacet": "ffffff", "chap": "9c2f2a", "chap2": "f0e6d0", "monture": "1c1a1a", "verre": "1a2026", "or": "e0aa3a", "mousta": "2a1a12", "noir": "101010"}
const MATIERES := ["poil", "poil2", "poil3", "peau", "truffe", "blanc", "iris", "pupille", "bouche", "langue", "dent", "corne", "haut", "haut2", "bord", "bas", "bas2", "metal", "chaus", "semelle", "lacet", "chap", "chap2", "monture", "verre", "or", "mousta", "noir"]
const RUGOSITE := [.85, .85, .85, .55, .28, .1, .1, .1, .35, .3, .2, .35, .92, .92, .9, .88, .88, .3, .42, .6, .8, .85, .85, .3, .06, .22, .8, .5]
const PELAGES := {"ours": {"poil": "5f3e27", "poil2": "b98a5e", "poil3": "3a2618", "iris": "6a3c1a"}, "chat": {"poil": "c67a3a", "poil2": "efe2cf", "poil3": "7a3f1c", "truffe": "c9807a", "iris": "8fa83a"}, "lapin": {"poil": "a89a8c", "poil2": "f2ece2", "poil3": "6b5d52", "truffe": "c9807a", "iris": "5a3a22"}, "cochon": {"poil": "e3a296", "poil2": "8a5a50", "poil3": "cc9988", "truffe": "d98a80", "iris": "4a78a0"}, "canard": {"poil": "f3efe4", "poil2": "e8dcc0", "poil3": "cc99bb", "truffe": "f09a2a", "corne": "d9791a", "iris": "3b2a1c"}}
const TENUES := {"ours": [["h_hoodie", "b_jean", "chaussures", "c_casquette", "a_chaine"], {"haut": "56663a"}], "chat": [["h_veste", "b_jean", "chaussures", "l_rondes"], {"haut": "7a2330"}], "lapin": [["h_chemise", "avantbras", "b_short", "mollets", "chaussures", "m_guidon"], {"haut": "1f5f6b"}], "cochon": [["h_tshirt", "avantbras", "b_short", "mollets", "chaussures", "c_feutre", "l_soleil"], {"haut": "d9952f", "chap": "4a3526"}], "canard": [["h_chemise", "avantbras", "b_short", "mollets", "pieds", "c_bonnet"], {"haut": "b03a30", "bas": "c8b48c"}]}
const TAILLES := {"ours": 1.12, "chat": 1.12, "lapin": 1.12, "cochon": 1.10, "canard": 1.10}

var espece: String; var modele: ModelePerso; var sk := Skeleton3D.new(); var corps := MeshInstance3D.new(); var poils: Array[MeshInstance3D] = []
var mc := ShaderMaterial.new(); var mp := ShaderMaterial.new(); var couleurs := {}; var ech := 1.0
var N := {}; var R: Array[Vector3] = []; var pere: Array[int] = []; var Q: Array[Quaternion] = []; var P: Array[Vector3] = []   # noms, repos, parents, rotations et positions
var lc := 0.0; var lt := 0.0; var la := 0.0; var lb := 0.0; var ecart := .2; var haut_cheville := .08; var avant := Vector3.ZERO
# --- ce que le jeu demande
var vitesse := Vector3.ZERO; var au_sol := true; var accroupi := 0.0; var nage := 0.0; var regard: Variant = null; var parole := 0.0; var humeur := 0.0
var assise: Variant = null          # Transform3D du siege (monde), ou null
var buts := {"G": null, "D": null}  # prise : {pos, doigts, pouce, w, serre} dans le monde
var pente := Callable()             # hauteur du sol sous un point du monde
# --- etat
var pieds := {"G": Pied.new(), "D": Pied.new()}; var phase := 0.0; var temps := 0.0; var marche := false; var course := 0.0; var pas := .5; var appui := .6
var penche := Ressort.new(70, 13); var roule := Ressort.new(70, 12); var tasse := Ressort.new(190, 15); var bassin := Ressort.new(480, 38); var tete_y := Ressort.new(90, 16); var tete_x := Ressort.new(90, 16); var buste_y := Ressort.new(60, 14)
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
	var l: Array = ["tete", "yeux", "paupieres", "mains", "queue"] + pieces; var peau := Skin.new()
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

func _ideal(c: String, serre := 1.08) -> Vector3: var s := 1.0 if c == "G" else -1.0; var p := monde(Vector3(s * ecart * serre, 0, avant.z + R[N.piedG].z + (.02 if s > 0 else -.03) * (1. if serre > 1. else 0.))); p.y = _sol(p); return p
func _sol(p: Vector3) -> float: return pente.call(p) if pente.is_valid() else global_position.y

# ------------------------------------------------------------------ gestes : 1 salut, 2 applaudir, 3 danser, 4 crier, 5 montrer, 6 jeter, 7 trinquer
const DUREES := [0., 2.0, 2.4, 1e9, 1.3, 1.6, .62, 1.5]
var geste := 0; var _serie := 0; var _g := 0.0; var _gw := 0.0; var _danse := 0.0; var _humide := 0.0; var _hv := -1.0; var _pal := PackedVector4Array(); static var cadence := 1.95   # temps de musique par seconde
func gesticuler(n: int) -> void:
	if n == 3 and geste == 3: n = 0
	geste = n; _g = 0.; _serie = (_serie + 1) & 15
	if n == 4: Son.bruit("voix_" + espece, monde(P[N.tete]), .9)
	elif n == 2: Son.bruit("bravo", monde(P[N.poitrine]), .35)
	elif n == 7: Son.bruit("trinque", monde(P[N.poitrine]), .6)
func code_geste() -> int: return _serie << 4 | geste
func _gestes(dt: float) -> void:
	_danse = move_toward(_danse, 1. if geste == 3 else 0., dt * 2.5)
	if geste == 0: return
	_g += dt
	if _g > DUREES[geste] or geste == 3 and vitesse.length() > .9: geste = 0; buts = {"G": null, "D": null}; return
	var b := global_basis.orthonormalized(); var po := monde(P[N.poitrine]); var L := (la + lb) * ech; var la_: float = float(modele.infos.mesures.p[0]) * ech; var ep: float = float(modele.infos.mesures.p[1]) * ech; var u := _g / float(DUREES[geste])
	match geste:
		1: var o := sin(_g * 12.) * .09; buts.D = {"pos": po - b.x * (la_ + L * .34 + o) + Vector3.UP * L * .74 + b.z * L * .25, "doigts": (Vector3.UP - b.x * (o * 3.)).normalized(), "pouce": b.x, "w": 1., "serre": .0}
		2:
			var e := .015 + .11 * absf(sin(_g * 10.)); for c: String in ["G", "D"]: var s := 1. if c == "G" else -1.; buts[c] = {"pos": po + b.z * (ep + L * .42) + b.x * s * e + Vector3.UP * .05, "doigts": (b.z * .55 + Vector3.UP * .75).normalized(), "pouce": (Vector3.UP * .55 - b.z * .75).normalized(), "w": 1., "serre": .05}
		3:   # trois danses, une nouvelle a chaque fois ; toutes tombent sur le temps
			var bt := PI * temps * cadence; var st := _serie % 3
			for c: String in ["G", "D"]:
				var s := 1. if c == "G" else -1.; var h := sin(bt + (0. if s > 0. else PI)); var q: Vector3; var dg := (Vector3.UP * .8 + b.z * .3 + b.x * s * .3).normalized(); var se := .55
				match st:
					0: q = b.x * s * (la_ + L * .26) + Vector3.UP * L * (.26 + .50 * h) + b.z * L * (.36 + .14 * h)      # les poings pompent
					1: q = b.x * (s * la_ * .95 + sin(bt) * L * .30) + Vector3.UP * L * (.92 - .10 * absf(sin(bt))) + b.z * L * .16; dg = (Vector3.UP + b.x * sin(bt) * .7).normalized(); se = .05   # les bras en l'air
					2: var k := smoothstep(-.5, .5, sin(bt * .5) * s); q = b.x * s * lerpf(la_ * .9, la_ + L * .62, k) + Vector3.UP * L * lerpf(-.42, .74, k) + b.z * L * .26; dg = (Vector3.UP * lerpf(-.4, 1., k) + b.x * s * .8 * k + b.z * .3).normalized(); se = .4   # disco
				buts[c] = {"pos": po + q, "doigts": dg, "pouce": (b.x * -s + b.z * .3).normalized(), "w": 1., "serre": se}
		4: parole = maxf(parole, absf(sin(_g * 15.)) * smoothstep(1.3, .9, _g)); tasse.v += sin(_g * 30.) * dt * 9.
		5: var d := ((regard as Vector3) - po).normalized() if regard != null else b.z; buts.D = {"pos": po - b.x * la_ * .6 + d * L * .93 + Vector3.UP * .06, "doigts": d, "pouce": Vector3.UP, "w": 1., "serre": .35}
		6: var k := smoothstep(.1, .75, u); buts.D = {"pos": po - b.x * la_ * 1.1 + Vector3.UP * L * lerpf(.55, .30, k) + b.z * L * lerpf(-.05, .85, k), "doigts": (Vector3.UP * (1. - k) + b.z * (.2 + k)).normalized(), "pouce": b.x, "w": 1., "serre": .8 * (1. - k)}
		7: if buts.D != null: var k := sin(PI * minf(u * 1.3, 1.)); buts.D.pos += (b.z * .24 + Vector3.UP * .22) * k * ech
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
	if _danse > 0.: var bt := PI * temps * cadence; x += sin(bt) * ecart * .72 * _danse; y -= (.5 + .5 * cos(bt * 2.)) * .075 * _danse
	# le bassin ne monte jamais plus haut que ce que les jambes posees permettent
	var plafond := R[0].y + y
	if au_sol and _ass < .5:
		for c: String in pieds:
			var f: Pied = pieds[c]
			if f.pose and marche and f.tangage < 0.: continue   # la jambe arriere pousse sur la pointe : elle ne tire pas le corps vers le bas
			var a := _cheville(f); var h := R[N["cuisse" + c]] - R[0]; var hx := Vector2(a.x - x - h.x, a.z - h.z + av * .10).length(); plafond = minf(plafond, a.y + sqrt(maxf(pow((lc + lt) * .985, 2) - hx * hx, .02)) - h.y + (0. if f.pose else (1. - f.u) * .5 * (lc + lt)))
	var by := bassin.vers(plafond - R[0].y, dt) if _air < .5 else bassin.vers(y, dt)
	if _air < .1 and _ass < .1: by = minf(by, plafond - R[0].y + .004)
	P[0] = Vector3(x, R[0].y + by, -av * .10); var lacet := -cos(ph) * lerpf(.13, .20, course) * m; var rb := cos(mi) * .055 * dandine * m + bal * .02 * repos + sin(PI * temps * cadence) * .19 * _danse
	Q[0] = Quaternion(Vector3.UP, lacet) * Quaternion(Vector3.BACK, -rb + ro * .4) * Quaternion(Vector3.RIGHT, av * .35 + nage * 1.15)
	if _ass > 0.: _asseoir()
	var bu := buste_y.vers(clampf(_vers_regard().x * .30, -.5, .5) * (1. - m * .6), dt)
	_local("dos", Quaternion(Vector3.UP, -lacet * .8 + bu * .5) * Quaternion(Vector3.BACK, rb * .9 + ro * .3) * Quaternion(Vector3.RIGHT, av * .35 + ta * -.5 + .03 * _ass)); _local("poitrine", Quaternion(Vector3.UP, -lacet * 1.1 + bu * .5) * Quaternion(Vector3.BACK, rb * .35 + ro * .3) * Quaternion(Vector3.RIGHT, av * .3 - souf * .012 + sin(2. * mi) * .02 * m))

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
			var e := smoothstep(0., 1., _ass); var g := h + Vector3(s * .05, .0, lc * .96); var b := Vector3(g.x, maxf(h.y - lt * .96, haut_cheville + (vers_local(Vector3(global_position.x, _sol(global_position), global_position.z))).y), g.z + .03); a = a.lerp(b, e); qp = qp.slerp(Quaternion(Vector3.UP, s * .12) * Quaternion(Vector3.RIGHT, .12), e); f.pt = monde(a - Vector3(0, haut_cheville, -avant.z)); f.p = f.pt; f.pose = true; f.cap = global_rotation.y
		var pole := Quaternion(Vector3.UP, cap * .6 + s * .10) * Vector3(0, .15, 1); var g2 := _pli(h, a, lc, lt, pole); P[i] = h
		var r0 := _repere((R[N["tibia" + c]] - R[i]).normalized(), Vector3.BACK); var r1 := _repere((R[N["pied" + c]] - R[N["tibia" + c]]).normalized(), Vector3.BACK); var pl := (g2 - (h + a) * .5); pl = pl if pl.length() > .004 else pole
		if not f.pose and _air < .1 and _ass <= 0.:   # en l'air, la cheville ne plie pas plus que la vraie : le talon ne rentre pas dans le mollet
			var ti := Quaternion(Vector3.UP, -cap) * (g2 - a); var neutre := atan2(ti.z, ti.y); qp = Quaternion(Vector3.UP, cap) * Quaternion(Vector3.RIGHT, clampf(-f.tangage, neutre - .35, neutre + .30))
		Q[i] = (_repere((g2 - h).normalized(), pl) * r0.inverse()).get_rotation_quaternion(); _os("tibia" + c, (_repere((a - g2).normalized(), pl) * r1.inverse()).get_rotation_quaternion()); _os("pied" + c, qp); _os("orteil" + c, qp * Quaternion(Vector3.RIGHT, minf(f.tangage, 0.) * .85 if f.pose and _air < .5 else 0.))

func _bras(dt: float, v: float) -> void:
	var me: Dictionary = modele.infos.mesures; var T: int = N.poitrine; var ouv := clampf((float(me.v[0]) + float(me.br[1]) * .75 - R[N.brasG].x) / (la + lb * .7), .10, .62); var m := minf(v / 1.2, 1.) * (1. - _air)
	for c: String in pieds:
		var s := 1.0 if c == "G" else -1.0; var i: int = N["bras" + c]; var ep := P[T] + Q[T] * (R[i] - R[T]); var th := -s * cos(TAU * phase) * lerpf(.42, .85, course) * m; var fl := lerpf(.24 + sin(temps * 1.55 + s) * .015, lerpf(.42, 1.55, course), m) + .25 * maxf(th, 0.) * m; var o := ouv * (1. - .45 * minf(gene.length(), 1.)) + .5 * _air + .06 * course
		if _air > 0.: th = lerpf(th, .55 + clampf(-vitesse.y * .06, -.3, .9), _air); fl = lerpf(fl, .7, _air)
		var qb := Q[T].slerp(Quaternion(Vector3.UP, 0.), .35); var u := qb * (Quaternion(Vector3.BACK, s * o) * Quaternion(Vector3.RIGHT, -th) * Vector3.DOWN); var a := qb * (Quaternion(Vector3.BACK, s * o * .55) * Quaternion(Vector3.RIGHT, -th - fl) * Vector3.DOWN)
		if nage > 0.: var br := temps * 3.4 + (0. if s > 0 else PI); u = u.slerp((Q[0] * Vector3(s * .45, cos(br) * .9 + .1, .3 + sin(br) * .8)).normalized(), nage); a = a.slerp((Q[0] * Vector3(s * .1, cos(br) * .9 + .3, .5)).normalized(), nage)
		var cd := ep + u * la; var ma := cd + a * lb; var pole := cd - (ep + ma) * .5; pole = pole if pole.length() > .01 else Vector3(s * .3, -.2, -1); var doigts := a.slerp(qb * Vector3.DOWN, .15).normalized(); var pouce := (qb * Vector3(-s * .35, 0, 1)).normalized(); var serre := .35 + .35 * course * m
		var b: Variant = buts[c]; _pw[c] = move_toward(_pw[c], float(b.get("w", 1.)) if b != null else 0., dt * 3.2); var w := smoothstep(0., 1., _pw[c])
		if b != null: _garde[c] = b.duplicate()
		if w > 0.:
			var g: Dictionary = _garde[c]; var gi := global_basis.inverse(); var but := vers_local(g.pos) - (gi * (g.doigts as Vector3)).normalized() * _paume; doigts = doigts.slerp((gi * (g.doigts as Vector3)).normalized(), w); pouce = pouce.slerp((gi * (g.pouce as Vector3)).normalized(), w); ma = ma.lerp(but, w); pole = pole.lerp(Vector3(s * .75, -.75, -.45), w); serre = lerpf(serre, float(g.get("serre", .8)), w)
		cd = _pli(ep, ma, la, lb, pole); ma = cd + (ma - cd).normalized() * lb; P[i] = ep; var d1 := (R[N["avant" + c]] - R[i]).normalized(); var d2 := (R[N["main" + c]] - R[N["avant" + c]]).normalized(); var pr := (cd - (ep + ma) * .5); pr = pr if pr.length() > .006 else pole; var pr0 := Vector3(0, 0, -1)
		Q[i] = (_repere((cd - ep).normalized(), pr) * _repere(d1, pr0).inverse()).get_rotation_quaternion(); var qa := (_repere((ma - cd).normalized(), pr) * _repere(d2, pr0).inverse()).get_rotation_quaternion()
		var z: Array = modele.infos.z; var q0: Array = modele.infos.q; var r0 := _repere(Vector3(-s * float(q0[0]) , q0[1], q0[2]).normalized(), Vector3(s * float(z[0]), z[1], z[2])); var qm := (_repere(doigts, pouce) * r0.inverse()).get_rotation_quaternion()
		_os("avant" + c, qa.slerp(qm, .28)); _os("main" + c, qm); var ax := (Vector3(s * float(z[0]), z[1], z[2])).normalized(); _os("doigts" + c, qm * Quaternion(ax, -s * serre * 1.25)); _os("pouce" + c, qm * Quaternion(Vector3(-s * float(q0[0]), q0[1], q0[2]).normalized(), s * serre * .5))
var _garde := {}; var _paume := .0

func _vers_regard() -> Vector2:   # lacet et tangage vers ce qu'il regarde, dans le repere du corps
	if regard == null: return Vector2.ZERO
	var d := vers_local(regard) - (P[N.tete] + Vector3(0, .1, 0)); return Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func _tete(dt: float) -> void:
	var r := _vers_regard(); var hors := absf(r.x) > 2.0; var but := Vector2.ZERO if hors else Vector2(clampf(r.x, -1.25, 1.25), clampf(r.y, -.6, .7)); var ty := tete_y.vers(but.x * .82, dt); var tx := tete_x.vers(but.y * .8, dt)
	var qt := Quaternion(Vector3.UP, ty) * Quaternion(Vector3.RIGHT, -tx - tasse.x * .5 + parole * .05 - .7 * nage) * Quaternion(Vector3.BACK, roule.x * -.25 + sin(temps * .6) * .015 + humeur * .10); _os("cou", Q[N.poitrine].slerp(qt, .45)); _os("tete", qt)
	_sac_t -= dt
	if _sac_t < 0.: _sac_t = randf_range(.5, 2.4); _sac = Vector2(randf_range(-.10, .10), randf_range(-.06, .06))
	_oeil = _oeil.lerp(Vector2(clampf(but.x - ty, -.42, .42), clampf(but.y - tx, -.3, .3)) + _sac, 1. - exp(-dt * 38)); _clin -= dt
	if _clin < -.16: _clin = randf_range(1.6, 5.2) if randf() > .15 else .12
	var ferme := smoothstep(0., .06, -_clin) * (1. - smoothstep(.08, .16, -_clin)) if _clin < 0. else 0.; var ouv := (1. - ferme) * (OUVERT + _oeil.y * .35)
	for c: String in pieds:
		_local("oeil" + c, Quaternion(Vector3.UP, _oeil.x) * Quaternion(Vector3.RIGHT, -_oeil.y)); _local("paup" + c, Quaternion(Vector3.RIGHT, -ouv)); _local("sous" + c, Quaternion(Vector3.RIGHT, ouv * .42)); _local("oreille" + c, Quaternion(Vector3.RIGHT, -.25 * course - .1 * _air)); _local("oreilb" + c, Quaternion.IDENTITY)
	_local("machoire", Quaternion(Vector3.RIGHT, BOUCHE + parole * .30)); 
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
	for i in range(1, R.size()): sk.set_bone_pose_rotation(i, (Q[pere[i]].inverse() * Q[i]).normalized())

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
