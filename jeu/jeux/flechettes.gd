class_name Flechettes extends Stand
## 301 aux flechettes, sur le mur de la terrasse. On vise a la souris, la main tremble un peu, plus encore apres quelques verres.
const C := Vector3(8.72, 1.50, -5.172); const LIGNE := -7.45; const ORDRE := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]; const DEPART := 301
var _dards: Array[Node3D] = []; var _vol := {}; var vise := Vector2.ZERO; var _t := 0.0; var serre := 0.0; var _attend := 0.0; var _main: Node3D
func _init(j: Jeu) -> void:
	super(j, "Flechettes"); var o := Objets.piece(Objets.tourner(Objets.V([[0, 0], [.222, 0], [.226, .004], [.226, .030], [.222, .034], [0, .034]]), 64), Objets.matiere("vivant", {"teinte": Color("17130f"), "rug": .8})); o.position = C + Vector3(0, 0, .034); o.rotation.x = -PI / 2; add_child(o); var f := Objets.piece(_disque(.2255), Objets.matiere("vivant", {"motif_type": 3, "rug": .85, "emission": .55, "chiffres": Textures.lire("cible")})); f.position = C + Vector3(0, 0, -.0005); f.rotation.y = PI; add_child(f)
	for i in 3: var d := dard(["b03a30", "1f5f6b", "d9952f"][i]); d.visible = false; add_child(d); _dards.append(d)
	_main = dard("b03a30"); _main.visible = false; add_child(_main); neuf()
static func _disque(r: float) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_normal(Vector3.BACK); s.set_color(Color.WHITE); s.set_uv(Vector2(.5, .5)); s.add_vertex(Vector3.ZERO)
	for i in 65: var a := TAU * i / 64.; s.set_normal(Vector3.BACK); s.set_color(Color.WHITE); s.set_uv(Vector2(.5 + cos(a) * .499, .5 - sin(a) * .499)); s.add_vertex(Vector3(cos(a) * r, sin(a) * r, 0))
	for i in 64: s.add_index(0); s.add_index(i + 2); s.add_index(i + 1)
	return s.commit()
static func dard(c: String) -> Node3D:   # la pointe a l'origine, le corps vers -z
	var n := Node3D.new(); var p := Node3D.new(); p.rotation.x = -PI / 2; n.add_child(p); p.add_child(Objets.piece(Objets.tourner(Objets.V([[0, 0], [.0011, .004], [.0012, .030]]), 8), Objets.matiere("vivant", {"teinte": Color("c9ccd0"), "rug": .2, "metal": 1.}))); p.add_child(Objets.piece(Objets.tourner(Objets.V([[.0012, .029], [.0032, .034], [.0036, .055], [.0030, .078], [.0022, .082]]), 14), Objets.matiere("vivant", {"teinte": Color("b98a3e"), "rug": .28, "metal": 1.}))); p.add_child(Objets.piece(Objets.tourner(Objets.V([[.0021, .081], [.0021, .118], [0, .119]]), 8), Objets.matiere("vivant", {"teinte": Color("1c1a1a"), "rug": .5})))
	for i in 2: var b := BoxMesh.new(); b.size = Vector3(.034, .036, .0006); var a := Objets.piece(b, Objets.matiere("vivant", {"teinte": Color(c), "rug": .7})); a.position.y = .124; a.rotation.y = i * PI / 2; p.add_child(a)
	return n
func ou() -> Vector3: return Vector3(C.x, 0, LIGNE)
func titre() -> String: return "Fléchettes, 301"
func triches(i: int) -> Array: return [["ardoise", "Truquer l'ardoise, 30 points", .60], ["gener", "Effacer le dernier lancer d'en face", .45]] if e.s[i] > 40 else []
func tricher(i: int, n: String) -> String:
	if e.fini: return ""
	if n == "ardoise":
		if e.s[i] <= 40: return ""
		e.s[i] -= 30; envoyer(); return "Trente points de moins, ni vu ni connu."
	var a: int = (i + 1) % e.l.size(); e.s[a] = mini(e.s[a] + 20, DEPART); envoyer(); return "Vingt points de plus pour %s." % Table.nom_de(e.l[a])
