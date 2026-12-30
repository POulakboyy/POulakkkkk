class_name Acrobaties extends Node3D
## Le terrain de jeu des engins : un tremplin et ses marques sur la piste de l'aerodrome, un bowling geant au bout, un tremplin face a la mer. Tout est en coordonnees de la carte ; le noeud est pose dans le monde, qui glisse.
const PISTE := Vector3(-90., -50.366, 1392.); const QUILLES := Vector3(236., -50.366, 1392.); const MER := Vector3(-1712., -68.3, -160.); const L := 14.; const H := 2.5; const W := 6.4
var jeu: Jeu; var quilles: Array[RigidBody3D] = []; var _depart: Array[Vector3] = []; var _compte := -1.; var _releve := -1.; var sauts := {}; var _fanions := {}; var _libres := false; var _lance := 0.
func _init(j: Jeu) -> void: jeu = j; name = "Acrobaties"
func _ready() -> void:
	_tremplin(PISTE, PI / 2., "Aïe"); _marques(); _bowling()
	await get_tree().physics_frame; await get_tree().physics_frame; var y := jeu.voyage.monde.hauteur(Voyage.ici(MER)); _tremplin(Vector3(MER.x, y + Voyage.r.y if y > -INF else MER.y, MER.z), -PI / 2., "Bonne baignade")
static func _pente(u: float) -> float: return H * pow(u, 1.55)
func _tremplin(o: Vector3, cap: float, mot: String) -> void:   # des planches clouees sur des chevrons, un bord raye ; origine au pied, on roule vers +z
	var n := StaticBody3D.new(); n.position = o; n.rotation.y = cap; add_child(n); var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = int(o.x); var dur := PackedVector3Array(); const N := 46
	var q4 := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, co: Color) -> void:
		var nn := (c - a).cross(b - a).normalized(); for v: Vector3 in [a, b, c, a, c, d]: s.set_normal(nn); s.set_color(co); s.add_vertex(v)
	for i in N:   # une planche a la fois : sa couleur, son petit jeu, ses bouts inegaux
		var a := float(i) / N; var b := (i + 1.) / N; var g := r.randf_range(.72, 1.08); var co := Color(.62 * g, .43 * g, .26 * g); if i > N - 4: co = Color(.80, .13, .09) if i % 2 == 0 else Color(.93, .89, .80)
		var h := r.randf_range(0., .012); var A := Vector3(-W * .5 - r.randf_range(0., .10), _pente(a) + .045 + h, a * L + .012); var B := Vector3(W * .5 + r.randf_range(0., .10), A.y, A.z); var C := Vector3(B.x, _pente(b) + .045 + h, b * L - .012); var D := Vector3(A.x, C.y, C.z); q4.call(A, D, C, B, co)
		var bas := Vector3(0, -.05, 0); q4.call(A, B, B + bas, A + bas, co.darkened(.45)); q4.call(D + bas, C + bas, C, D, co.darkened(.45)); q4.call(D, A, A + bas, D + bas, co.darkened(.3)); q4.call(B, C, C + bas, B + bas, co.darkened(.3)); q4.call(A + bas, B + bas, C + bas, D + bas, co.darkened(.6))
	var poutre := func(a: Vector3, b: Vector3, l: float, co: Color) -> void:   # une piece de bois carree d'un point a l'autre
		var ax := (b - a).normalized(); var u := ax.cross(Vector3.RIGHT if absf(ax.x) < .9 else Vector3.UP).normalized() * l; var v := ax.cross(u).normalized() * l; var P := [u + v, u - v, -u - v, -u + v]
		for k in 4: q4.call(a + P[k], b + P[k], b + P[(k + 1) % 4], a + P[(k + 1) % 4], co.darkened(.1 * (k % 3)))
		q4.call(b + P[0], b + P[3], b + P[2], b + P[1], co)
	for x: float in [-W * .5 + .25, 0., W * .5 - .25]:
		for i in 7: var a := i / 7.; var b := (i + 1) / 7.; poutre.call(Vector3(x, _pente(a) - .05, a * L), Vector3(x, _pente(b) - .05, b * L), .055, Color(.46, .31, .18))
		for i in range(2, 8): var u := i / 7.; var z := u * L - .1; poutre.call(Vector3(x, -.3, z), Vector3(x, _pente(z / L) - .05, z), .06, Color(.42, .28, .17)); if i > 2: poutre.call(Vector3(x, 0., z - L / 7.), Vector3(x, _pente(z / L) - .15, z), .035, Color(.50, .35, .21))
	for y: float in [.7, 1.7]: poutre.call(Vector3(-W * .5 + .2, y, L - .1), Vector3(W * .5 - .2, y, L - .1), .05, Color(.50, .35, .21))
	n.add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .9})))
	for i in 12:
		var a := i / 12.; var b := (i + 1) / 12.; var A := Vector3(-W * .5, _pente(a) + .045, a * L); var B := A * Vector3(-1, 1, 1); var D := Vector3(-W * .5, _pente(b) + .045, b * L); var C := D * Vector3(-1, 1, 1); dur.append_array(PackedVector3Array([A, C, B, A, D, C]))
		for x: float in [-1., 1.]: var p := Vector3(x * W * .5, 0, a * L); var q := Vector3(x * W * .5, 0, b * L); var p2 := Vector3(p.x, _pente(a) + .045, p.z); var q2 := Vector3(q.x, _pente(b) + .045, q.z); dur.append_array(PackedVector3Array([p, p2, q2, p, q2, q]))
	var h2 := _pente(1.) + .045; dur.append_array(PackedVector3Array([Vector3(-W * .5, 0, L), Vector3(-W * .5, h2, L), Vector3(W * .5, h2, L), Vector3(-W * .5, 0, L), Vector3(W * .5, h2, L), Vector3(W * .5, 0, L)]))
	var fo := ConcavePolygonShape3D.new(); fo.set_faces(dur); fo.backface_collision = true; var cs := CollisionShape3D.new(); cs.shape = fo; n.add_child(cs)
	var t := _ecrit(mot, .62, Color(.66, .12, .08)); t.position = Vector3(0, 1.2, L + .04); t.rotation.y = 0.; n.add_child(t)
