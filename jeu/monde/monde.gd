class_name Monde extends Node3D
## La grande carte autour du quartier : 4 km sur 4, dessinee par fabrique/monde.py. Le decor local (la villa ou l'on est) reste a l'origine ; c'est la carte qui glisse dessous (voir poser).
const CH := 280.; const X0 := -2240.; const Z0 := -2140.; const LX := [-450., -330., -211., -95., 25., 148.]; const LZ := [-1018., -900., -780., -660., -542.]
var infos: Dictionary; var repere := Vector3.ZERO; var mats := {}; var _b: PackedByteArray; var _h: Dictionary; var _o := 0; var corps := StaticBody3D.new(); var lampes: PackedFloat32Array; var marges: Array[Node3D] = []; var _rues := {}; var _eau_: Array = []
func _init() -> void:
	name = "Monde"; infos = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/monde.json")); var f := FileAccess.open_compressed("res://donnees/monde.dat", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); _b = f.get_buffer(f.get_length()); var n := _b.decode_s32(0); _h = JSON.parse_string(_b.slice(4, 4 + n).get_string_from_utf8()); _o = 4 + n
	RenderingServer.global_shader_parameter_set("carte_lampes", Textures.lire("lampes")); _matieres(); _maillages(); _collisions(); _arbres(); _objets(); _eaux(); _b = PackedByteArray(); _h = {}
func poser(r: Vector3) -> void:   # ce point de la carte vient a l'origine
	repere = r; position = -r; RenderingServer.global_shader_parameter_set("repere", Vector4(r.x, r.y, r.z, 0.)); reset_physics_interpolation()
func _oct(k: String, a: String) -> PackedByteArray: var q: Array = _h[k][a]; return _b.slice(_o + int(q[0]), _o + int(q[0]) + int(q[1]))
func _mat(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://monde/%s.gdshader" % n); m.set_shader_parameter("lut", Textures.lire("lut"))
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
func _matieres() -> void:
	var a := Textures.lire("mat_a"); var b := Textures.lire("mat_b"); var ab := {"ta": a, "tb": b}
	mats.sol = _mat("sol", {"ta": a, "tt": Textures.lire("mat_t"), "tu": Textures.lire("mat_u")}); mats.route = _mat("route", ab); mats.rue = _mat("route", {"ta": a, "tb": b, "ville": 1., "rx": PackedFloat32Array(LX), "rz": PackedFloat32Array(LZ)}); mats.bati = _mat("bati", ab); mats.poteau = _mat("bati", ab)
	mats.arbre = _mat("arbre", {"feuil": Textures.lire("ram")}); mats.mer = _mat("mer", {"houle": Textures.lire("houle"), "fil": Textures.lire("fil")}); mats.lac = _mat("mer", {"houle": Textures.lire("houle"), "fil": Textures.lire("fil"), "calme": 1.})
func _maillage(k: String) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _oct(k, "v").to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _oct(k, "n").to_vector3_array(); a[Mesh.ARRAY_COLOR] = Decor.couleurs(_oct(k, "c")); a[Mesh.ARRAY_INDEX] = _oct(k, "i").to_int32_array(); var f := 0
	if _h[k].has("u"): a[Mesh.ARRAY_TEX_UV] = _oct(k, "u").to_vector2_array(); a[Mesh.ARRAY_CUSTOM0] = _oct(k, "d").to_float32_array(); f = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, f); return m
func _maillages() -> void:
	for k: String in _h:
		var m: Material; var fin := 0.
		if k == "loin": m = mats.sol
		elif k[0] == "t": m = mats.sol; fin = 1150.
		elif k == "b_sv": m = mats.rue
		elif k == "b_tunnel": m = mats.bati
		elif k.begins_with("b_r"): m = mats.route; fin = 1000.
		elif k.begins_with("b_g"): m = mats.bati; fin = 330.
		elif k.begins_with("b_v") or k.begins_with("b_m") and k[3] != "_" and k.length() > 4 and k[3].is_valid_int(): m = mats.bati
		if m == null: continue
		var i := Objets.piece(_maillage(k), m); i.name = k; i.visibility_range_end = fin; add_child(i)
