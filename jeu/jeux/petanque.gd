class_name Petanque extends Stand
## La petanque sous les ampoules, en face de la villa. On vise, on choisit sa hauteur, on dose. Le plus pres du cochonnet marque ; sept points et c'est gagne.
const C := Vector3(-1.2, -.022, 38.6); const LA := 2.0; const LO := 6.25; const LIGNE := 33.2; const R := .056; const RC := .036; const BUT := 7; const H := 1. / 200.
const TEINTES := ["d6d9de", "c79a4a", "4a4c55", "b06a48", "9fb7c9", "8c8f6a", "a58aa8", "e8e2d2"]
var _b: Array[Node3D] = []; var _co: MeshInstance3D; var _main: MeshInstance3D; var _pts: MultiMeshInstance3D; var sim := {}; var lacet := 0.; var haut := .55; var force := 0.; var _attend := 0.; var _t := 0.; var _suit := 0.; var _rond: MeshInstance3D
func _init(j: Jeu) -> void:
	super(j, "Petanque"); var s := SphereMesh.new(); s.radius = RC; s.height = RC * 2.; s.radial_segments = 18; s.rings = 9; _co = Objets.piece(s, Objets.matiere("vivant", {"teinte": Color("ff7a1e"), "rug": .5, "emission": .35})); add_child(_co)
	for i in 24: var b := Node3D.new(); b.add_child(Objets.piece(boule(), _mat(0))); b.visible = false; add_child(b); _b.append(b)
	_main = Objets.piece(boule(), _mat(0)); _main.visible = false; add_child(_main); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; var p := SphereMesh.new(); p.radius = .016; p.height = .032; p.radial_segments = 8; p.rings = 4; m.mesh = p; m.instance_count = 22
	_pts = MultiMeshInstance3D.new(); _pts.multimesh = m; _pts.material_override = Objets.matiere("vivant", {"teinte": Color("ffe9b8"), "emission": 1.2}); _pts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _pts.visible = false; add_child(_pts)
	_rond = Objets.piece(Objets.tourner(Objets.V([[.27, 0], [.30, .012], [.27, .018]]), 40), Objets.matiere("vivant", {"teinte": Color("c8322a"), "rug": .4})); _rond.position = Vector3(C.x, C.y, LIGNE); add_child(_rond); neuf(); _poser()
static func boule() -> ArrayMesh:
	# acier, deux stries gravees
	var l := []; for i in 25: var a := -PI / 2. + PI * i / 24.; var r := R * (1. - .035 * float(i in [9, 11, 13, 15])); l.append([maxf(cos(a), 0.) * r, sin(a) * r])
	return Objets.tourner(Objets.V(l), 32)
static func _mat(i: int) -> ShaderMaterial: return Objets.matiere("vivant", {"teinte": Color(TEINTES[i % 8]), "rug": .22 + .05 * (i % 3), "metal": 1.})
func ou() -> Vector3: return Vector3(C.x, 0, clampf(jeu.joueur.global_position.z if jeu.joueur != null else C.z, LIGNE - 1., C.z + LO))
func titre() -> String: return "Pétanque en %d" % BUT
func places_max() -> int: return 8
func par_tete() -> int: return 3 if e.l.size() < 3 else 2
func libre() -> bool: return e.l.size() < 2 or e.b.is_empty() and e.p.all(func(x: int) -> bool: return x == 0) or e.fini
func neuf() -> void: sim = {}; e.p = e.l.map(func(_x: int) -> int: return 0); e.fini = false; e.t = 0; _mene(0)
var _no := 0   # quelle mene : la pause d'apres compte ne relance que la sienne
func retire(i: int) -> void:   # il s'en va : les autres gardent leurs points
	if e.l.size() < 2 or i >= e.p.size(): neuf(); return
	e.p.remove_at(i); sim = {}; _mene(0)
