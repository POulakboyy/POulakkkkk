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

const FORMES := {1: [[[0, -.080], [.029, -.080], [.0315, -.077], [.0325, -.060], [.0350, .078], [.0342, .080], [.0334, .078], [.0308, -.060], [0, -.064]], [[0, 0], [.0306, 0], [.0326, .122], [.0326, .122], [0, .122]], -.0615, .93, .080], 2: [[[0, -.052], [.036, -.052], [.039, -.049], [.040, -.034], [.0425, .046], [.0416, .048], [.0406, .046], [.0382, -.034], [0, -.038]], [[0, 0], [.0380, 0], [.0402, .068], [.0402, .068], [0, .068]], -.0355, .94, .048], 3: [[[0, -.085], [.034, -.085], [.035, -.083], [.006, -.079], [.0042, -.070], [.0042, -.018], [.010, -.008], [.050, .046], [.054, .058], [.0532, .058], [.0490, .046], [.008, -.004], [0, -.005]], [[0, 0], [.006, 0], [.0445, .046], [.0445, .046], [0, .046]], -.003, .16, .058]}
static func cocktail(d: Dictionary) -> Node3D:   # verre, liquide a deux couleurs, glace, decor ; origine au milieu du verre
	if int(d.r) == Friterie.FRITES: return Friterie.cornet(d.p)
	if d.v == 0: return biere()
	var f: Array = FORMES[d.v]; var n := Node3D.new(); var vm := piece(tourner(V(f[0])), matiere("verre")); vm.name = "verre"; var h: float = (f[1] as Array)[-1][1]; var bord: float = f[4]
	var m := ShaderMaterial.new(); m.shader = load("res://objets/cocktail.gdshader"); Decor.reflets(m); for i in 3: m.set_shader_parameter("so%d" % i, Textures.lire("sonde%d" % i))
	m.set_shader_parameter("hauteur", h); var li := piece(tourner(V(f[1])), m); li.name = "liquide"; li.position.y = f[2]; n.set_meta("r0", f[3]); n.set_meta("h", h); teinter(n, d, li)
	var gl := Node3D.new(); gl.name = "glace"; n.add_child(gl); var ec: float = {1: .015, 2: .019, 3: .016}[d.v]
	for i: int in d.g: var b := BoxMesh.new(); b.size = Vector3.ONE * .021; var g := piece(b, matiere("vivant", {"teinte": Color("dfeef0"), "rug": .08, "emission": .10})); g.position = Vector3(cos(i * 2.1) * ec, f[2] + h - .004 + i * .004, sin(i * 2.1) * ec); g.rotation = Vector3(i + .4, i * 1.7, i * .6 + .3); gl.add_child(g)
	if d.d == 1: for i in 6: var q := SphereMesh.new(); q.radius = .013; q.height = .005; q.radial_segments = 10; q.rings = 4; var fe := piece(q, matiere("vivant", {"teinte": Color("3f7a2c"), "rug": .55})); fe.position = Vector3(cos(i * 1.1) * .013 - .010, bord + .002 + .006 * (i % 3), sin(i * 1.1) * .013); fe.rotation = Vector3(.7 * cos(i * 1.1), i * 1.1, .8); fe.scale = Vector3(1, 1, .62); n.add_child(fe)
	elif d.d == 2:   # une rondelle de citron vert, fendue sur le bord
		var r := Node3D.new(); var ra: float = {1: .0335, 2: .041, 3: .0535}[d.v]; r.position = Vector3(-ra, bord + .008, 0); r.rotation = Vector3(PI / 2, 0, 0); n.add_child(r)
		for c: Array in [[[[0, -.0022], [.0215, -.0022], [.0232, 0], [.0215, .0022], [0, .0022]], "5d8a24"], [[[0, -.0027], [.0200, -.0027], [.0200, .0027], [0, .0027]], "e6ecc0"], [[[.0025, -.0030], [.0175, -.0030], [.0175, .0030], [.0025, .0030]], "b7cf5e"]]: r.add_child(piece(tourner(V(c[0]), 26), matiere("vivant", {"teinte": Color(c[1]), "rug": .45, "emission": .06})))
		for i in 4: var b := BoxMesh.new(); b.size = Vector3(.036, .0066, .0011); var t := piece(b, matiere("vivant", {"teinte": Color("e6ecc0"), "rug": .6})); t.rotation.y = PI * i / 4.; r.add_child(t)
	elif d.d == 3:   # l'ombrelle en papier
		var o := Node3D.new(); o.position = Vector3(-.016, bord - .010, -.008); o.rotation = Vector3(.25, 0, .55); n.add_child(o); o.add_child(piece(tourner(V([[.0011, -.03], [.0011, .062], [0, .064]]), 6), matiere("vivant", {"teinte": Color("d8b980"), "rug": .8}))); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 12:
			var a0 := TAU * i / 12.; var a1 := TAU * (i + 1) / 12.; var c := Color("d8324a") if i % 2 == 0 else Color("f3c23c"); var A := Vector3(0, .058, 0); var B := Vector3(cos(a0) * .034, .040, sin(a0) * .034); var C := Vector3(cos(a1) * .034, .040, sin(a1) * .034); var no := (C - A).cross(B - A).normalized(); no = no if no.y > 0. else -no
			for q: Array in [[A, B, C, no], [A, C, B, -no]]: for k in 3: st.set_color(c); st.set_normal(q[3]); st.add_vertex(q[k])
		o.add_child(piece(st.commit(), matiere("vivant", {"rug": .8, "emission": .08})))
	if d.v == 1: var pa := piece(tourner(V([[.0026, -.065], [.0026, .125], [.0020, .125]]), 10), matiere("vivant", {"teinte": Color("c33a2c") if d.r % 2 == 0 else Color("1f4f8a"), "rug": .5})); pa.position = Vector3(.012, 0, .006); pa.rotation.z = -.16; n.add_child(pa)
	n.add_child(li); n.add_child(vm); return n
