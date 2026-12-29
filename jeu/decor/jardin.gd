class_name Jardin extends Node3D
## Tout ce qui pousse dans la rue : couronnes des arbres, haies, lierre, fleurs, herbe. Les volumes viennent de fabrique/quartier.py, les feuilles sont posees ici.
const VERTS := [Color(.95, 1., .80), Color(1.12, 1.02, .66), Color(.78, .98, .86), Color(1.05, 1.08, .92)]; const FLEURS := [Color(3.2, .72, .95), Color(3.4, 2.5, .62), Color(2.9, 2.7, 2.7), Color(1.5, .95, 3.1)]; const CASE := 32.
var cases: Array[MultiMeshInstance3D] = []; var brins: MultiMeshInstance3D; var _r := RandomNumberGenerator.new(); var _l := {}; var mats: Array[ShaderMaterial] = []
func _init(vert: Array, herbe := true) -> void:
	name = "Jardin"; _r.seed = 4
	for q: Array in vert:
		var v: Array = q[1]
		if q[0] == "b": _boule(Vector3(v[0], v[2], -float(v[1])), Vector3(v[3], v[5], v[4]), int(q[2]), int(q[3]))
		else: _haie(v, int(q[3]))
	var mt := _mat("verdure"); var quad := QuadMesh.new(); var n := 0
	for k: Vector2i in _l:
		var l: Array = _l[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = quad; mm.instance_count = l.size(); var bo := AABB((l[0][0] as Transform3D).origin, Vector3.ZERO); n += l.size()
		for i in l.size(): mm.set_instance_transform(i, l[i][0]); mm.set_instance_color(i, l[i][1]); mm.set_instance_custom_data(i, l[i][2]); bo = bo.expand((l[i][0] as Transform3D).origin)
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = bo.grow(.6); add_child(m); cases.append(m)
	_l.clear(); print_verbose("jardin : %d rameaux" % n); if herbe: _herbe()
func _mat(s: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://decor/%s.gdshader" % s); m.set_shader_parameter("feuil", Textures.lire("feuil")); m.set_shader_parameter("lut", Textures.lire("lut")); mats.append(m)
	for i in 3: m.set_shader_parameter("so%d" % i, Textures.lire("sonde%d" % i))
	return m
func _rameau(p: Vector3, n: Vector3, t: float, case_: int, c: Color, prof: float) -> void:
	var z := (n + Vector3(_r.randf_range(-.6, .6), _r.randf_range(-.35, .5), _r.randf_range(-.6, .6))).normalized(); var h := Vector3.UP if absf(z.y) < .95 else Vector3.RIGHT; var x := h.cross(z).normalized(); var y := z.cross(x); var a := _r.randf() * TAU if case_ != 2 else _r.randf_range(-.5, .5); var s := t * _r.randf_range(.8, 1.25)
	var b := Basis((x * cos(a) + y * sin(a)) * s, (y * cos(a) - x * sin(a)) * s, z * s); var k := Vector2i(floori(p.x / CASE), floori(p.z / CASE)); if not _l.has(k): _l[k] = []
	var v := _r.randf_range(.86, 1.12); _l[k].append([Transform3D(b, p), Color(c.r * v, c.g * v, c.b * v), Color(n.x, n.y, n.z, case_ + clampf(prof, .02, .98))])
func _boule(c: Vector3, r: Vector3, g: int, te: int) -> void:   # g : 0 arbre, 1 cypres, 2 buisson, 3 fleurs
	var m := maxf(r.x, r.z); var t: float = [clampf(m * .72, .42, .80), .46, clampf(m * .95, .22, .5), clampf(m * .9, .16, .42)][g]; var aire := 4.2 * PI * (r.x * r.z + r.x * r.y + r.y * r.z) / 3.; var n := int(clampf(aire / (t * t) * (1.9 if g < 2 else 2.4), 7., 150.))
	for i in n:
		var y := 1. - 1.72 * (i + .5) / n; var a := i * 2.39996 + _r.randf() * .6; var s := sqrt(maxf(1. - y * y, 0.)); var d := Vector3(s * cos(a), y, s * sin(a)); var k := _r.randf_range(.76, 1.02); var p := c + d * r * k; var nn := (d / r).normalized(); var fl := g == 3 and _r.randf() < .42
		_rameau(p, nn, t * (.55 if fl else 1.), [0, 2, 1, 1][g], FLEURS[te] if fl else VERTS[te % 4], (.35 + .35 * d.y + (k - .76) * 1.3) if not fl else .8)
func _haie(v: Array, te: int) -> void:   # x, y, z, longueur, epaisseur, hauteur, angle ; mince : du lierre a plat sur un mur
	var L: float = v[3]; var e: float = v[4]; var h: float = v[5]; var lierre := e < .2; var b := Basis(Vector3.UP, float(v[6])); var o := Vector3(v[0], v[2], -float(v[1])); var t := .40 if not lierre else .46; var n := int(L * (2. * h + e) / (t * t) * (1.9 if not lierre else 1.1))
	var fond := int(n * (.55 if h > .8 else 1.5)) if not lierre else 0   # d'abord un fond serre et sombre : on ne voit jamais a travers
	for i in n + fond:
		var x := _r.randf_range(-.5, .5) * L; var q := _r.randf() * (2. * h + e); var p: Vector3; var nn: Vector3
		if q < h: p = Vector3(x, q, e * .46); nn = Vector3(0, .25, 1)
		elif q < 2. * h: p = Vector3(x, q - h, -e * .46); nn = Vector3(0, .25, -1)
		else: p = Vector3(x, h * .97, (q - 2. * h) - e * .5); nn = Vector3(0, 1, 0)
		if lierre and p.y > h * (.62 + .38 * sin(x * 2.1 + h * 5.) * cos(x * .9)): continue
		if absf(x) > L * .5 - .12 and not lierre: nn = (nn + Vector3(signf(x), 0, 0)).normalized()
		_rameau(o + b * (p + Vector3(0, _r.randf_range(-.05, .06), 0)), b * nn.normalized(), t * (1.55 if i >= n else 1.), 1, VERTS[te % 4], .30 + .55 * p.y / h if i < n else .04 + .16 * p.y / h)
func _herbe() -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var d := Vector3(cos(k * 1.57), 0, sin(k * 1.57)) * .34
		for i in [0, 1, 2, 0, 2, 3]: s.set_uv([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)][i]); s.add_vertex([-d, d, d + Vector3(0, .5, 0), -d + Vector3(0, .5, 0)][i])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = s.commit(); mm.instance_count = 8000; for i in 8000: mm.set_instance_transform(i, Transform3D())
	var mt := _mat("brins"); var im := Image.new(); im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://donnees/gazon.png.bin")); mt.set_shader_parameter("gazon", ImageTexture.create_from_image(im))
	brins = MultiMeshInstance3D.new(); brins.multimesh = mm; brins.material_override = mt; brins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; brins.custom_aabb = AABB(Vector3(-88, -1, -18), Vector3(176, 3, 103)); add_child(brins)
func densite(k: float) -> void: brins.multimesh.visible_instance_count = int(brins.multimesh.instance_count * k)
func voir(dedans: bool) -> void:   # porte fermee, seul le jardin cote terrasse se voit du salon
	brins.visible = not dedans
	for m in cases: m.visible = not dedans or m.custom_aabb.position.z < 3.
