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

static func cigarette() -> Node3D:   # vers +y : le bout allume
	var n := Node3D.new(); n.add_child(piece(tourner(V([[0, -.042], [.0040, -.042], [.0040, -.016], [.0040, -.016], [0, -.016]]), 12), matiere("vivant", {"teinte": Color("c98a4a"), "rug": .8}))); n.add_child(piece(tourner(V([[.0039, -.016], [.0039, .036]]), 12), matiere("vivant", {"teinte": Color("f2eee4"), "rug": .85}))); var b := piece(tourner(V([[.0040, .036], [.0037, .041], [0, .0425]]), 12), matiere("vivant", {"teinte": Color("ff5a1e"), "rug": .9, "emission": 2.})); b.name = "braise"; n.add_child(b); return n

static func cigare() -> Node3D:
	var n := Node3D.new(); n.add_child(piece(tourner(V([[0, -.062], [.006, -.061], [.0092, -.054], [.0098, -.02], [.0098, .05]]), 16), matiere("vivant", {"teinte": Color("5e3a22"), "rug": .7}))); n.add_child(piece(tourner(V([[.0101, -.036], [.0102, -.022]]), 16), matiere("vivant", {"teinte": Color("c8a03c"), "rug": .3, "metal": 1.}))); var b := piece(tourner(V([[.0098, .05], [.0092, .058], [0, .061]]), 16), matiere("vivant", {"teinte": Color("d8d0c6"), "rug": .95, "emission": .15})); b.name = "braise"; n.add_child(b); return n

static func queue() -> Node3D:   # la pointe est a l'origine, le talon vers -y
	var n := Node3D.new(); n.add_child(piece(tourner(V([[.0145, -1.42], [.0145, -1.40], [.0138, -1.1], [.0105, -.62]]), 16), matiere("vivant", {"teinte": Color("2a1712"), "rug": .22}))); n.add_child(piece(tourner(V([[.0105, -.62], [.0062, -.03]]), 16), matiere("vivant", {"teinte": Color("d9b27c"), "rug": .28}))); n.add_child(piece(tourner(V([[.0063, -.03], [.0062, -.008], [.0062, -.008], [.0058, -.001], [0, 0]]), 16), matiere("vivant", {"teinte": Color("ece4d2"), "rug": .5}))); return n

static func ballon(r: float, masse: float, plage: bool) -> RigidBody3D:
	var b := RigidBody3D.new(); b.mass = masse; b.collision_layer = 4; b.collision_mask = 1 | 2 | 4 | 8; b.continuous_cd = true; var f := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = r; f.shape = s; b.add_child(f); var pm := PhysicsMaterial.new(); pm.bounce = .72; pm.friction = .7; b.physics_material_override = pm; b.linear_damp = .5 if plage else .18; b.angular_damp = .5; var m := SphereMesh.new(); m.radius = r; m.height = r * 2; m.radial_segments = 40; m.rings = 20; b.add_child(piece(m, matiere("vivant", {"motif_type": 2, "rug": .35}))); return b
