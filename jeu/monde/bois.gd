class_name Bois extends Node3D
## Tous les arbres de la grande carte. Autour de soi des arbres complets, un peu plus loin les memes allegés, au-dela une image de chacun prise du bon cote. Une poignee d'appels de dessin quel que soit le nombre d'arbres. Et de vrais troncs contre lesquels on se cogne.
const PRES := [28., 28., 28., 28., 28., 24., 28., 20.]; const LOIN := [74., 74., 74., 74., 74., 74., 74., 44.]; const C := 32.; const NT := 40
var _t: PackedFloat32Array; var _x := {}; var _bassins := []; var _mats: Array[ShaderMaterial] = []; var _p := Vector3(1e9, 0, 0); var _d := Vector3.FORWARD; var _dt := 0.; var essences: Array; var _troncs: Array[CollisionShape3D] = []; var portee := 1.; var _libre := Vector3(0, -900, 0); var nb := 0
static func charger() -> Dictionary:   # nom -> maillage ; essences
	var b := FileAccess.get_file_as_bytes("res://donnees/bois.bin"); var n := b.decode_s32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); var o := 4 + n; var r := {"essences": h.essences}
	for k: String in h:
		if k == "essences": continue
		var q := func(c: String) -> PackedByteArray: return b.slice(o + int(h[k][c][0]), o + int(h[k][c][0]) + int(h[k][c][1]))
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = q.call("v").to_vector3_array(); a[Mesh.ARRAY_NORMAL] = q.call("n").to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = q.call("u").to_vector2_array(); a[Mesh.ARRAY_CUSTOM0] = q.call("d").to_float32_array(); a[Mesh.ARRAY_INDEX] = q.call("i").to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); r[k] = m
	return r
static func matiere(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://monde/%s.gdshader" % n); m.set_shader_parameter("lut", Textures.lire("lut"))
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
func _init(v: PackedFloat32Array, corps: StaticBody3D) -> void:   # x, y, z, hauteur, essence
	name = "Bois"; var c := charger(); essences = c.essences; var r := RandomNumberGenerator.new(); r.seed = 5; var cases := {}; nb = v.size() / 5; _t.resize(nb * 16)
	for j in nb:
		var i := j * 5; var g := int(v[i + 4]); var h := v[i + 3]; var la := r.randf_range(.88, 1.12); var an := r.randf() * TAU; var s := sin(an) * h; var k := cos(an) * h; var b := r.randf_range(.80, 1.12); var ch := r.randf_range(-.10, .13)
		if g < 4 and r.randf() < .07: ch = r.randf_range(.25, .5); b *= 1.1   # quelques-uns jaunissent
		var o := j * 16; _t[o] = k * la; _t[o + 2] = s * la; _t[o + 3] = v[i]; _t[o + 5] = h; _t[o + 7] = v[i + 1]; _t[o + 8] = -s * la; _t[o + 10] = k * la; _t[o + 11] = v[i + 2]; _t[o + 12] = b * (1. + ch); _t[o + 13] = b; _t[o + 14] = b * (1. - ch * .7); _t[o + 15] = g
		var q := Vector2i(floori(v[i] / C), floori(v[i + 2] / C)); if not _x.has(q): _x[q] = PackedInt32Array()
		_x[q].append(j); var z := Vector2i(floori(v[i] / 280.), floori(v[i + 2] / 280.)); if not cases.has(z): cases[z] = PackedFloat32Array()
		cases[z].append_array(PackedFloat32Array([la, 0, 0, v[i], 0, 1, 0, v[i + 1], 0, 0, 1, v[i + 2], _t[o + 12], _t[o + 13], _t[o + 14], 1., g, an, h, LOIN[g]]))
	var ram := Textures.lire("mat_r")
	for g in 8:
		for l in 2:
			var m := matiere("arbre", {"ram": ram, "de": 0. if l == 0 else PRES[g], "a": PRES[g] if l == 0 else LOIN[g], "fondu": 4. if l == 0 else 7.}); _mats.append(m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = c["%s_%s" % [essences[g].nom, "gp"[l]]]; mm.instance_count = 60 if l == 0 else 500; mm.visible_instance_count = 0
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 600, 6000)); add_child(n); _bassins.append(mm)
	var ml := matiere("lointain", {"imp": Textures.lire("imp"), "imn": Textures.lire("imn"), "cadres": PackedVector4Array(essences.map(func(e: Dictionary) -> Vector4: return Vector4(e.cadre[0], e.cadre[1], e.cadre[2], 0)))}); _mats.append(ml); var quad := QuadMesh.new()
	for z: Vector2i in cases:
		var f: PackedFloat32Array = cases[z]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = quad; mm.instance_count = f.size() / 20; mm.buffer = f; var bo := AABB(Vector3(f[3], f[7], f[11]), Vector3.ZERO); for i in range(0, f.size(), 20): bo = bo.expand(Vector3(f[i + 3], f[i + 7], f[i + 11]))
		bo = bo.grow(8.); bo.size.y += 8.; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = ml; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = bo; n.visibility_range_end = 1900.; add_child(n)
	for i in NT: var y := CylinderShape3D.new(); y.radius = .3; y.height = 5.; var s := CollisionShape3D.new(); s.shape = y; s.position = _libre; corps.add_child(s); _troncs.append(s)