func _mene(debut: int) -> void: _no += 1; e.b = []; e.n = e.l.map(func(_x: int) -> int: return par_tete()); e.c = [C.x + randf_range(-.9, .9), LIGNE + randf_range(6.2, 8.9)]; e.t = debut; e.tient = -1; e.d = 0.
func _classer() -> Array:
	# [distance, joueur] du plus pres au plus loin
	var l := []; for q: Array in e.b: l.append([Vector2(q[0] - e.c[0], q[1] - e.c[1]).length(), q[2]])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); return l
func _suite() -> void:
	# a qui le tour, ou le compte de la mene ; chez l'hote
	var l := _classer(); if not l.is_empty(): e.tient = l[0][1]; e.d = l[0][0]
	if e.n.any(func(x: int) -> bool: return x > 0):
		if e.l.size() > 1:
			var k: int = e.tient; var q := -1
			for i in range(1, e.l.size() + 1):
				var x: int = ((k if k >= 0 else int(e.t)) + i) % e.l.size()
				if e.n[x] > 0: q = x; break   # celui qui tient passe en dernier
			if q >= 0: e.t = q
		if e.tient >= 0: e.txt = "%s tient, à %d cm." % [Table.nom_de(e.l[e.tient]), roundi(e.d * 100.)]
		envoyer(); return
	var g: int = l[0][1]; var pts := 0
	for q: Array in l:
		if q[1] != g: break
		if e.l.size() > 1 or q[0] < .60: pts += 1
	e.p[g] += pts; e.txt = "%s marque %d point%s." % [Table.nom_de(e.l[g]), pts, "s" if pts > 1 else ""] if e.l.size() > 1 else "Ta plus proche : %d cm. %d boule%s à moins de 60." % [roundi(l[0][0] * 100.), pts, "s" if pts > 1 else ""]
	if e.p[g] >= BUT: gagnant(e.l[g], "Pétanque"); return
	var garde := _no; envoyer(); await get_tree().create_timer(3.4).timeout
	if is_inside_tree() and _no == garde and not e.fini and e.l.size() > g: _mene(g); e.txt = "Nouvelle mène."; envoyer()
func traiter(id: int, a: String, v: Variant) -> void:
	if a == "encore" and e.fini: neuf(); e.txt = ""; envoyer(); return
	if a != "lancer" or e.fini or e.l[e.t] != id or not sim.is_empty() or e.n[e.t] <= 0: return
	if v is Array and v.size() == 2 and v[0] is Vector3 and v[1] is Vector3 and v[0].is_finite() and v[1].is_finite() and (v[0] as Vector3).distance_to(Vector3(C.x, 1., LIGNE)) < 2.: e.n[e.t] -= 1; vole.rpc(id, e.t, v[0], (v[1] as Vector3).limit_length(12.), e.b, e.c)
@rpc("authority", "call_local", "reliable") func vole(id: int, k: int, o: Vector3, v: Vector3, b: Array, c: Array) -> void:
	# tout le monde rejoue le meme lancer, pas a pas
	sim = {"p": [Vector3(c[0], C.y + RC, c[1])], "v": [Vector3.ZERO], "k": [-1], "t": 0., "reste": 0., "calme": 0.}
	for q: Array in b: sim.p.append(Vector3(q[0], C.y + R, q[1])); sim.v.append(Vector3.ZERO); sim.k.append(q[2])
	sim.p.append(o); sim.v.append(v); sim.k.append(k); var g: Marcheur = jeu.qui(id); if g != null: g.p.gesticuler(6); Son.bruit("lance", o, .5)
	_montrer(); _suit = 0.
