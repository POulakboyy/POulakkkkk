class_name Bois extends Node3D
## Tous les arbres de la grande carte. Autour de soi des arbres complets, un peu plus loin les memes alleges, au-dela une image de chacun prise du bon cote. Ranges par cases de 16 m deja pretes : en roulant on ne change que les cases, jamais arbre par arbre. Et de vrais troncs contre lesquels on se cogne.
const PRES := [28., 28., 28., 28., 28., 24., 28., 20.]; const LOIN := [74., 74., 74., 74., 74., 74., 74., 44.]; const C := 16.; const NT := 40
var _cases := {}; var _bassins: Array[MultiMesh] = []; var _cles := PackedInt64Array(); var _mats: Array[ShaderMaterial] = []; var _p := Vector3(1e9, 0, 0); var _d := Vector3.FORWARD; var _dt := 0.; var essences: Array; var _troncs: Array[StaticBody3D] = []; var _tenus := {}; var _pt := Vector3(1e9, 0, 0); var portee := 1.; var nb := 0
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
	name = "Bois"; var c := charger(); essences = c.essences; var r := RandomNumberGenerator.new(); r.seed = 5; var cases := {}; nb = v.size() / 5
	for j in nb:
		var i := j * 5; var g := int(v[i + 4]); var h := v[i + 3]; var la := r.randf_range(.88, 1.12); var an := r.randf() * TAU; var s := sin(an) * h; var k := cos(an) * h; var b := r.randf_range(.80, 1.12); var ch := r.randf_range(-.10, .13)
		if g < 4 and r.randf() < .07: ch = r.randf_range(.25, .5); b *= 1.1   # quelques-uns jaunissent
		var x := v[i]; var y := v[i + 1]; var w := v[i + 2]; var c0 := b * (1. + ch); var c2 := b * (1. - ch * .7); var q := Vector2i(floori(x / C), floori(w / C))
		if not _cases.has(q): _cases[q] = {"h": hash(q), "g": {}, "t": PackedVector3Array()}
		var ca: Dictionary = _cases[q]; if not ca.g.has(g): ca.g[g] = PackedFloat32Array()
		ca.g[g].append_array(PackedFloat32Array([k * la, 0, s * la, x, 0, h, 0, y, -s * la, 0, k * la, w, c0, b, c2, g])); if g < 7: ca.t.append(Vector3(x, y + 2.3, w))
		var z := Vector2i(floori(x / 280.), floori(w / 280.)); if not cases.has(z): cases[z] = PackedFloat32Array()
		cases[z].append_array(PackedFloat32Array([la, 0, 0, x, 0, 1, 0, y, 0, 0, 1, w, c0, b, c2, 1., g, an, h, LOIN[g]]))
	var ram := Textures.lire("mat_r"); _cles.resize(16)
	for g in 8:
		for l in 2:
			var m := matiere("arbre", {"ram": ram, "de": 0. if l == 0 else PRES[g], "a": PRES[g] if l == 0 else LOIN[g], "fondu": 4. if l == 0 else 7.}); _mats.append(m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = c["%s_%s" % [essences[g].nom, "gp"[l]]]; mm.instance_count = 40 if l == 0 else 240; mm.visible_instance_count = 0
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 600, 6000)); add_child(n); _bassins.append(mm)
	var ml := matiere("lointain", {"imp": Textures.lire("imp"), "imn": Textures.lire("imn"), "cadres": PackedVector4Array(essences.map(func(e: Dictionary) -> Vector4: return Vector4(e.cadre[0], e.cadre[1], e.cadre[2], 0)))}); _mats.append(ml); var quad := QuadMesh.new()
	for z: Vector2i in cases:
		var f: PackedFloat32Array = cases[z]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = quad; mm.instance_count = f.size() / 20; mm.buffer = f; var bo := AABB(Vector3(f[3], f[7], f[11]), Vector3.ZERO); for i in range(0, f.size(), 20): bo = bo.expand(Vector3(f[i + 3], f[i + 7], f[i + 11]))
		bo = bo.grow(8.); bo.size.y += 8.; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = ml; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = bo; n.visibility_range_end = 1900.; add_child(n)
	var y := CylinderShape3D.new(); y.radius = .3; y.height = 5.
	for i in NT:   # chacun son corps : deplacer une piece du grand sol obligerait la physique a le remonter en entier
		var s := CollisionShape3D.new(); s.shape = y; var t := StaticBody3D.new(); t.name = "Tronc"; t.collision_layer = corps.collision_layer; t.collision_mask = corps.collision_mask; t.position = Vector3(i * 2., -900, 0); t.add_child(s); add_child(t); _troncs.append(t)
