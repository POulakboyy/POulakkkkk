class_name Pong extends Stand
## Le jeu des gobelets, sur la terrasse : six chacun, deux balles par tour, un gobelet touche est un gobelet bu.
const C := Vector3(-7.75, .76, -11.2); const L := .98; const l_ := .38; const R := .0195; const GR := .044; const GH := .112
var _g := [[], []]; var balle: MeshInstance3D; var sim := {}; var lacet := 0.0; var haut := .0; var force := 0.0; var _t := 0.0; var _attend := 0.0; var _bu := {}
func _init(j: Jeu) -> void:
	super(j, "Pong"); var bois := Objets.matiere("vivant", {"teinte": Color("8f5f38"), "rug": .34, "emission": .10}); var noir := Objets.matiere("vivant", {"teinte": Color("1a1614"), "rug": .5, "metal": .6}); var clair := Objets.matiere("vivant", {"teinte": Color("dcc59c"), "rug": .5, "emission": .10})
	for i in 5: _boite(Vector3(l_ * 2. / 5. - .006, .034, L * 2.), C + Vector3((i - 2) * l_ * 2. / 5., -.017, 0), bois)
	for s: float in [-1., 1.]:
		_boite(Vector3(.020, .046, L * 2. + .04), C + Vector3(s * (l_ + .010), -.022, 0), clair); _boite(Vector3(l_ * 2. + .04, .046, .020), C + Vector3(0, -.022, s * (L + .010)), clair); _boite(Vector3(l_ * 1.7, .03, .03), C + Vector3(0, -.055, s * .7), noir)
		for x: float in [-1., 1.]: var p := Objets.piece(Objets.tourner(Objets.V([[.021, 0], [.022, .01], [.016, .03], [.014, .70]]), 14), noir); p.position = Vector3(C.x + x * l_ * .82, 0, C.z + s * .7); add_child(p)
	var st := StaticBody3D.new(); var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(l_ * 2., C.y, L * 2.); f.shape = b; st.position = Vector3(C.x, C.y * .5, C.z); st.add_child(f); add_child(st)
	for c in 2:
		for i in 6: var n := Node3D.new(); n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, .002], [.030, .002], [.032, 0], [.033, .004], [.0345, .03], [.035, .032], [.043, .108], [.0455, .110], [.0452, .113], [.042, .112], [.0335, .012], [0, .010]]), 30), Objets.matiere("vivant", {"teinte": Color("c03427") if c == 0 else Color("2b7f95"), "rug": .3, "emission": .24}))); var li := Objets.piece(Objets.tourner(Objets.V([[0, .052], [.0365, .052]]), 24), Objets.matiere("vivant", {"teinte": Color("d8941c"), "rug": .08, "emission": .55})); n.add_child(li); n.position = pos_gobelet(c, i); add_child(n); _g[c].append(n)
	balle = Objets.piece(SphereMesh.new(), Objets.matiere("vivant", {"teinte": Color("f3ead2"), "rug": .3})); (balle.mesh as SphereMesh).radius = R; (balle.mesh as SphereMesh).height = R * 2; balle.visible = false; add_child(balle); neuf()
func _boite(t: Vector3, p: Vector3, m: Material) -> void: var b := BoxMesh.new(); b.size = t; var o := Objets.piece(b, m); o.position = p; add_child(o)
static func pos_gobelet(c: int, i: int) -> Vector3: var r := 0 if i < 3 else 1 if i < 5 else 2; var k: int = i - [0, 3, 5][r]; var s := -1. if c == 0 else 1.; return C + Vector3((k - (2 - r) * .5) * .094, 0, s * (L - .10 - r * .082))   # c : le camp dont ce sont les gobelets
func ou() -> Vector3: return Vector3(C.x, 0, C.z)
func titre() -> String: return "Gobelets"
func triches(i: int) -> Array: return [["remettre", "Relever un de tes gobelets", .55]] if e.v[i] != 63 else []
func tricher(i: int, _n: String) -> String:
	for k in 6: if not e.v[i] & 1 << k: e.v[i] |= 1 << k; envoyer(); return "Un gobelet de plus debout."
	return ""
func punir(i: int) -> void:
	for k in 6: if e.v[i] & 1 << k and e.v[i] != 1 << k: e.v[i] &= ~(1 << k); break
	e.txt = "%s trichait et boit un gobelet." % Table.nom_de(e.l[i]); bois.rpc(e.l[i])
