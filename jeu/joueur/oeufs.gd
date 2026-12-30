class_name Oeufs extends Node3D
## Des oeufs et des tomates, a jeter sur qui on veut : a pied, du siege passager, d'une moto. Le projectile part chez tout le monde ; chacun voit ou il s'ecrase.
const GRAV := 9.8; const VIF := 21.; const GENRES := {"oeufs": ["un œuf", "Œufs"], "tomates": ["une tomate", "Tomates"]}
var jeu: Jeu; var genre := "oeufs"; var sorti := false; var _vol: Array = []; var _att := 0.; var _main: Node3D = null; var _taches: Array = []; var _ecran: Array = []; var _yeux: Array[ColorRect] = []
func _init(j: Jeu) -> void: jeu = j; name = "Oeufs"
static func stock(g: String) -> int: return int(Carnet.d.get(g, 6 if g == "oeufs" else 0))
static func ajouter(g: String, n: int) -> void: Carnet.d[g] = clampi(stock(g) + n, 0, 99); Carnet.ecrire()
func en_main() -> bool: return sorti and stock(genre) > 0
func peut() -> bool: var j := jeu.joueur; return j.p.chute == null and jeu.mode == null and jeu.a_table == null and jeu.mains.arme == null and jeu.mains.verre == null
func sortir() -> void:   # la touche pour poser ce qu'on tient, les mains vides : les oeufs, les tomates, plus rien
	if not peut(): return
	var l := GENRES.keys().filter(func(g: String) -> bool: return stock(g) > 0)
	if l.is_empty(): return
	if not sorti: sorti = true; genre = l[0]
	else: var i := l.find(genre) + 1; sorti = i < l.size(); genre = l[i] if sorti else genre
	Son.bruit("effleure", jeu.joueur.global_position + Vector3.UP, .6); _montrer()
func _montrer() -> void:
	jeu.mains.oeuf = en_main()
	if is_instance_valid(_main): _main.queue_free()   # il part aussi avec le personnage, quand on change de tenue
	_main = null
	if not en_main() or jeu.joueur == null: return
	var p := jeu.joueur.p; _main = BoneAttachment3D.new(); p.sk.add_child(_main); (_main as BoneAttachment3D).bone_name = "mainD"; var o := modele(genre); o.scale = Vector3.ONE / p.ech; o.position = jeu.mains._prise("D", false); _main.add_child(o)
static func modele(g: String) -> Node3D:
	var n := Node3D.new()
	if g == "oeufs": n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, -.030], [.013, -.028], [.021, -.018], [.0245, -.004], [.0235, .010], [.018, .024], [.009, .033], [0, .036]]), 18), Objets.matiere("vivant", {"teinte": Color("c08a5c"), "rug": .5}))); n.scale = Vector3.ONE * 1.25; return n
	n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, -.027], [.018, -.026], [.032, -.014], [.036, .002], [.031, .017], [.016, .026], [.006, .022], [0, .021]]), 20), Objets.matiere("vivant", {"teinte": Color("c9281a"), "rug": .22}))); var q := Objets.piece(Objets.tourner(Objets.V([[.020, .022], [.008, .027], [.003, .040], [0, .040]]), 5), Objets.matiere("vivant", {"teinte": Color("4d7a2c"), "rug": .7})); n.add_child(q); n.scale = Vector3.ONE * 1.2; return n
func lancer() -> void:
	var j := jeu.joueur; if _att > 0. or not en_main() or not peut(): return
	_att = .42; ajouter(genre, -1); jeu.mains.lance = 0.; var c := jeu.armes._vise_point(j); var o := j.p.monde(j.p.P[j.p.N.poitrine]) + Vector3(0, .22, 0); var d := c - o; var l := d.length(); d = d / maxf(l, .1); o += d * (j.epais + .25); var t := minf(l / VIF, 1.6); var v := d * VIF + Vector3(0, .5 * GRAV * t, 0)
	if j.monture != null: v += j.monture.vitesse
	jet.rpc(Voyage.carte(o), v, genre, j.monture.n if j.monture != null else -1)
	if is_instance_valid(_main): _main.visible = false
@rpc("any_peer", "call_local", "reliable") func jet(o: Vector3, v: Vector3, g: String, eng: int) -> void:
	var id := multiplayer.get_remote_sender_id(); id = Reseau.moi() if id == 0 else id; if not o.is_finite() or not v.is_finite() or v.length() > 90. or not GENRES.has(g) or _vol.size() > 40: return
	var n := modele(g); add_child(n); n.global_position = Voyage.ici(o); if id != Reseau.moi() and jeu.qui(id) != null: jeu.qui(id).p.gesticuler(6)
	_vol.append({"n": n, "o": o, "v": v, "g": g, "id": id, "eng": eng, "t": 0.}); Son.bruit("lance", Voyage.ici(o), .7)