static func pas(p: Array, v: Array, h: float) -> Array:
	# une avance de toutes les boules ; rend les chocs [genre, point, force]
	var r := []
	for i in p.size():
		var ra := RC if i == 0 else R; var q: Vector3 = p[i]; var w: Vector3 = v[i]; var sol := C.y + ra; if w == Vector3.ZERO: continue
		if q.y > sol + .0005 or w.y > .05:
			w.y -= 9.8 * h; q += w * h
			if q.y < sol:
				q.y = sol
				if w.y < -.4: r.append(["sol", q, -w.y])
				w = Vector3(w.x * .60, -w.y * .20 if w.y < -.8 else 0., w.z * .60)
		else:   # elle roule sur le gravier, qui la mange doucement
			q.y = sol; w.y = 0.; var l := w.length(); w = w * maxf(l - (1.05 + .10 * l) * h, 0.) / maxf(l, 1e-6) if l > .015 else Vector3.ZERO; q += w * h
		if absf(q.x - C.x) > LA - ra: q.x = C.x + signf(q.x - C.x) * (LA - ra); r.append(["bois", q, absf(w.x)]); w.x *= -.35
		if absf(q.z - C.z) > LO - ra and q.y < C.y + .25: q.z = C.z + signf(q.z - C.z) * (LO - ra); r.append(["bois", q, absf(w.z)]); w.z *= -.35
		p[i] = q; v[i] = w
	for i in p.size():
		for j in range(i + 1, p.size()): if v[i] != Vector3.ZERO or v[j] != Vector3.ZERO: _choc(p, v, i, j, r)
	return r
static func _choc(p: Array, v: Array, i: int, j: int, r: Array) -> void:
	var d: Vector3 = p[j] - p[i]; var l := d.length(); var s := (RC if i == 0 else R) + R; if l >= s or l < 1e-5: return
	var n := d / l; var mi := .06 if i == 0 else .70; var mj := .70; var u: float = (v[i] - v[j]).dot(n); p[i] -= n * (s - l) * mj / (mi + mj); p[j] += n * (s - l) * mi / (mi + mj)
	if u <= 0.: return
	var k := 1.72 * u * mi * mj / (mi + mj); v[i] -= n * k / mi; v[j] += n * k / mj; r.append(["choc", p[i], u])
func triches(i: int) -> Array: return [["pied", "Pousser le cochonnet du pied", .52], ["talon", "Écarter la meilleure boule d'en face", .42]] if e.l.size() > 1 and e.b.any(func(q: Array) -> bool: return q[2] == i) else []
func tricher(i: int, n: String) -> String:
	if e.fini or not sim.is_empty(): return ""
	if n == "pied":
		var m: Array = []; var d := 1e9; for q: Array in e.b: var l := Vector2(q[0] - e.c[0], q[1] - e.c[1]).length(); if q[2] == i and l < d: d = l; m = q
		if m.is_empty(): return ""
		var u := clampf(.34 / maxf(d, .01), 0., .75); e.c = [lerpf(e.c[0], m[0], u), lerpf(e.c[1], m[1], u)]; _recompter(); return "Le cochonnet a glissé. Tout seul."
	for q: Array in _pres():
		if q[1] == i: continue
		var b: Array = e.b[q[2]]; var v := Vector2(b[0] - e.c[0], b[1] - e.c[1]).normalized() * .38; b[0] = clampf(b[0] + v.x, C.x - LA + R, C.x + LA - R); b[1] = clampf(b[1] + v.y, C.z - LO + R, C.z + LO - R); _recompter(); return "Un petit coup de talon, personne n'a rien vu."
	return ""
func _pres() -> Array:
	var l := []; for k in e.b.size(): l.append([Vector2(e.b[k][0] - e.c[0], e.b[k][1] - e.c[1]).length(), e.b[k][2], k])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); return l
func _recompter() -> void:
	var l := _classer(); if not l.is_empty(): e.tient = l[0][1]; e.d = l[0][0]; e.txt = "%s tient, à %d cm." % [Table.nom_de(e.l[e.tient]), roundi(e.d * 100.)]
	envoyer()