func places_max() -> int: return 2
func tireur(i: int) -> Transform3D: var s := -1. if i == 0 else 1.; return Transform3D(Basis(Vector3.UP, PI if s > 0. else 0.), Vector3(C.x + .12 * s, .01, C.z + s * (L + .42)))
func attente(i: int) -> Variant: return tireur(i)
func coup_bot(i: int) -> void:   # il cherche un lancer qui rentre avec la vraie physique, puis sa main tremble
	if not sim.is_empty(): return
	var s := -1. if i == 0 else 1.; var o := Vector3(C.x + .1 * s, 1.3, C.z + s * (L + .2)); var bon := Vector3(0, 1.6, -s * 3.)
	for k in 120:
		var v := Vector3(randf_range(-.4, .4), randf_range(.8, 2.4), -s * randf_range(2.2, 4.4)); var m := {"o": o, "v": v, "in": -1, "r": false}
		for q in 300: if pas(m, [e.v[0], e.v[1]], 1. / 240.) == "dans" or m.o.y < .2: break
		if m.in >= 0 and m.in / 6 == 1 - i: bon = v; break
	traiter(e.l[i], "lancer", [o, bon + Vector3(randfn(0., .045), randfn(0., .05), randfn(0., .05))])
func neuf() -> void: e.t = 0; e.n = 2; e.v = [63, 63]; e.fini = false
func traiter(id: int, a: String, v: Variant) -> void:
	if a == "encore" and e.fini: neuf(); e.txt = ""; envoyer(); return
	if e.fini or e.l[e.t] != id: return
	if a == "lancer" and v is Array and v.size() == 2 and v[0] is Vector3 and v[1] is Vector3 and v[0].is_finite() and v[1].is_finite(): vole.rpc(id, v[0], (v[1] as Vector3).limit_length(9.))
	elif a == "fini" and v is int:
		var c: int = 1 - e.t if e.l.size() > 1 else 1; var autre: int = e.l[c] if e.l.size() > 1 else id; e.n -= 1
		if v >= 0 and v < 6 and e.v[c] & 1 << v: e.v[c] &= ~(1 << v); e.txt = "Dedans ! %s boit." % Table.nom_de(autre) if e.l.size() > 1 else "Dedans !"; bois.rpc(autre)
		else: e.txt = "À côté."
		if e.v[c] == 0: gagnant(id, "Gobelets"); return
		if e.n == 0: e.n = 2; e.t = (e.t + 1) % e.l.size()
		envoyer()
@rpc("authority", "call_local", "reliable") func bois(id: int) -> void:
	Son.bruit("bravo", C, .6); if id == Reseau.moi() and jeu.mains != null: jeu.mains.trinquer_seul()
	elif id < 0 and jeu.qui(id) != null: (jeu.qui(id) as Pote).mains.trinquer_seul()
@rpc("authority", "call_local", "reliable") func vole(id: int, o: Vector3, v: Vector3) -> void: sim = {"o": o, "v": v, "t": 0., "id": id, "reste": 0., "in": -1, "r": false}; balle.visible = true; Son.bruit("lance", o, .4); var g: Marcheur = jeu.qui(id); if g != null: g.p.gesticuler(6)
static func pas(s: Dictionary, debout: Array, h: float) -> String:   # une avance de la balle ; dit ce qu'elle vient de toucher
	var o: Vector3 = s.o; var v: Vector3 = s.v; v.y -= 9.8 * h; v *= 1. - .10 * h; var av := o; o += v * h; var r := ""
	for c in 2:
		for i in 6:
			if not debout[c] & 1 << i: continue
			var g := pos_gobelet(c, i); var d := Vector2(o.x - g.x, o.z - g.z); var l := d.length(); if l > GR + R or o.y > g.y + GH + R: continue
			var haut_ := g.y + GH
			if l < GR - .012 and av.y >= haut_ - .004 and o.y < haut_: s.in = c * 6 + i; s.o = o; s.v = v; return "dans"
			var bord := Vector3(g.x + d.x / maxf(l, 1e-4) * GR, haut_, g.z + d.y / maxf(l, 1e-4) * GR); var n := o - bord if o.y > haut_ - .006 else Vector3(d.x, 0, d.y); var m := n.length(); n = n / maxf(m, 1e-5)
			if o.y > haut_ - .006 and m < R or o.y <= haut_ - .006 and l > GR - .012: if v.dot(n) < 0.: v -= n * v.dot(n) * 1.55; r = "bord"
			if o.y > haut_ - .006 and m < R: o = bord + n * R
	if v.y < 0. and o.y < C.y + R and av.y >= C.y + R - .01 and absf(o.x - C.x) < l_ and absf(o.z - C.z) < L: o.y = C.y + R; v = Vector3(v.x * .94, -v.y * .80, v.z * .94); r = "table"; s.r = true
	if o.y < R: o.y = R; v = Vector3(v.x * .8, absf(v.y) * .62, v.z * .8); r = "sol"; s.sol = true
	s.o = o; s.v = v; return r
func offres(q: Vector3) -> Array:
	var d := maxf(absf(q.x - C.x) - l_, 0.) + maxf(absf(q.z - C.z) - L, 0.); if d > .95 or actif: return []
	var x := []; if not inscrit(): if e.l.size() < 2: x.append_array(entrees(self, "Jouer aux gobelets"))
	elif e.fini: x.append(["utiliser", "Encore une", func() -> void: demander("encore")])
	elif a_moi() and sim.is_empty(): x.append(["utiliser", "À toi de lancer", prendre])
	if inscrit(): x.append(["choix2", "Quitter la partie", func() -> void: demander("sortir")])
	return [d, C + Vector3(0, .42, 0), x] if not x.is_empty() else []