func _reseau_routes() -> void:   # la route par cases de 12 m, pour savoir vite sur quoi on roule
	for n: String in infos.routes:
		var l: Array = infos.routes[n].p; var w: float = infos.routes[n].w
		for i in l.size():
			var q: Array = l[i]; var c := Vector2i(floori(q[0] / 12.), floori(q[2] / 12.)); if not _rues.has(c): _rues[c] = PackedVector4Array()
			_rues[c].append(Vector4(q[0], q[2], w, q[1]))
func zone(w: Vector3) -> String:
	var v: Array = infos.ville; if w.x > v[0] and w.x < v[1] and w.z > v[2] and w.z < v[3]: return "route"
	var pi: Array = infos.piste; if absf(w.x - pi[0]) < pi[2] and absf(w.z - pi[1]) < pi[3]: return "route"
	for s: Array in infos.sites: if w.x > s[1] - 11.4 and w.x < s[1] + 17.6 and w.z > s[2] - 17.6 and w.z < s[2] + 18.: return "gravier"
	var c := Vector2i(floori(w.x / 12.), floori(w.z / 12.))
	for x in 3: for y in 3:
		var l: Variant = _rues.get(c + Vector2i(x - 1, y - 1)); if l == null: continue
		for q: Vector4 in l: if Vector2(q.x - w.x, q.y - w.z).length_squared() < (q.z + .8) * (q.z + .8): return "route"
	return "herbe"
func noye(w: Vector3) -> bool: return w.y < -90. or w.y < infos.mer - .1 and w.x < 0. or absf(w.x - 960.) < 320. and absf(w.z - 1130.) < 260. and w.y < infos.lac - .1
func sur_route(w: Vector3) -> Transform3D:   # le point de route le plus proche, dans le sens de la marche
	var m := 1e12; var o := Transform3D()
	for n: String in infos.routes:
		var l: Array = infos.routes[n].p; for i in l.size(): var q: Array = l[i]; var d := Vector2(q[0] - w.x, q[2] - w.z).length_squared(); if d < m: m = d; var a: Array = l[maxi(i - 1, 0)]; var b: Array = l[mini(i + 1, l.size() - 1)]; o = Transform3D(Basis(Vector3.UP, atan2(b[0] - a[0], b[2] - a[2])), Vector3(q[0], q[1] + .2, q[2]))
	return o
var _gps: AStar3D = null
const SORTIES := [[57.9, 22.6, 62., 17., 66., 14., 69., 13.2, 72., 11.8, 75., 11., 81., 10.2, 88., 10.], [-57.9, 54.4, -62., 60., -66., 62.9, -69., 64.6, -72., 66.6, -75., 68.4, -81., 69.8, -88., 70.]]   # de la rue du quartier aux deux portails
static func en_sortie(x: float, z: float) -> bool:
	for s: Array in SORTIES: for i in range(2, s.size(), 2): if Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(s[i - 2], s[i - 1]), Vector2(s[i], s[i + 1])).distance_squared_to(Vector2(x, z)) < 13.: return true
	return false
func _graphe() -> void:   # toutes les routes en un seul reseau : campagne, rues de la ville, rue du quartier
	_gps = AStar3D.new(); var n := 0; var bouts := []; var suite := func(l: Array, boucle: bool) -> void:
		var a := _gps.get_point_count(); for i in l.size(): _gps.add_point(a + i, l[i]); if i > 0: _gps.connect_points(a + i - 1, a + i)
		if boucle: _gps.connect_points(a, a + l.size() - 1)
	var rue := []; for i in 40: rue.append(Trafic.point(i * Trafic.TOUR / 40.))
	suite.call(rue, true); n = _gps.get_point_count()
	for s: Array in SORTIES:
		var l := []; for i in range(0, s.size(), 2): l.append(Vector3(s[i], 0, s[i + 1]))
		var a := _gps.get_point_count(); suite.call(l, false); bouts.append([a, a + l.size() - 1])
	for x in LX.size(): for z in LZ.size():
		var i := _gps.get_point_count(); _gps.add_point(i, Vector3(LX[x], infos.plaine, LZ[z])); if z > 0: _gps.connect_points(i, i - 1)
		if x > 0: _gps.connect_points(i, i - LZ.size())
	for q: String in infos.routes:
		var l: Array = (infos.routes[q].p as Array).map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])); var a := _gps.get_point_count(); suite.call(l, false); bouts.append([a, a + l.size() - 1])
	for b: Array in bouts:
		for e: int in b:   # chaque bout de route rejoint ce qui est au plus pres et n'est pas elle
			var p := _gps.get_point_position(e); var m := 1e9; var k := -1
			for i in _gps.get_point_count(): if i < b[0] or i > b[1]: var d := p.distance_squared_to(_gps.get_point_position(i)); if d < m: m = d; k = i
			_gps.connect_points(e, k)