func _physics_process(dt: float) -> void:
	_att -= dt; if is_instance_valid(_main) and _att < .06 and not _main.visible: _montrer()
	if sorti and (not peut() or not en_main()): sorti = false; _montrer()
	var es := get_world_3d().direct_space_state
	for x: Dictionary in _vol:
		x.t += dt; var a := Voyage.ici(x.o); x.v.y -= GRAV * dt; var b: Vector3 = a + x.v * dt; var l := a.distance_to(b); var d := (b - a) / maxf(l, .001); var qui: Marcheur = jeu.qui(x.id); var h := PhysicsRayQueryParameters3D.create(a, b, 1 | 4); if x.eng >= 0 and x.eng < jeu.garage.engins.size() and x.t < .5: h.exclude = [jeu.garage.engins[x.eng].get_rid()]
		var r := es.intersect_ray(h); var m: float = l if r.is_empty() else a.distance_to(r.position); var g_: Marcheur = null
		for g: Marcheur in jeu.gens: if g != qui and g.p.visible: var k := Armes._touche_corps(g, a, d); if k >= 0. and k <= m + .05: m = k; g_ = g
		x.o = Voyage.carte(b); x.n.global_position = b; x.n.rotation += Vector3(9., 3., 5.) * dt
		if g_ != null: _sur(g_, x, a + d * m, d); x.t = 99.
		elif not r.is_empty(): _ecrase(x, r.position, r.normal, r.collider); x.t = 99.
		if x.t > 6.: x.n.queue_free()
	_vol = _vol.filter(func(x: Dictionary) -> bool: return x.t <= 6.)
func _bruit(o: Vector3) -> void: Son.bruit("flac", o, 1.)
func _eclats(o: Vector3, n: Vector3, g: String) -> void: for i in 5: jeu.fumee.souffler(o, n * randf_range(.4, 1.4) + Vector3(randf() - .5, randf() * .6, randf() - .5), .018, .45, .35)
static var _tri := {}
static func _grille(f: Callable) -> ArrayMesh:   # un carre de tissu que f pose sur la forme
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); const N := 10
	for y in N + 1:
		for x in N + 1: var u := Vector2(x, y) / N * 2.3 - Vector2(1.15, 1.15); s.set_uv(u); s.add_vertex(f.call(u))
	for y in N:
		for x in N: var o := y * (N + 1) + x; for k: int in [o, o + N + 1, o + 1, o + 1, o + N + 1, o + N + 2]: s.add_index(k)
	s.generate_normals(); return s.commit()
func _coller(pere: Node3D, t: Transform3D, g: String, dur: float, r: float, forme: Callable, coule := 0.) -> void:   # r : rayon de la flaque
	var m := Objets.matiere("eclabousse").duplicate() as ShaderMaterial; m.set_shader_parameter("graine", randf() * 40.); m.set_shader_parameter("genre_o", 0. if g == "oeufs" else 1.); m.render_priority = 2; var n := Objets.piece(_grille(forme), m); pere.add_child(n); n.global_transform = t; n.scale = Vector3.ONE * r; _taches.append([n, dur, m, 0., coule, 0.])
	if _taches.size() > 60: var v: Array = _taches.pop_front(); if is_instance_valid(v[0]): v[0].queue_free()
static func plat(u: Vector2) -> Vector3: return Vector3(u.x, u.y, 0)
static func rond(u: Vector2) -> Vector3: return Vector3(u.x, u.y, -.42 * u.length_squared())
func _carrosserie(v: Vehicule, o: Vector3, d: Vector3, g: String) -> void:   # la flaque epouse la tole : chaque point de la grille descend dessus
	if not _tri.has(v.genre): _tri[v.genre] = (v.infos.m.caisse as Mesh).generate_triangle_mesh()
	var tm: TriangleMesh = _tri[v.genre]; var inv := v.vue.affine_inverse(); var a := inv * (o - d * .6); var dl := (inv.basis * d).normalized(); var h := tm.intersect_ray(a, dl)
	if h.is_empty(): return
	var n: Vector3 = h.normal; n = n if n.dot(dl) < 0. else -n; n = (n - dl * .4).normalized(); var b := _face(n); var c: Vector3 = h.position; var r := randf_range(.17, .23)
	_coller(v.corps, v.vue * Transform3D(b, c), g, 90., r, func(u: Vector2) -> Vector3:
		var q := c + b * Vector3(u.x * r, u.y * r, .22); var k := tm.intersect_ray(q, -n); var z := clampf((q - (k.position as Vector3)).dot(n), 0., .5) if not k.is_empty() else .30; return Vector3(u.x, u.y, (.22 - z + .007) / r), .5 * (1. - absf(n.y)))