func punir(i: int) -> void: e.p[i] = maxi(e.p[i] - 2, 0); e.txt = "%s perd deux points." % Table.nom_de(e.l[i])
func tireur(_i: int) -> Transform3D: return Transform3D(Basis(), Vector3(C.x, .01, LIGNE))
func attente(i: int) -> Variant: var c := 1. if i % 2 == 0 else -1.; return Transform3D(Basis(Vector3.UP, -c * 1.9), Vector3(C.x + c * (LA + .55), .01, LIGNE + 2.6 + i * .5))
func coup_bot(i: int) -> void:
	if not sim.is_empty(): return
	var o := Vector3(C.x + .14, 1.05, LIGNE + .3); var m := 1e9; var bon := Vector3(0, 4, 5)
	for k in 26:
		var a: float = atan2(e.c[0] - o.x, e.c[1] - o.z) + randf_range(-.03, .03); var f := randf_range(5.2, 8.6); var h := randf_range(.45, .95); var v := Vector3(sin(a) * cos(h), sin(h), cos(a) * cos(h)) * f; var p := [Vector3(0, -9, 0), o]; var w := [Vector3.ZERO, v]
		for q in 700:
			pas(p, w, 1. / 120.)
			if w[1] == Vector3.ZERO: break
		var d := Vector2(p[1].x - e.c[0], p[1].z - e.c[1]).length(); if d < m: m = d; bon = v
	traiter(e.l[i], "lancer", [o, bon * randfn(1., .022) + Vector3(randfn(0., .07), 0, 0)])
func offres(q: Vector3) -> Array:
	if actif or absf(q.x - C.x) > LA + 1.6 or absf(q.z - C.z) > LO + 1.6: return []
	var x := []
	if not inscrit():
		if libre() and e.l.size() < places_max(): x.append_array(entrees(self, "Jouer à la pétanque"))
	elif e.fini: x.append(["utiliser", "Encore une", demander.bind("encore")])
	elif a_moi() and sim.is_empty() and e.n[e.t] > 0: x.append(["utiliser", "À toi de lancer", prendre])
	if inscrit(): x.append(["choix2", "Quitter la partie", demander.bind("sortir")])
	return [.9, Vector3(C.x, 1.1, clampf(q.z, LIGNE, C.z + LO)), x] if not x.is_empty() else []
func prendre() -> void: super(); lacet = atan2(e.c[0] - C.x, e.c[1] - LIGNE); haut = .60; force = 0.; _attend = .3; _suit = 0.
func jouer(dt: float) -> void:
	var j := jeu.joueur; j.global_position = Vector3(C.x, .0, LIGNE); j.cap = lacet; j.p.vitesse = Vector3.ZERO; j.p.visible = false; _t += dt; _attend -= dt; var iv: float = jeu.mains.ivresse; var s: float = Reglages.d.souris / 5.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: lacet -= jeu.souris.x * .0009 * s; haut -= jeu.souris.y * .0012 * s
	lacet = clampf(lacet - Input.get_axis("gauche", "droite") * dt * .35, -.42, .42); haut = clampf(haut + Input.get_axis("reculer", "avancer") * dt * .5, .12, 1.15)
	var tr := Vector2(sin(_t * 1.7) + .4 * sin(_t * 4.1), cos(_t * 1.3)) * (.006 + .034 * iv); var a := lacet + tr.x; var h := haut + tr.y; var d := Vector3(sin(a), 0, cos(a)); var oeil := Vector3(C.x, 1.62, LIGNE - .55); var o := Vector3(C.x, 1.05, LIGNE + .3) + Vector3(-cos(a), 0, sin(a)) * .16; var vol := d * cos(h) + Vector3.UP * sin(h)
	var vise_ := oeil + d * 4. + Vector3(0, -1.05, 0); if not sim.is_empty(): _suit += dt; var c := Vector3(e.c[0], 0, e.c[1]); var u := smoothstep(.25, 1.1, _suit); oeil = oeil.lerp(c + Vector3(0, 1.35, -1.9), u); vise_ = vise_.lerp(c, u)
	j.cam.global_position = j.cam.global_position.lerp(oeil, 1. - exp(-dt * 6.)); j.cam.global_basis = j.cam.global_basis.slerp(Basis.looking_at(vise_ - j.cam.global_position), 1. - exp(-dt * 8.)).orthonormalized(); j.cam.fov = lerpf(j.cam.fov, 46., 1. - exp(-dt * 5.))
	var pret_: bool = sim.is_empty() and a_moi() and _attend < 0. and e.n[e.t] > 0; _main.visible = pret_; _pts.visible = pret_ and force > .02
	if pret_:
		var i: int = e.t; _main.material_override = _mat(i); _main.global_position = o - vol * .16 * force
		if Input.is_action_pressed("agir"): force = minf(force + dt * .55, 1.)
		elif force > .03: demander("lancer", [o, vol * lerpf(4.2, 9.6, force)]); force = 0.; _attend = .6
		if force > .02:   # on voit partir le debut de la courbe, pas l'arrivee
			var v := vol * lerpf(4.2, 9.6, force); for k in 22: var t := .035 * (k + 1); var q := o + v * t + Vector3(0, -4.9 * t * t, 0); _pts.multimesh.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * (1. - k * .035) * float(q.y > 0.)), q))
	if Input.is_action_just_pressed("utiliser") or (not a_moi() or e.n[e.t] <= 0) and sim.is_empty() and _attend < -.4: quitter()