func chemin(a: Vector3, b: Vector3) -> PackedVector3Array:
	if _gps == null: _graphe()
	var l := _gps.get_point_path(_gps.get_closest_point(a), _gps.get_closest_point(b)); var r := PackedVector3Array()
	for i in l.size():   # un point tous les 5 m au plus, meme dans les rues droites
		if i > 0: var n := ceili(l[i].distance_to(l[i - 1]) / 5.); for k in range(1, n): r.append(l[i - 1].lerp(l[i], float(k) / n))
		r.append(l[i])
	return r
static func longueur(l: PackedVector3Array) -> float:
	var d := 0.; for i in range(1, l.size()): d += l[i].distance_to(l[i - 1])
	return d
const PORTAIL := Vector3(14., 0., 18.5)
func distance_dite(w: Vector3) -> String: var d := longueur(chemin(w, PORTAIL)); return "%s km" % String.num(d / 1000., 1).replace(".", ",") if d > 950. else "%d m" % (roundi(d / 50.) * 50)
func _collisions() -> void:
	_reseau_routes()
	add_child(corps); corps.name = "Sol"
	for k: String in _h:
		if not k.begins_with("k_"): continue
		var c := ConcavePolygonShape3D.new(); c.set_faces(_oct(k, "v").to_vector3_array()); c.backface_collision = true; var f := CollisionShape3D.new(); f.shape = c; corps.add_child(f)
	for q: Array in infos.col: var x := BoxShape3D.new(); x.size = Vector3(q[3], q[4], q[5]) * 2.; var g := CollisionShape3D.new(); g.shape = x; g.position = Vector3(q[0], q[1], q[2]); g.rotation.y = q[6]; corps.add_child(g)
func _case(x: float, z: float) -> int: return int((x - X0) / CH) * 100 + int((z - Z0) / CH)
func _multi(l: Array, m: Mesh, mt: Material, de: float, a: float, bord: float, haut: float) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = l.size(); var bo := AABB((l[0][0] as Transform3D).origin, Vector3.ZERO)
	for i in l.size(): mm.set_instance_transform(i, l[i][0]); mm.set_instance_color(i, l[i][1]); bo = bo.expand((l[i][0] as Transform3D).origin)
	bo = bo.grow(bord); bo.size.y += haut; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = bo; n.visibility_range_begin = de; n.visibility_range_end = a; add_child(n)
func _arbres() -> void:   # par cases de 140 m : complets de pres, quelques grands rameaux de loin
	var v := _oct("arbres", "v").to_float32_array(); var par := {}; var r := RandomNumberGenerator.new(); r.seed = 5
	for i in range(0, v.size(), 5):
		var g := int(v[i + 4]); var h := v[i + 3]; var k := Vector3i(int((v[i] - X0) / 140.), int((v[i + 2] - Z0) / 140.), 0 if g == 3 else g); var la := r.randf_range(.85, 1.15) * (1.25 if g == 0 else 1.); var c := Color.from_hsv(r.randf_range(.20, .30), r.randf_range(.08, .30), r.randf_range(.75, 1.15)) if g != 1 else Color.from_hsv(r.randf_range(.30, .42), r.randf_range(.10, .30), r.randf_range(.55, .85))
		if g == 0 and r.randf() < .22: c = Color.from_hsv(r.randf_range(.05, .12), r.randf_range(.25, .5), r.randf_range(1.2, 1.7))
		if not par.has(k): par[k] = []
		par[k].append([Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled_local(Vector3(h * la, h, h * la)), Vector3(v[i], v[i + 1], v[i + 2])), c])
	var pres := [arbre(0), arbre(1), arbre(2)]; var loin := [arbre_loin(0), arbre_loin(1), arbre_loin(2)]
	for k: Vector3i in par: var d := [190., 190., 90.][k.z] as float; _multi(par[k], pres[k.z], mats.arbre, 0., d, 8., 14.); _multi(par[k], loin[k.z], mats.arbre, d, 1300. if k.z < 2 else 420., 8., 14.)