func _ecrit(t: String, h: float, c: Color) -> Label3D: var l := Label3D.new(); l.font = Platine.police("main-pinceau"); l.text = t; l.font_size = 128; l.pixel_size = h / 128.; l.modulate = c; l.outline_size = 0; l.shaded = false; l.double_sided = false; l.visibility_range_end = 260.; return l
func _marques() -> void:   # la longueur du saut, peinte sur la piste
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var x0 := PISTE.x + L
	for d in range(10, 101, 10):
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: s.set_normal(Vector3.UP); s.set_color(Color("e9e2d0") if d % 50 != 0 else Color("d23a22")); s.add_vertex(Vector3(x0 + d - .12 + q.x * .24, PISTE.y + .03, PISTE.z - 5. + q.y * 10.))
		var t := _ecrit("%d" % d, 2.2, Color("e9e2d0") if d % 50 != 0 else Color("e2553a")); t.basis = Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, -PI / 2); t.position = Vector3(x0 + d + 1.4, PISTE.y + .035, PISTE.z + 6.6); add_child(t)
	var m := Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .8})); m.visibility_range_end = 420.; add_child(m)

# ------------------------------------------------------------------ les records de saut : un fanion plante la ou l'on est retombe
func atterri(de: Vector3, o: Vector3, d: float) -> void:
	if absf(de.z - PISTE.z) > 9. or absf(de.x - PISTE.x - L) > 14. or o.x < de.x: return
	d = o.x - PISTE.x - L; if d < 5. or d <= float((sauts.get(Reseau.moi(), [0.]) as Array)[0]): return
	saut.rpc(d, o.z)