static func _face(n: Vector3) -> Basis: var z := n.normalized(); var x := Vector3.UP.cross(z) if absf(z.y) < .95 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU); x = (x - z * x.dot(z)).normalized(); return Basis(x, z.cross(x), z)
func _ecrase(x: Dictionary, o: Vector3, n: Vector3, c: Object) -> void:
	_bruit(o); _eclats(o, n, x.g); var t := Transform3D(_face(n), o + n * .008)
	if c is Vehicule: _carrosserie(c, o, (x.v as Vector3).normalized(), x.g); if (c as Vehicule) == jeu.joueur.monture and jeu.joueur.place == 0 and x.id != Reseau.moi(): Reseau.ici.dit.emit("%s vient de repeindre ta carrosserie." % Reseau.nom(x.id)); return
	if c is Vehicule: return
	if c is RigidBody3D: _coller(c as Node3D, t, x.g, 30., .16, rond); (c as RigidBody3D).apply_central_impulse(x.v * .05); return
	_coller(jeu.decor.monde, t, x.g, 70., randf_range(.17, .25), plat, .55 * (1. - absf(n.y)))
func _sur(g: Marcheur, x: Dictionary, o: Vector3, d: Vector3) -> void:   # en pleine figure
	_bruit(o); _eclats(o, -d, x.g); var tete := o.y > g.p.monde(g.p.P[g.p.N.tete]).y - .12 * g.p.ech; var a := BoneAttachment3D.new(); g.p.sk.add_child(a); a.bone_name = "tete" if tete else "poitrine"; _coller(a, Transform3D(_face(-d), o - d * .035), x.g, 25., .15 * g.p.ech, rond, .5); _taches[-1][0] = a
	g.p.bousculer(d * 2.2); g.p.tete_y.v += 5. * signf(d.dot(g.p.global_basis.x) + .001); jeu.emotion("rire", o, g); var qui: Marcheur = jeu.qui(x.id)
	if g == jeu.joueur:
		Manette.vibre(.4, .7, .2); g.p.gesticuler(22); jeu.joueur.secousse = maxf(jeu.joueur.secousse, .4); if tete: _ecran.append({"t": 0., "g": x.g, "q": Vector2(randf_range(.32, .68), randf_range(.28, .5)), "k": randi() % 100})
	elif g is Pote and Reseau.maitre() and qui != null: (g as Pote).vexe(qui, "gifle"); g.p.gesticuler(22)
	elif g is Passant: g.p.gesticuler([8, 9, 4].pick_random()); Son.bruit("voix_" + g.p.espece, g.p.levres(), .9)
	if Reseau.maitre() and x.id > 0: jeu.defis.compte(x.id, "oeufs")
func _process(dt: float) -> void:
	for t: Array in _taches:
		t[1] -= dt; t[5] += dt; if t[1] <= 0. and is_instance_valid(t[0]): t[0].queue_free()
		if t[4] > 0. and t[5] < 9.: t[2].set_shader_parameter("coule", float(t[4]) * (1. - exp(-t[5] * .5)))
		if t[1] < 2.: t[2].set_shader_parameter("vie", maxf(t[1] * .5, 0.))
	_taches = _taches.filter(func(t: Array) -> bool: return t[1] > 0. and is_instance_valid(t[0]))
	for x: Dictionary in _ecran: x.t += dt
	_ecran = _ecran.filter(func(x: Dictionary) -> bool: return x.t < 6.)

# ------------------------------------------------------------------ dans les yeux
func dessiner(h: Hud, e: float) -> void:
	for i in mini(_ecran.size(), 4):
		var x: Dictionary = _ecran[_ecran.size() - 1 - i]; var t: float = x.t
		if _yeux.size() <= i: var c := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://menu/eclabousse.gdshader"); c.material = m; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(c); h.move_child(c, 0); _yeux.append(c)
		var c: ColorRect = _yeux[i]; c.visible = true; c.size = Vector2.ONE * 900. * e; c.position = (x.q as Vector2) * h.bulle.size - c.size * .5 + Vector2(0, (1. - exp(-t * .3)) * 260. * e); var m: ShaderMaterial = c.material
		for k: Array in [["graine", float(x.k)], ["genre_o", 0. if x.g == "oeufs" else 1.], ["coule", (1. - exp(-t * .55)) * .75], ["vie", clampf((6. - t) * .8, 0., 1.)], ["taille", 1. - exp(-t * 24.)]]: m.set_shader_parameter(k[0], k[1])
	for i in range(_ecran.size(), _yeux.size()): _yeux[i].visible = false
	if sorti and en_main() and jeu.mode == null: h.signe(Vector2(34 * e, h.bulle.size.y - (330 if jeu.joueur.monture != null else 90) * e), Jeu.touche("agir"), "Lancer %s (%d)" % [GENRES[genre][0], stock(genre)], e * .86, 1.)