func punir(i: int) -> void: e.s[i] = mini(e.s[i] + 60, DEPART); e.txt = "%s reprend 60 points." % Table.nom_de(e.l[i]); if e.t == i: e.t = (e.t + 1) % e.l.size(); e.n = 3
func libre() -> bool: return e.l.size() < 2 or e.s.all(func(x: int) -> bool: return x == DEPART) or e.fini
func tireur(_i: int) -> Transform3D: return Transform3D(Basis(), Vector3(C.x + .10, .01, LIGNE))
func attente(i: int) -> Variant: var x: float = [-.86, .86, -1.35, 1.35][i % 4]; return Transform3D(Basis(Vector3.UP, PI + x * .35), Vector3(C.x + x, .01, C.z - .62))
func coup_bot(i: int) -> void:
	if not _vol.is_empty(): return
	var r: int = e.s[i]; var n := 20 if r > 60 or r <= 0 else mini(r, 20); var k: int = ORDRE.find(n); var a := TAU / 20. * k; var l := .103 if r > 60 else .135; traiter(e.l[i], "lancer", Vector2(sin(a), cos(a)) * l + Vector2(randfn(0., .024), randfn(0., .024)))
func retire(i: int) -> void:   # les autres gardent leur score
	if e.l.size() < 2 or i >= e.s.size(): neuf(); return
	e.s.remove_at(i); e.n = 3; e.d = []; e.avant = e.s[e.t]
func neuf() -> void: e.t = 0; e.n = 3; e.s = e.l.map(func(_x: int) -> int: return DEPART); e.d = []; e.fini = false; e.avant = DEPART
static func points(x: float, y: float) -> Array:   # [points, texte] ; x vers la droite de celui qui vise
	var r := Vector2(x, y).length(); if r > .170: return [0, "à côté"]
	if r < .0068: return [50, "plein centre"]
	if r < .0165: return [25, "vingt-cinq"]
	var n: int = ORDRE[posmod(roundi(atan2(x, y) / (TAU / 20.)), 20)]; if r > .161: return [n * 2, "double %d" % n]
	if r > .098 and r < .108: return [n * 3, "triple %d" % n]
	return [n, str(n)]
static func monde(x: float, y: float) -> Vector3: return C + Vector3(-x, y, -.006)
func traiter(id: int, a: String, v: Variant) -> void:
	if a == "encore" and e.fini: neuf(); e.txt = ""; envoyer()
	if a != "lancer" or not v is Vector2 or not (v as Vector2).is_finite() or e.fini or e.l[e.t] != id: return
	var p := points(v.x, v.y); if e.n == 3: e.d = []; e.avant = e.s[e.t]
	e.n -= 1; e.d.append([v.x, v.y]); vole.rpc(id, v, 3 - e.n - 1); var s: int = e.s[e.t] - p[0]; e.txt = "%s : %s" % [Table.nom_de(id), p[1]] if e.l.size() > 1 else p[1]
	if s < 0: e.s[e.t] = e.avant; e.txt += ", trop. Retour à %d" % e.avant; e.n = 0
	else: e.s[e.t] = s
	if s == 0: gagnant(id, "Fléchettes"); return
	if e.n == 0: e.t = (e.t + 1) % e.l.size(); e.n = 3
	envoyer()
@rpc("authority", "call_local", "reliable") func vole(id: int, v: Vector2, k: int) -> void:
	if k == 0: for d in _dards: d.visible = false
	var g: Marcheur = jeu.qui(id); var de := g.p.monde(g.p.P[g.p.N.mainD]) if g != null else Vector3(C.x, 1.55, LIGNE); if id == Reseau.moi() and actif: de = _main.global_position
	if g != null: g.p.gesticuler(6)
	_vol = {"k": k, "de": de, "a": monde(v.x, v.y), "t": 0., "x": randf_range(-.12, .12), "s": points(v.x, v.y)[0]}; _dards[k].visible = true; Son.bruit("lance", de, .6)
func offres(q: Vector3) -> Array:
	var d := Vector2(q.x - C.x, q.z - LIGNE).length(); if d > 1.3 or actif: return []
	var l := []; var ou := Vector3(C.x, 1.30, LIGNE + .5)
	if not inscrit():
		if libre() and e.l.size() < 8: l.append_array(entrees(self, "Jouer aux fléchettes"))
	elif e.fini: l.append(["utiliser", "Encore une", func() -> void: demander("encore")])
	elif a_moi(): l.append(["utiliser", "À toi de lancer", prendre])
	if inscrit(): l.append(["choix2", "Quitter la partie", func() -> void: demander("sortir")])
	return [d, ou, l] if not l.is_empty() else []