@rpc("any_peer", "call_local", "reliable") func saut(d: float, z: float) -> void:
	var id := multiplayer.get_remote_sender_id(); id = Reseau.moi() if id == 0 else id; if not is_finite(d) or not is_finite(z) or d < 0. or d > 300.: return
	var m := 0.; for k: int in sauts: m = maxf(m, sauts[k][0])
	sauts[id] = [d, clampf(z, PISTE.z - 16., PISTE.z + 16.)]; _planter(id); if id == Reseau.moi() and d > float(Carnet.d.get("record_saut", 0.)): Carnet.d.record_saut = d; Carnet.ecrire()
	Reseau.ici.dit.emit("%s, %s m au tremplin.%s" % ["Toi" if id == Reseau.moi() else Reseau.nom(id), String.num(d, 1).replace(".", ","), " C'est le saut à battre." if d > m and not Reseau.seul() else ""])
func _planter(id: int) -> void:
	if _fanions.has(id): _fanions[id].queue_free()
	var n := Node3D.new(); n.position = Vector3(PISTE.x + L + sauts[id][0], PISTE.y, PISTE.z + 9.5); add_child(n); _fanions[id] = n; n.add_child(Objets.piece(Objets.tourner(Objets.V([[.03, 0], [.022, 2.5], [0, 2.52]]), 10), Objets.matiere("vivant", {"teinte": Color("d8cdb4"), "rug": .5})))
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); for v: Vector3 in [Vector3(0, 2.45, .02), Vector3(0, 1.75, .02), Vector3(1.2, 2.10, .02), Vector3(0, 2.45, .02), Vector3(1.2, 2.10, .02), Vector3(0, 1.75, .02)]: s.set_normal(Vector3(0, .5, .8)); s.set_color(Hud.BANDES[absi(id) % 6].lightened(.12)); s.add_vertex(v)
	n.add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .85}))); var t := _ecrit("%s\n%s m" % [Reseau.nom(id), String.num(sauts[id][0], 1).replace(".", ",")], .34, Color("f4ead2")); t.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; t.position.y = 3.; t.outline_size = 22; t.outline_modulate = Color(.12, .06, .04, .8); n.add_child(t); n.rotation.y = -PI / 2
func oublier() -> void:
	for id: int in _fanions: _fanions[id].queue_free()
	_fanions = {}; sauts = {}

# ------------------------------------------------------------------ le bowling
func _bowling() -> void:
	var blanc := Objets.tourner(Objets.V([[0, 0], [.24, 0], [.27, .03], [.37, .30], [.45, .62], [.455, .78], [.40, 1.05], [.29, 1.32], [.205, 1.52], [.20, 1.62], [.245, 1.78], [.275, 1.92], [.255, 2.06], [.17, 2.17], [0, 2.21]]), 24); var bande := Objets.tourner(Objets.V([[.242, 1.44], [.212, 1.52]]), 24); var bande2 := Objets.tourner(Objets.V([[.206, 1.60], [.232, 1.71]]), 24); var mb := Objets.matiere("vivant", {"teinte": Color("f3ecdc"), "rug": .28}); var mr := Objets.matiere("vivant", {"teinte": Color("c3261a"), "rug": .3}); var fo := CylinderShape3D.new(); fo.radius = .40; fo.height = 2.2
	for r in 4: for k in r + 1:
		var q := RigidBody3D.new(); q.mass = 16.; q.collision_layer = 4; q.collision_mask = 1 | 4; q.freeze = true; q.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; q.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; q.center_of_mass = Vector3(0, -.28, 0); q.angular_damp = .5; q.linear_damp = .12; var pm := PhysicsMaterial.new(); pm.friction = .5; pm.bounce = .25; q.physics_material_override = pm
		var c := CollisionShape3D.new(); c.shape = fo; q.add_child(c); for m: Array in [[blanc, mb], [bande, mr], [bande2, mr]]: var p := Objets.piece(m[0], m[1]); p.position.y = -1.1; p.visibility_range_end = 700.; q.add_child(p)
		q.position = QUILLES + Vector3(r * 1.55, 1.105, (k - r * .5) * 1.75); _depart.append(q.position); add_child(q); quilles.append(q); q.contact_monitor = true; q.max_contacts_reported = 2; q.body_entered.connect(func(_x: Node) -> void: if not q.freeze and q.linear_velocity.length() > 1.: Son.bruit("boule", q.global_position, clampf(q.linear_velocity.length() / 9., .2, 1.)))
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)   # les fleches de la piste de bowling
	for k in range(-3, 4): var o := Vector3(QUILLES.x - 34. + absf(k) * -1.6, PISTE.y + .03, PISTE.z + k * 1.5); for v: Vector3 in [Vector3(1.6, 0, 0), Vector3(-.4, 0, .4), Vector3(-.4, 0, -.4)]: s.set_normal(Vector3.UP); s.set_color(Color("c9772c")); s.add_vertex(o + v)
	for z: float in [-6.2, 6.2]: for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: s.set_normal(Vector3.UP); s.set_color(Color("c9772c")); s.add_vertex(Vector3(QUILLES.x - 60. + v.x * 68., PISTE.y + .03, PISTE.z + z - .1 + v.y * .2))
	add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .5})))
