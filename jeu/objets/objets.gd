class_name Objets
## Petits objets tenus en main ou qui roulent : formes tournees, sans fichier externe.
static var _mat := {}
static func matiere(nom: String, reglages := {}) -> ShaderMaterial:
	var cle := nom + str(reglages)
	if _mat.has(cle): return _mat[cle]
	var m := ShaderMaterial.new(); m.shader = load("res://objets/%s.gdshader" % nom); Decor.reflets(m); m.set_shader_parameter("fil", Textures.lire("fil"))
	for i in 3: m.set_shader_parameter("so%d" % i, Textures.lire("sonde%d" % i))
	for k: String in reglages: m.set_shader_parameter(k, reglages[k])
	_mat[cle] = m; return m

static func tourner(profil: Array, n := 28, couleur := Color.WHITE) -> ArrayMesh:   # profil : [rayon, hauteur] de bas en haut ; une cassure = point double
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var k := profil.size()
	for j in k:
		var a: Vector2 = profil[maxi(j - 1, 0)]; var b: Vector2 = profil[mini(j + 1, k - 1)]
		if j > 0 and (profil[j - 1] as Vector2).is_equal_approx(profil[j]): a = profil[j]
		if j < k - 1 and (profil[j + 1] as Vector2).is_equal_approx(profil[j]): b = profil[j]
		var t := (b - a).normalized()
		for i in n + 1: var w := TAU * i / n; var q: Vector2 = profil[j]; s.set_color(couleur); s.set_normal(Vector3(cos(w) * t.y, -t.x, sin(w) * t.y)); s.add_vertex(Vector3(cos(w) * q.x, q.y, sin(w) * q.x))
	for j in k - 1:
		for i in n: var o := j * (n + 1) + i; var u := o + n + 1; s.add_index(o); s.add_index(o + 1); s.add_index(u); s.add_index(o + 1); s.add_index(u + 1); s.add_index(u)
	return s.commit()

static func piece(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return i
static func V(a: Array) -> Array: return a.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))

static func biere() -> Node3D:   # origine au milieu du verre
	var n := Node3D.new(); var vm := piece(tourner(V([[0, -.075], [.027, -.075], [.030, -.072], [.031, -.055], [.036, .02], [.0385, .055], [.037, .082], [.0355, .082], [.0365, .055], [.034, .02], [.0288, -.055], [0, -.058]])), matiere("verre")); vm.name = "verre"
	var li := piece(tourner(V([[0, 0], [.0285, 0], [.0338, .072], [.0362, .108], [.0362, .108], [0, .108]])), matiere("vivant", {"teinte": Color("e39a1c"), "rug": .12, "emission": .35})); li.name = "liquide"; li.position.y = -.0565; var mo := piece(tourner(V([[0, 0], [.0360, 0], [.0366, .013], [.032, .020], [.018, .024], [0, .025]])), matiere("vivant", {"teinte": Color("fbf1dc"), "rug": .9})); mo.name = "mousse"; mo.position.y = .0515; n.add_child(li); n.add_child(mo); n.add_child(vm); return n

static func mojito() -> Node3D:   # verre haut, glace, menthe, paille
	var n := Node3D.new(); var vm := piece(tourner(V([[0, -.080], [.029, -.080], [.0315, -.077], [.0325, -.060], [.0350, .078], [.0342, .080], [.0334, .078], [.0308, -.060], [0, -.064]])), matiere("verre")); vm.name = "verre"
	var li := piece(tourner(V([[0, 0], [.0306, 0], [.0326, .108], [.0326, .108], [0, .108]])), matiere("vivant", {"teinte": Color("b9c77a"), "rug": .10, "emission": .22})); li.name = "liquide"; li.position.y = -.0615
	for i in 4: var b := BoxMesh.new(); b.size = Vector3.ONE * .017; var g := piece(b, matiere("vivant", {"teinte": Color("dfe9e4"), "rug": .08, "emission": .10})); g.position = Vector3(cos(i * 2.1) * .014, .040 + i * .004, sin(i * 2.1) * .014); g.rotation = Vector3(i, i * 1.7, i * .6); n.add_child(g)
	for i in 6: var q := SphereMesh.new(); q.radius = .013; q.height = .005; q.radial_segments = 10; q.rings = 4; var f := piece(q, matiere("vivant", {"teinte": Color("3f7a2c"), "rug": .55})); f.position = Vector3(cos(i * 1.1) * .013 - .010, .075 + .006 * (i % 3), sin(i * 1.1) * .013); f.rotation = Vector3(.7 * cos(i * 1.1), i * 1.1, .8); f.scale = Vector3(1, 1, .62); n.add_child(f)
	var pa := piece(tourner(V([[.0026, -.065], [.0026, .125], [.0020, .125]]), 10), matiere("vivant", {"teinte": Color("c33a2c"), "rug": .5})); pa.position = Vector3(.012, 0, .006); pa.rotation.z = -.16; n.add_child(pa)
	n.add_child(li); n.add_child(vm); return n