static func _carte(s: SurfaceTool, c: Vector3, x: Vector3, y: Vector3, t: Vector2, tuile: Vector2, nn: Vector3, lu: float) -> void:
	for k in [0, 1, 2, 0, 2, 3]: var q: Vector2 = [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)][k]; s.set_normal((nn + (x * q.x + y * q.y) * .7).normalized()); s.set_uv(tuile + Vector2(q.x + .5, .5 - q.y) * .5); s.set_uv2(Vector2(c.y, lu)); s.add_vertex(c + x * q.x * t.x + y * q.y * t.y)
static func _tronc(s: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, n: int) -> void:
	var d := (b - a).normalized(); var x := d.cross(Vector3(.3, 0, 1)).normalized(); var y := d.cross(x)
	for i in n:
		for k: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var w := TAU * int(k[0]) / n; var o := x * cos(w) + y * sin(w); s.set_normal(o); s.set_uv(Vector2(.5 + .49 * (float(k[0]) / n), .99 - .49 * clampf(float(k[1]), .02, 1.))); s.set_uv2(Vector2(0, .30)); s.add_vertex((b if k[1] == 1 else a) + o * (rb if k[1] == 1 else ra))
static func arbre(g: int) -> ArrayMesh:   # hauteur 1 ; 0 : feuillu en plusieurs houppes, 1 : sapin en etages, 2 : buisson. UV2 : prise au vent, lumiere
	var r := RandomNumberGenerator.new(); r.seed = 21 + g; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	if g == 1:
		_tronc(s, Vector3(0, -.03, 0), Vector3(0, .92, 0), .020, .004, 5)
		for e in 9:
			var u := e / 8.; var h := .20 + u * .72; var ra := .27 * pow(1. - u, .8) + .05; var n := 6 if e < 5 else 4
			for k in n: var a := TAU * k / n + e * 1.1 + r.randf_range(-.2, .2); var d := Vector3(cos(a), -.95 + u * .25, sin(a)).normalized(); var c := Vector3(0, h, 0) + d * ra * .50; var x := Vector3(-sin(a), 0, cos(a)); _carte(s, c, x, d, Vector2(ra * 1.55, ra * 1.30), Vector2(0, .5), Vector3(cos(a), .75, sin(a)).normalized(), .24 + .5 * u + .14 * r.randf())
		for k in 2: _carte(s, Vector3(0, .94, 0), Vector3(1 - k, 0, k), Vector3.UP, Vector2(.09, .14), Vector2(0, .5), Vector3(k * .8, .6, .8 - k * .8), .9)
	else:
		var hop: Array = [[Vector3(0, .74, 0), .24], [Vector3(.20, .60, .06), .19], [Vector3(-.17, .62, .11), .19], [Vector3(.02, .57, -.20), .18], [Vector3(-.06, .50, .22), .15]] if g == 0 else [[Vector3(0, .50, 0), .40], [Vector3(.36, .36, .1), .30], [Vector3(-.30, .34, -.16), .30]]
		if g == 0:
			_tronc(s, Vector3(0, -.03, 0), Vector3(.01, .30, .01), .030, .021, 6); for q: Array in hop: _tronc(s, Vector3(.01, .29, .01), (q[0] as Vector3) * Vector3(.8, .96, .8), .015, .004, 4)
		for q: Array in hop:
			var o: Vector3 = q[0]; var ra: float = q[1]; var n := 11 if g == 0 else 10
			for i in n: var ph := acos(1. - 1.85 * (i + .5) / n); var a := i * 2.4 + o.x * 9.; var nn := Vector3(sin(ph) * cos(a), cos(ph), sin(ph) * sin(a)); var z := (nn + Vector3(r.randf_range(-.6, .6), r.randf_range(-.4, .4), r.randf_range(-.6, .6))).normalized(); var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x); var ro := r.randf() * TAU; var ex := (o + nn * ra - Vector3(0, .58 if g == 0 else .3, 0)).normalized(); _carte(s, o + nn * ra * .62, x * cos(ro) + y * sin(ro), y * cos(ro) - x * sin(ro), Vector2.ONE * ra * 1.30, Vector2(0, 0) if g == 0 else Vector2(.5, 0), (nn * .5 + ex * .6).normalized(), clampf(.40 + .42 * nn.y + .35 * ex.y, .16, 1.))
	return s.commit()