func _cote() -> float: return -1. if e.l.find(Reseau.moi()) == 0 else 1.
func prendre() -> void: super(); lacet = 0.; haut = 0.; force = 0.; _attend = .3
func jouer(dt: float) -> void:
	var j := jeu.joueur; var s := _cote(); var pied := Vector3(C.x + .12 * s, .01, C.z + s * (L + .42)); j.global_position = pied; j.cap = PI if s > 0. else 0.; j.p.vitesse = Vector3.ZERO; j.p.visible = false; _t += dt; _attend -= dt; var iv: float = jeu.mains.ivresse
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: lacet -= jeu.souris.x * .0011 * (Reglages.d.souris / 5.); haut -= jeu.souris.y * .0011 * (Reglages.d.souris / 5.)
	lacet = clampf(lacet - Input.get_axis("gauche", "droite") * dt * .4, -.45, .45); haut = clampf(haut + Input.get_axis("reculer", "avancer") * dt * .4, -.35, .45)
	var trem := Vector2(sin(_t * 1.9) + .4 * sin(_t * 4.3), cos(_t * 1.5)) * (.008 + .035 * iv); var b := Basis(Vector3.UP, (0. if s > 0. else PI) + lacet + trem.x) * Basis(Vector3.RIGHT, haut + trem.y); var oeil := Vector3(C.x, 1.52, C.z + s * (L + .55)); var o := oeil + b * Vector3(.10, -.16, -.34)
	var vue := b * Basis(Vector3.RIGHT, -.36); j.cam.global_position = j.cam.global_position.lerp(oeil, 1. - exp(-dt * 7.)); j.cam.global_basis = j.cam.global_basis.slerp(vue, 1. - exp(-dt * 9.)).orthonormalized(); j.cam.fov = lerpf(j.cam.fov, 48., 1. - exp(-dt * 5.))
	if sim.is_empty() and a_moi() and _attend < 0.:
		balle.visible = true; balle.global_position = o + b.z * .12 * force
		if Input.is_action_pressed("agir"): force = minf(force + dt * .75, 1.)
		elif force > .03: demander("lancer", [o, (b * Basis(Vector3.RIGHT, .52)) * Vector3(0, 0, -1) * lerpf(2.6, 5.4, force)]); force = 0.; _attend = .5
	if Input.is_action_just_pressed("utiliser") or (not a_moi() and sim.is_empty() and _attend < -.3): quitter()
func quitter() -> void:
	super(); if sim.is_empty(): balle.visible = false
	jeu.joueur.lacet = 0. if _cote() > 0. else PI
func _process(dt: float) -> void:
	for c in 2: for i in 6: var n: Node3D = _g[c][i]; var la: bool = e.v[c] & 1 << i != 0; n.scale = n.scale.lerp(Vector3.ONE if la else Vector3.ONE * .001, 1. - exp(-dt * 6.)); n.visible = n.scale.x > .02
	if sim.is_empty(): return
	sim.reste += minf(dt, .1); sim.t += dt; var debout := [e.v[0], e.v[1]]
	while sim.reste > 1. / 240. and sim.in < 0:
		sim.reste -= 1. / 240.; var r := pas(sim, debout, 1. / 240.)
		if r == "dans": Son.bruit("dans_verre", sim.o, 1.); Son.bruit("goutte", sim.o, .6)
		elif r != "": Son.bruit("balle", sim.o, clampf((sim.v as Vector3).length() * .22, .05, .7))
	balle.global_position = sim.o if sim.in < 0 else pos_gobelet(sim.in / 6, sim.in % 6) + Vector3(0, .055, 0)
	if sim.t > (1.0 if sim.in >= 0 and false else 3.2) or sim.in >= 0 and sim.t > 1.2 or sim.get("sol", false) and sim.t > 1.3:
		var qui_: int = sim.id; var moi: bool = qui_ == Reseau.moi(); var c: int = 1 - e.t if e.l.size() > 1 else 1; var k: int = sim.in % 6 if sim.in >= 0 and sim.in / 6 == c else -1; sim = {}; balle.visible = false; if moi: demander("fini", k)
		elif qui_ < 0 and Reseau.maitre(): traiter(qui_, "fini", k)
func panneau() -> Dictionary:
	if e.l.is_empty(): return {}
	var x := []
	for i in e.l.size():
		var n := 0
		for k in 6: n += e.v[1 - i if e.l.size() > 1 else 1] >> k & 1
		x.append([Table.nom_de(e.l[i]) if e.l.size() > 1 else "À vider", str(n), i == e.t and not e.fini])
	return {"titre": titre(), "lignes": x, "txt": e.txt, "bas": ("Maintiens %s pour doser, relâche pour lancer   (%d)" % [Manette.mot(Jeu.touche("agir")), e.n]) if actif else "", "force": force if actif else 0.}