static func enceinte() -> Node3D:   # un boudin de tissu, deux membranes, une poignee
	var n := Node3D.new(); var c := Node3D.new(); c.rotation.z = PI / 2; c.position.y = .078; n.add_child(c); c.add_child(piece(tourner(V([[.060, -.150], [.070, -.146], [.0735, -.136], [.0735, .136], [.070, .146], [.060, .150]]), 40), matiere("vivant", {"teinte": Color("a8442e"), "rug": .95})))
	for s: float in [-1., 1.]:
		var a := Node3D.new(); a.position.y = s * .149; a.rotation.x = 0. if s > 0. else PI; c.add_child(a); a.add_child(piece(tourner(V([[.0605, -.002], [.0615, .003], [.058, .005], [.054, .001]]), 40), matiere("vivant", {"teinte": Color("c9a04a"), "rug": .25, "metal": 1.}))); var m := piece(tourner(V([[.054, .0], [.049, .004], [.045, .0], [.018, -.012], [.017, -.008], [.010, -.003], [0, -.002]]), 40), matiere("vivant", {"teinte": Color("1b1917"), "rug": .5})); m.name = "membrane"; a.add_child(m)
	for x: float in [-.10, .10]: var p := piece(tourner(V([[0, -.004], [.012, -.004], [.014, 0], [.012, .010]]), 14), matiere("vivant", {"teinte": Color("1b1917"), "rug": .8})); p.position = Vector3(x, .003, 0); n.add_child(p)
	var t := TorusMesh.new(); t.inner_radius = .066; t.outer_radius = .076; t.rings = 26; t.ring_segments = 8; var po := piece(t, matiere("vivant", {"teinte": Color("2a201b"), "rug": .7})); po.position = Vector3(0, .150, 0); po.rotation.x = PI / 2; po.scale = Vector3(1.35, 1., .42); n.add_child(po)
	var l := piece(SphereMesh.new(), matiere("vivant", {"teinte": Color("7fe0b0"), "emission": 2.2})); (l.mesh as SphereMesh).radius = .003; (l.mesh as SphereMesh).height = .006; l.position = Vector3(0, .088, .0728); l.name = "led"; n.add_child(l); return n

static func cigarette() -> Node3D:   # vers +y : le bout allume
	var n := Node3D.new(); n.add_child(piece(tourner(V([[0, -.056], [.0050, -.056], [.0053, -.054], [.0053, -.022], [0, -.022]]), 12), matiere("vivant", {"teinte": Color("c98a4a"), "rug": .8}))); n.add_child(piece(tourner(V([[.0052, -.022], [.0052, .046]]), 12), matiere("vivant", {"teinte": Color("f2eee4"), "rug": .85}))); var b := piece(tourner(V([[.0053, .046], [.0049, .053], [0, .0555]]), 12), matiere("vivant", {"teinte": Color("ff5a1e"), "rug": .9, "emission": 2.})); b.name = "braise"; n.add_child(b); return n

static func cigare() -> Node3D:
	var n := Node3D.new(); n.add_child(piece(tourner(V([[0, -.082], [.0075, -.081], [.0118, -.072], [.0130, -.02], [.0128, .066]]), 16), matiere("vivant", {"teinte": Color("5e3a22"), "rug": .7}))); n.add_child(piece(tourner(V([[.0133, -.050], [.0134, -.030]]), 16), matiere("vivant", {"teinte": Color("c8a03c"), "rug": .3, "metal": 1.}))); var b := piece(tourner(V([[.0128, .066], [.0120, .076], [0, .080]]), 16), matiere("vivant", {"teinte": Color("d8d0c6"), "rug": .95, "emission": .15})); b.name = "braise"; n.add_child(b); return n

static func queue() -> Node3D:   # la pointe est a l'origine, le talon vers -y
	var n := Node3D.new(); n.add_child(piece(tourner(V([[.0145, -1.42], [.0145, -1.40], [.0138, -1.1], [.0105, -.62]]), 16), matiere("vivant", {"teinte": Color("2a1712"), "rug": .22}))); n.add_child(piece(tourner(V([[.0105, -.62], [.0062, -.03]]), 16), matiere("vivant", {"teinte": Color("d9b27c"), "rug": .28}))); n.add_child(piece(tourner(V([[.0063, -.03], [.0062, -.008], [.0062, -.008], [.0058, -.001], [0, 0]]), 16), matiere("vivant", {"teinte": Color("ece4d2"), "rug": .5}))); return n

static func ballon(r: float, masse: float, plage: bool) -> RigidBody3D:
	var b := RigidBody3D.new(); b.mass = masse; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4 | 8; b.continuous_cd = true; var f := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = r; f.shape = s; b.add_child(f); var pm := PhysicsMaterial.new(); pm.bounce = .72; pm.friction = .7; b.physics_material_override = pm; b.linear_damp = .5 if plage else .18; b.angular_damp = .5; var m := SphereMesh.new(); m.radius = r; m.height = r * 2; m.radial_segments = 40; m.rings = 20; b.add_child(piece(m, matiere("vivant", {"motif_type": 2, "rug": .35}))); return b