static func arbre_loin(g: int) -> ArrayMesh:   # quelques grands rameaux croises
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var tuile: Vector2 = [Vector2(0, 0), Vector2(0, .5), Vector2(.5, 0)][g]; var lots: Array = [[[0., .72, .50], [.17, .58, .38], [-.17, .58, .38]], [[0., .24, .50], [0., .44, .40], [0., .64, .30], [0., .84, .20]], [[0., .45, 1.1]]][g]
	for q: Array in lots:
		for k in 2: var a := k * PI / 2. + float(q[1]) * 5.; var x := Vector3(cos(a), 0, sin(a)); var c := Vector3(float(q[0]) * cos(float(q[1]) * 5.), q[1], float(q[0]) * sin(float(q[1]) * 5.)); _carte(s, c, x, Vector3.UP, Vector2.ONE * float(q[2]) * Vector2(1., 1.15 if g == 1 else 1.), tuile, Vector3(0, .5, 0) + x.cross(Vector3.UP) * .6, clampf(.22 + c.y * .75, .2, 1.))
	if g == 0: _carte(s, Vector3(0, .2, 0), Vector3(1, 0, 0), Vector3.UP, Vector2(.05, .45), Vector2(.5, .5), Vector3(0, 0, 1), .3)
	return s.commit()
func _objets() -> void:
	lampes = _oct("lampadaires", "v").to_float32_array(); var m := _maillage("b_m_lampe"); var par := {}; var hal := []
	for i in range(0, lampes.size(), 6):
		var o := Vector3(lampes[i], lampes[i + 1], lampes[i + 2]); var a := lampes[i + 3]; var k := _case(o.x, o.z); var t := Transform3D(Basis(Vector3.UP, a), o)
		if not par.has(k): par[k] = []
		par[k].append([t, Color.WHITE]); hal.append([Transform3D(Basis.from_scale(Vector3.ONE * .42), t * Vector3(1.35, 5.33, 0)), Color(1., .55, .20) * 1.5])
	for k: int in par: _multi(par[k], m, mats.poteau, 0., 420., 3., 7.)
	var mh := ShaderMaterial.new(); mh.shader = load("res://decor/lampions.gdshader"); var q := QuadMesh.new(); var ph := {}
	for e: Array in hal:
		var k := _case((e[0] as Transform3D).origin.x, (e[0] as Transform3D).origin.z) / 200 * 10 + int(((e[0] as Transform3D).origin.z - Z0) / 700.)
		if not ph.has(k): ph[k] = []
		ph[k].append(e)
	for k: int in ph: _multi(ph[k], q, mh, 0., 0., 30., 30.)
	var bo := _oct("bornes", "v").to_float32_array(); var mb := _maillage("b_m_borne"); var pb := {}
	for i in range(0, bo.size(), 5):
		var k := _case(bo[i], bo[i + 2])
		if not pb.has(k): pb[k] = []
		pb[k].append([Transform3D(Basis(Vector3.UP, bo[i + 3]), Vector3(bo[i], bo[i + 1], bo[i + 2])), Color.WHITE])
	for k: int in pb: _multi(pb[k], mb, mats.poteau, 0., 230., 2., 2.)
func _eaux() -> void:
	for q: Array in [[Vector3(-3000, infos.mer, 0), Vector2(3400, 7000), mats.mer], [Vector3(960, infos.lac, 1130), Vector2(640, 520), mats.lac]]:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var t: Vector2 = q[1] * .5; var c: Vector3 = q[0]
		for k in [0, 1, 2, 0, 2, 3]: var u: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k]; s.set_normal(Vector3.UP); s.add_vertex(c + Vector3(u.x * t.x, 0, u.y * t.y))
		add_child(Objets.piece(s.commit(), q[2]))
func hauteur(p: Vector3) -> float:   # le sol sous ce point, en coordonnees locales
	var r := PhysicsRayQueryParameters3D.create(Vector3(p.x, 400., p.z), Vector3(p.x, -400., p.z), 1); var h := get_world_3d().direct_space_state.intersect_ray(r); return (h.position as Vector3).y if h else -INF