func regler(q: int) -> void:   # portee des arbres complets selon la machine
	portee = [.5, .75, 1., 1.25][q]; for g in 8: for l in 2: _mats[g * 2 + l].set_shader_parameter("de", 0. if l == 0 else PRES[g] * portee); _mats[g * 2 + l].set_shader_parameter("a", (PRES[g] if l == 0 else LOIN[g]) * portee)
	_mats[16].set_shader_parameter("portee", portee); _p.x = 1e9; _cles.fill(-1)
func _process(dt: float) -> void:
	_dt += dt; var cam := get_viewport().get_camera_3d(); if cam == null or not is_visible_in_tree(): return
	var o := to_local(cam.global_position); var d := -cam.global_basis.z; if o.distance_squared_to(_pt) > 9.: _pt = o; _planter(o)
	if _dt < .5 and o.distance_squared_to(_p) < 5. and d.dot(_d) > .975: return
	_dt = 0.; _p = o; _d = d; var R := 74. * portee; var p2 := Vector2(d.x, d.z); var plat := p2.length(); p2 /= maxf(plat, .01); var c0 := Vector2i(floori(o.x / C), floori(o.z / C)); var k := ceili(R / C); var vues: Array[Dictionary] = []; var cle := PackedInt64Array(); cle.resize(16); var pres := []; for g in 8: pres.append(PackedFloat32Array())
	for x in range(-k, k + 1): for z in range(-k, k + 1):
		var a: Variant = _cases.get(c0 + Vector2i(x, z)); if a == null: continue
		var ce := Vector2((c0.x + x + .5) * C - o.x, (c0.y + z + .5) * C - o.z); var l := ce.length(); if l > R + 11.4 or plat > .5 and l > 22. and ce.dot(p2) < -.12 * l - 11.4: continue
		vues.append(a); for g: int in a.g: cle[g * 2 + 1] = cle[g * 2 + 1] * 31 + a.h
		if l > 28. * portee + 11.4: continue
		for g: int in a.g:   # les arbres complets, un par un : ils sont peu nombreux et lourds
			var f: PackedFloat32Array = a.g[g]; var m: float = PRES[g] * portee; for q in range(0, f.size(), 16):
				var u := f[q + 3] - o.x; var w := f[q + 11] - o.z; var y := f[q + 7] - o.y; if u * u + w * w + y * y < m * m: pres[g].append_array(f.slice(q, q + 16)); cle[g * 2] = cle[g * 2] * 31 + int(f[q + 3] * 64.) + int(f[q + 11] * 64.) * 7919
	for g in 8:
		if cle[g * 2] != _cles[g * 2]: _remplir(g * 2, pres[g])
		if cle[g * 2 + 1] == _cles[g * 2 + 1]: continue
		var f := PackedFloat32Array(); for a in vues: if a.g.has(g): f.append_array(a.g[g])
		_remplir(g * 2 + 1, f)
	_cles = cle
func _remplir(i: int, f: PackedFloat32Array) -> void:
	var mm := _bassins[i]; var n := f.size() / 16; if n > mm.instance_count: mm.instance_count = n + n / 3
	if n > 0: f.resize(mm.instance_count * 16); mm.buffer = f
	mm.visible_instance_count = n
func _planter(o: Vector3) -> void:   # un tronc solide a la place de chacun des arbres les plus proches ; ceux qui n'ont pas change ne bougent pas
	var c0 := Vector2i(floori(o.x / C), floori(o.z / C)); var l := []
	for x in range(-2, 3): for z in range(-2, 3):
		var a: Variant = _cases.get(c0 + Vector2i(x, z)); if a != null: for q: Vector3 in a.t: var d := q.distance_squared_to(o); if d < 1156.: l.append([d, q])
	if l.size() > NT: l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); l.resize(NT)
	var garde := {}; for e: Array in l: garde[e[1]] = true
	var libres: Array[StaticBody3D] = []; for t in _troncs: if not garde.has(t.position): libres.append(t); _tenus.erase(t.position)
	for q: Vector3 in garde: if not _tenus.has(q): var t: StaticBody3D = libres.pop_back(); t.position = q; _tenus[q] = true
	for t in libres: if t.position.y > -800.: t.position = Vector3(t.get_index() * 2., -900, 0)