func quitter() -> void: _main.visible = false; _pts.visible = false; super(); jeu.joueur.lacet = PI; jeu.joueur.tangage = -.2
func recu(_a: Dictionary) -> void: if sim.is_empty(): _poser()
func _poser() -> void:
	_co.position = Vector3(e.c[0], C.y + RC, e.c[1])
	for i in _b.size():
		var la: bool = i < e.b.size(); _b[i].visible = la
		if la: _b[i].position = Vector3(e.b[i][0], C.y + R, e.b[i][1]); (_b[i].get_child(0) as MeshInstance3D).material_override = _mat(e.b[i][2])
func _montrer() -> void:
	_co.position = sim.p[0]
	for i in range(1, mini(sim.p.size(), _b.size() + 1)):
		var n := _b[i - 1]; var d: Vector3 = sim.p[i] - n.position; n.visible = true; n.position = sim.p[i]; (n.get_child(0) as MeshInstance3D).material_override = _mat(sim.k[i])
		if d.length() > 1e-4 and d.length() < .5: var x := Vector3.UP.cross(d); if x.length() > 1e-5: n.rotate(x.normalized(), d.length() / R)
func _process(dt: float) -> void:
	if sim.is_empty(): return
	sim.reste += minf(dt, .1); sim.t += dt
	while sim.reste > H:
		sim.reste -= H
		for c: Array in pas(sim.p, sim.v, H):
			if c[0] == "choc":
				Son.bruit("boule", c[1], clampf(c[2] * .22, .06, 1.1))
				if c[2] > 1.2: jeu.choc(c[1], .15)
			elif c[2] > .5:
				Son.bruit("boule_sol" if c[0] == "sol" else "gobelet", c[1], clampf(c[2] * .16, .08, .8))
				if c[0] == "sol" and c[2] > 1.5:
					for k in 5: jeu.fumee.souffler(c[1], Vector3(randf() - .5, .7, randf() - .5) * .5, .03, .7, .25)
	_montrer(); sim.calme = sim.calme + dt if sim.v.all(func(w: Vector3) -> bool: return w == Vector3.ZERO) else 0.
	if sim.calme < .35 and sim.t < 9.: return
	if not Reseau.maitre(): sim = {}; _poser(); return
	e.b = []
	for i in range(1, sim.p.size()): e.b.append([sim.p[i].x, sim.p[i].z, sim.k[i]])
	e.c = [sim.p[0].x, sim.p[0].z]; sim = {}; _suite()
func panneau() -> Dictionary:
	if e.l.is_empty(): return {}
	var x := []; for i in e.l.size(): x.append(["%s  %s" % [Table.nom_de(e.l[i]), "•".repeat(e.n[i])], str(e.p[i]), i == e.t and not e.fini])
	return {"titre": titre(), "lignes": x, "txt": e.txt, "bas": "Vise, puis maintiens %s pour doser." % Manette.mot(Jeu.touche("agir")) if actif and sim.is_empty() else "", "force": force if actif else 0.}