func regler(q: int) -> void:   # portee des arbres complets selon la machine
	portee = [.5, .75, 1., 1.25][q]; for g in 8: for l in 2: _mats[g * 2 + l].set_shader_parameter("de", 0. if l == 0 else PRES[g] * portee); _mats[g * 2 + l].set_shader_parameter("a", (PRES[g] if l == 0 else LOIN[g]) * portee)
	_mats[16].set_shader_parameter("portee", portee); _p.x = 1e9
func _process(dt: float) -> void:
	_dt += dt; var cam := get_viewport().get_camera_3d(); if cam == null or not is_visible_in_tree(): return
	var o := to_local(cam.global_position); var d := -cam.global_basis.z; if _dt < .5 and o.distance_squared_to(_p) < 5. and d.dot(_d) > .975: return
	_dt = 0.; var bouge := o.distance_squared_to(_p) > .5; _p = o; _d = d; var l := []; for i in 16: l.append(PackedFloat32Array())
	var R := 76. * portee; var p2 := Vector2(d.x, d.z); var plat := p2.length(); p2 /= maxf(plat, .01); var pr := []; var c0 := Vector2i(floori(o.x / C), floori(o.z / C)); var k := ceili(R / C)
	for x in range(-k, k + 1): for z in range(-k, k + 1):
		var ce := Vector2((c0.x + x + .5) * C - o.x, (c0.y + z + .5) * C - o.z); if ce.length() > R + 23. or plat > .5 and ce.length() > 30. and ce.normalized().dot(p2) < -.25: continue
		var a: Variant = _x.get(c0 + Vector2i(x, z)); if a == null: continue
		for j: int in a:
			var q := j * 16; var u := _t[q + 3] - o.x; var w := _t[q + 11] - o.z; var y := _t[q + 7] - o.y; var r := sqrt(u * u + w * w + y * y); var g := int(_t[q + 15]); if r > LOIN[g] * portee: continue
			if g < 7 and r < 34.: pr.append([r, q])
			if r > 13. and plat > .5 and u * p2.x + w * p2.y < -7. - .1 * r: continue
			if r < PRES[g] * portee: l[g * 2].append_array(_t.slice(q, q + 16))
			if r > PRES[g] * portee - 4.: l[g * 2 + 1].append_array(_t.slice(q, q + 16))
	for i in 16:
		var mm: MultiMesh = _bassins[i]; var f: PackedFloat32Array = l[i]; var n := mini(f.size() / 16, mm.instance_count); f.resize(mm.instance_count * 16); if n > 0: mm.buffer = f
		mm.visible_instance_count = n
	if not bouge: return
	pr.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in NT: _troncs[i].position = Vector3(_t[pr[i][1] + 3], _t[pr[i][1] + 7] + 2.3, _t[pr[i][1] + 11]) if i < pr.size() else _libre