func prendre() -> void: super(); vise = Vector2(randf_range(-.05, .05), randf_range(-.05, .05)); serre = 0.; _attend = .3; jeu.joueur.cap = 0.; jeu.joueur.global_position = Vector3(C.x + .10, .01, LIGNE)
func jouer(dt: float) -> void:
	var j := jeu.joueur; j.p.vitesse = Vector3.ZERO; j.global_position = Vector3(C.x + .10, .01, LIGNE); j.cap = 0.; j.p.visible = false; _t += dt; _attend -= dt; var oeil := Vector3(C.x, 1.56, LIGNE + .12); j.cam.global_position = j.cam.global_position.lerp(oeil, 1. - exp(-dt * 7.)); var but := monde(vise.x * .5, vise.y * .5); j.cam.global_basis = j.cam.global_basis.slerp(Basis.looking_at(but - j.cam.global_position), 1. - exp(-dt * 9.)).orthonormalized(); j.cam.fov = lerpf(j.cam.fov, (24. if e.l.size() < 2 else 33.) - 5. * serre, 1. - exp(-dt * 5.))
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: vise += jeu.souris * Vector2(1, -1) * .00042 * (Reglages.d.souris / 5.)
	vise = (vise + Vector2(Input.get_axis("gauche", "droite"), Input.get_axis("reculer", "avancer")) * dt * .14).limit_length(.26); var iv: float = jeu.mains.ivresse; var amp := (.013 + .030 * iv) * (1. - .72 * serre); var m := vise + Vector2(sin(_t * 1.7) + .5 * sin(_t * 3.9 + 1.), cos(_t * 1.3) + .5 * sin(_t * 4.7)) * amp
	if e.n > 0 and _vol.is_empty() and _attend < 0. and a_moi():
		if Input.is_action_pressed("agir"): serre = minf(serre + dt * .9, 1.)
		elif serre > .02: demander("lancer", m + Vector2(randfn(0., 1.), randfn(0., 1.)) * lerpf(.022, .0045, serre)); serre = 0.; _attend = .75
	var cb := j.cam.global_basis; var pm := j.cam.global_position - cb.z * .42 + (monde(m.x, m.y) - j.cam.global_position).normalized() * .06 + cb.x * .035 - cb.y * .045; _main.visible = _vol.is_empty() and a_moi() and _attend < .2; _main.global_position = pm + cb.z * .10 * serre; _main.look_at(_main.global_position - (monde(m.x, m.y) - pm)); mire = m
	if Input.is_action_just_pressed("utiliser") or (not a_moi() and _vol.is_empty() and _attend < -.4): quitter()
var mire := Vector2.ZERO
func quitter() -> void: _main.visible = false; super(); jeu.joueur.lacet = PI; jeu.joueur.tangage = -.1
func _process(dt: float) -> void:
	if _vol.is_empty(): return
	_vol.t += dt / .30; var u: float = minf(_vol.t, 1.); var a: Vector3 = _vol.a; var d := _dards[_vol.k]; var q := (_vol.de as Vector3).lerp(a, u) + Vector3(0, u * (1. - u) * .5, 0); var s: Vector3 = (a - _vol.de) + Vector3(0, (1. - 2. * u) * .5, 0); d.global_position = q; d.look_at(q - s.normalized()); d.rotate_object_local(Vector3.RIGHT, _vol.x)
	if u >= 1.: Son.bruit("flechette", a, .8); if _vol.s >= 40: Son.bruit("bravo", a, .5)
	if u >= 1.: _vol = {}
func recu(_a: Dictionary) -> void: if e.l.is_empty(): for d in _dards: d.visible = false
func panneau() -> Dictionary:
	if e.l.is_empty(): return {}
	var l := []; for i in e.l.size(): l.append([Table.nom_de(e.l[i]) if e.l.size() > 1 else "Reste", str(e.s[i]), i == e.t and not e.fini])
	return {"titre": titre(), "lignes": l, "txt": e.txt, "bas": ("Maintiens %s pour stabiliser, relâche pour lancer   (%d)" % [Manette.mot(Jeu.touche("agir")), e.n]) if actif else ""}