func tombees() -> int:
	var n := 0
	for i in quilles.size(): n += int(quilles[i].basis.y.y < .75 or quilles[i].position.distance_to(_depart[i]) > 1.2)
	return n
func _physics_process(dt: float) -> void:
	var o := Voyage.ici(QUILLES); var pres := false; var moi := jeu.joueur.monture if jeu.joueur != null and jeu.joueur.place == 0 else null
	for v in jeu.garage.engins: if v.actif and v.global_position.distance_squared_to(o) < 3600. and v.vitesse.length() > 2.: pres = true
	if pres != _libres and (pres or _releve < 0. and _compte < 0. and quilles.all(func(q: RigidBody3D) -> bool: return q.linear_velocity.length() < .05)): _libres = pres; for q in quilles: q.freeze = not pres; q.sleeping = pres
	if _releve >= 0.: _releve -= dt; if _releve < 0.: _relever()
	if _compte >= 0.:
		_compte -= dt
		if _compte < 0.: resultat.rpc(tombees())
	else:
		_lance = 3. if moi != null and moi.global_position.distance_squared_to(o) < 196. and moi.linear_velocity.length() > 1.5 else _lance - dt
		if _releve < 0. and (_lance > 0. or not pres and not _libres) and tombees() > 0:
			if _lance > 0.: _compte = 2.6   # c'est ma boule
			else: _releve = 6.
@rpc("any_peer", "call_local", "reliable") func resultat(n: int) -> void:
	var id := multiplayer.get_remote_sender_id(); id = Reseau.moi() if id == 0 else id; if n < 0 or n > 10: return
	_releve = 4.; _compte = -1.; var a_moi := id == Reseau.moi(); var o := Voyage.ici(QUILLES)
	if n == 10: Son.bruit("bravo", o, 1.); Son.bruit("fanfare", o, .7)
	Reseau.ici.dit.emit(("Abat ! Les dix d'un coup." if a_moi else "Abat de %s, les dix d'un coup." % Reseau.nom(id)) if n == 10 else "%s%s." % ["" if a_moi else Reseau.nom(id) + " : ", "Une seule quille" if n == 1 else "%d quilles" % n])
	if a_moi: jeu.figures.ajoute("quilles", 60. * n + (400. if n == 10 else 0.), "Abat" if n == 10 else "%d quilles" % n)
func _relever() -> void:
	for i in quilles.size(): var q := quilles[i]; q.freeze = true; q.linear_velocity = Vector3.ZERO; q.angular_velocity = Vector3.ZERO; q.transform = Transform3D(Basis(), _depart[i]); q.reset_physics_interpolation()
	_libres = false; Son.bruit("porte", Voyage.ici(QUILLES), .6)