static func teinter(n: Node3D, d: Dictionary, li: MeshInstance3D = null) -> void: var m: ShaderMaterial = (li if li != null else n.get_node("liquide") as MeshInstance3D).material_override; m.set_shader_parameter("bas", d.b); m.set_shader_parameter("haut", d.h); m.set_shader_parameter("bulles", .8)
static func remplir(n: Node3D, niveau: float) -> void:   # le liquide suit la forme du verre, la glace flotte dessus
	if n.has_meta("frites"): Friterie.reste(n, niveau); return
	var h := maxf(niveau, .02); var r := lerpf(float(n.get_meta("r0", .80)), 1., h); var li: Node3D = n.get_node("liquide"); li.scale = Vector3(r, h, r); li.visible = niveau > .004; var g: Node3D = n.get_node_or_null("glace"); if g != null: g.position.y = -(1. - h) * float(n.get_meta("h", .1)) * .92
	var m: Node3D = n.get_node_or_null("mousse"); if m != null: m.position.y = -.0565 + .108 * h; m.scale = Vector3(r, 1. if niveau > .05 else .1, r)
const BOUTEILLES := {"vin": [[[0, 0], [.034, 0], [.037, .008], [.037, .185], [.030, .222], [.0145, .255], [.0135, .300], [.016, .302], [.016, .316], [0, .317]], .05, .155], "carre": [[[0, 0], [.042, 0], [.045, .010], [.045, .150], [.038, .175], [.016, .192], [.0155, .235], [.020, .237], [.020, .262], [0, .264]], .03, .135], "trapu": [[[0, 0], [.040, 0], [.042, .010], [.039, .130], [.044, .165], [.020, .192], [.016, .212], [.022, .214], [.022, .245], [0, .247]], .03, .120], "longue": [[[0, 0], [.030, 0], [.033, .010], [.033, .215], [.0135, .280], [.0125, .325], [.0155, .327], [.0155, .348], [0, .350]], .06, .185], "carafe": [[[0, 0], [.040, 0], [.044, .010], [.044, .120], [.030, .175], [.024, .200], [.027, .222], [.027, .236], [0, .238]], .035, .115], "fiole": [[[0, 0], [.022, 0], [.025, .008], [.025, .085], [.010, .108], [.009, .135], [.012, .137], [.012, .158], [0, .160]], .018, .078]}
static func bouteille(i: int) -> Node3D:   # un seul maillage : verre, etiquette, bouchon
	var x: Array = Boisson.INGR[i]; var f: Array = BOUTEILLES[x[4]]; var c: Color = x[1]; var st := SurfaceTool.new(); var p := V(f[0]); var h: float = p[-1].y; var r: float = 0.; for q: Vector2 in p: if q.y < f[2] + .04: r = maxf(r, q.x)
	st.append_from(tourner(p, 26, c.darkened(.22) if x[3] == 0 else c.darkened(.10)), 0, Transform3D()); st.append_from(tourner(V([[r + .0004, f[1]], [r + .0012, f[1] + .001], [r + .0012, f[2] - .001], [r + .0004, f[2]]]), 26, Color("efe3c6")), 0, Transform3D())
	for y: float in [f[1] + .006, f[2] - .010]: st.append_from(tourner(V([[r + .0014, y], [r + .0016, y + .001], [r + .0016, y + .003], [r + .0014, y + .004]]), 26, Color(x[5])), 0, Transform3D())
	st.append_from(tourner(V([[p[-2].x + .0010, p[-3].y - .004], [p[-2].x + .0016, p[-2].y + .001], [0, h + .002]]), 18, Color(x[5])), 0, Transform3D()); var n := Node3D.new(); n.add_child(piece(st.commit(), matiere("vivant", {"rug": .14, "emission": .05}))); n.set_meta("h", h)
	var l := Label3D.new(); l.text = str(x[0]).replace(" ", "\n"); l.font = load("res://polices/sansita-noir-italique.ttf"); l.font_size = 72; l.outline_size = 0; l.pixel_size = minf(.00030, r * 1.85 / (72. * .55 * maxi(6, x[0].split(" ")[0].length()))) ; l.modulate = Color(x[5]).darkened(.15); l.line_spacing = -14.; l.position = Vector3(-r - .0022, (f[1] + f[2]) * .5, 0); l.rotation.y = -PI / 2; l.visibility_range_end = 4.; l.double_sided = false; n.add_child(l); return n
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
