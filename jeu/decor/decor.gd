class_name Decor extends Node3D
## La villa : trois maillages, leurs matieres, les collisions, le ciel. Tout l'eclairage est deja calcule.
const DOS := "res://donnees/"
const NUANCES: PackedVector4Array = [Vector4(1.10, 1.16, 1.24, .74), Vector4(1, 1, 1, .85), Vector4(1.26, 1.24, 1.20, .80), Vector4(1, 1, 1, .9), Vector4(1.12, 1.12, 1.12, .82), Vector4(1, 1, 1, 1), Vector4(1.00, 1.08, 1.12, .66), Vector4(1.06, 1.04, 1.02, .8), Vector4(1.20, 1.18, 1.12, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1),
	Vector4(1, 1, 1, 1), Vector4(1.12, 1.08, 1.02, .8), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1.12, 1.1, 1.1, .85), Vector4(1, 1, 1, .84), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1.05, 1.05, 1.05, .8), Vector4(1, 1, 1, 1),
	Vector4(1.75, 1.85, 1.30, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1), Vector4(1, 1, 1, 1)]   # chevron, chene, noyer, chenegris, poutre, parquet, brique, brique blanche, platre...
var monde: Monde; var ciel: Ciel; var murs: Array[ShaderMaterial] = []; var materiaux: Array[ShaderMaterial] = []; var infos := {}; var env := Environment.new()

func _init() -> void:
	var b := FileAccess.get_file_as_bytes(DOS + "villa.bin"); var n := b.decode_s32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	infos = JSON.parse_string(FileAccess.get_file_as_string(DOS + "villa.json"))
	for k: String in ["surf", "obj_mat", "obj_mod"]:
		var m := ShaderMaterial.new(); m.shader = load("res://decor/mur.gdshader" if k == "surf" else "res://decor/objet.gdshader"); var t := "mod" if k == "obj_mod" else "mat"
		m.set_shader_parameter("ta", Textures.lire(t + "_a")); m.set_shader_parameter("tb", Textures.lire(t + "_b"))
		if k == "surf": m.set_shader_parameter("lum", Textures.lire("lum")); m.set_shader_parameter("dir", Textures.lire("dir"))
		m.set_shader_parameter("nuance", NUANCES); reflets(m); materiaux.append(m); murs.append(m)
		for c: String in h:
			if c.begins_with(k + "_"): var mi := Objets.piece(maille(b, 4 + n + int(h[c].o), int(h[c].nv), int(h[c].ni), k == "surf", true, Allege.niveaux("villa", c)), m); mi.name = c; add_child(mi)
	_jonc(); _collisions(); _ciel(); monde = Monde.new(); add_child(monde)

static func reflets(m: ShaderMaterial) -> void:
	m.set_shader_parameter("lut", Textures.lire("lut"))
	for c: String in ["salon", "bar", "dehors", "rue"]: m.set_shader_parameter("cube_" + c, Textures.lire("cube_" + c))

static func couleurs(c: PackedByteArray) -> PackedColorArray:   # octets -> couleurs, par le convertisseur d'images : cent fois plus vite qu'une boucle
	var n := c.size() / 4; var h := ceili(n / 1024.); var x := c.duplicate(); x.resize(1024 * h * 4); var i := Image.create_from_data(1024, h, false, Image.FORMAT_RGBA8, x); i.convert(Image.FORMAT_RGBAF); return i.get_data().slice(0, n * 16).to_color_array()
func maille(b: PackedByteArray, o: int, nv: int, ni: int, surf: bool, cartes := true, lods := {}) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	var p := [o]; var prendre := func(t: int) -> PackedByteArray: var r := b.slice(p[0], p[0] + nv * t); p[0] += nv * t; return r
	a[Mesh.ARRAY_VERTEX] = prendre.call(12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = prendre.call(12).to_vector3_array(); a[Mesh.ARRAY_TANGENT] = prendre.call(16).to_float32_array(); a[Mesh.ARRAY_TEX_UV] = prendre.call(8).to_vector2_array()
	if surf: a[Mesh.ARRAY_TEX_UV2] = prendre.call(8).to_vector2_array()
	var c: PackedByteArray = prendre.call(4); var col := couleurs(c)
	for i in (nv if cartes and surf else 0):
		var k := i * 4; var x := c[k]; var y := c[k + 1]; var z := c[k + 2]
		if absi(y - 142) < 4 and absi(z - 92) < 4 and absi(x - 34) < 8: x = 17; y = 84; z = 58      # les tapis de jeu, plus profonds : on y passe la soiree le nez dessus
		elif absi(z - 176) < 5 and absi(y - 98) < 5 and absi(x - 42) < 9: x = 24; y = 56; z = 104
		col[i] = Color8(x, y, z, c[k + 3])
	a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_CUSTOM0] = prendre.call(4 if surf else 16).to_float32_array(); var f := (Mesh.ARRAY_CUSTOM_R_FLOAT if surf else Mesh.ARRAY_CUSTOM_RGBA_FLOAT) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var ix := b.slice(p[0], p[0] + ni * 4).to_int32_array(); a[Mesh.ARRAY_INDEX] = ix if surf or not cartes else _debarrasser(a[Mesh.ARRAY_VERTEX], ix, a[Mesh.ARRAY_CUSTOM0]); var m := ArrayMesh.new()
	for e: float in (lods if cartes else {}): lods[e] = _debarrasser(a[Mesh.ARRAY_VERTEX], lods[e], a[Mesh.ARRAY_CUSTOM0])
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, f); return m

func _debarrasser(v: PackedVector3Array, ix: PackedInt32Array, mt: PackedFloat32Array) -> PackedInt32Array:   # cartes et jetons figes sur les tapis : les vrais les remplacent
	var pose := PackedByteArray(); pose.resize(v.size())
	for i in v.size():
		if int(mt[i * 4]) >> 19 in [10, 18] and v[i].y > .745 and v[i].y < .770: var w := Vector2((v[i].x - 1.) / 1.235, (v[i].z - 1.7) / .635).length(); pose[i] = 1 if w > 1.0 and w < 1.09 else 0   # le jonc de laiton et le chant du feutre, noyes sous le cuir : ils affleuraient en tirets noirs
		if int(mt[i * 4]) >> 19 != 21: continue   # les matieres a photo (cuir, bois, laiton) restent
		var q := v[i]
		if q.y > .7645 and q.y < .90: var x := (q.x - 1.) / 1.235; var z := (q.z - 1.7) / .635; pose[i] = 1 if x * x + z * z < 1. else 0
		if pose[i] == 0 and q.y > .8645 and q.y < 1.0: var x := (q.x - 5.3) / 1.02; var z := (q.z - 3.1) / .86; pose[i] = 1 if x * x + z * z < 1. and z < .06 else 0
		if pose[i] == 0 and q.y > .756 and q.y < .7705: var w := Vector2((q.x - 1.) / 1.21, (q.z - 1.7) / .61).length(); pose[i] = 1 if absf(w - 1.) < .012 else 0
	var r := PackedInt32Array(); r.resize(ix.size()); var n := 0
	for i in range(0, ix.size(), 3):
		if pose[ix[i]] + pose[ix[i + 1]] + pose[ix[i + 2]] < 3: r[n] = ix[i]; r[n + 1] = ix[i + 1]; r[n + 2] = ix[i + 2]; n += 3
	r.resize(n); return r

func _jonc() -> void:   # filet de laiton incruste dans le feutre du poker, a la place du sillon qui se lisait en pointilles
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 193:
		var a := TAU * i / 192.; var d := Vector2(cos(a), sin(a))
		for e: float in [-.011, .011]: s.set_normal(Vector3(d.x * signf(e) * .5, 1, d.y * signf(e) * .5).normalized()); s.add_vertex(Vector3(d.x * (1.21 + e), 0, d.y * (.61 + e)))
	var r := Objets.piece(s.commit(), Objets.matiere("vivant", {"teinte": Color("c79a4a"), "rug": .34, "metal": 1.})); r.position = Vector3(1., .7682, 1.7); add_child(r)

func _collisions() -> void:
	var s := StaticBody3D.new(); s.name = "solide"; add_child(s)
	for c: Array in infos.col:
		var f := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(c[1][0], c[1][2], c[1][1]) * 2.0; f.shape = x; f.position = Vector3(c[0][0], c[0][2], -c[0][1]); f.rotation.y = c[2]
		if absf(c[0][0]) < .1 and absf(c[0][1] - 11.4) < .1: continue   # le bassin : on peut s'y baigner
		if [Vector2(9.7, 7.6), Vector2(10.5, 9.3), Vector2(7.8, 11.4), Vector2(11, 11)].any(func(o: Vector2) -> bool: return o.distance_to(Vector2(c[0][0], c[0][1])) < .35): continue   # la terrasse s'ouvre sur l'allee
		if absf(c[0][0]) < .1 and absf(c[0][1] + 5.1) < .05:   # le mur de la rue, perce pour la porte
			for m: Array in [[-4.93, 3.27, 1.75, 3.5], [3.83, 4.37, 1.75, 3.5], [-1.1, .56, 2.83, 1.34]]: var g := CollisionShape3D.new(); var y := BoxShape3D.new(); y.size = Vector3(float(m[1]) * 2., m[3], .32); g.shape = y; g.position = Vector3(m[0], m[2], 5.12); s.add_child(g)
			continue
		s.add_child(f)
	for d: Array in [[Vector3(0, -.5, 0), Vector3(16, 1, 10)], [Vector3(0, -.5, -7), Vector3(22, 1, 4)], [Vector3(-8, -.5, -11.4), Vector3(6, 1, 4.8)], [Vector3(8, -.5, -11.4), Vector3(6, 1, 4.8)], [Vector3(0, -.5, -15.4), Vector3(22, 1, 3.2)], [Vector3(0, -2., -11.4), Vector3(10, 1, 4.8)], [Vector3(0, -.75, -9.0), Vector3(10, 1.5, .1)], [Vector3(0, -.75, -13.8), Vector3(10, 1.5, .1)]]:
		var f := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = d[1]; f.shape = x; f.position = d[0]; s.add_child(f)

func _ciel() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://decor/ciel.gdshader"); m.set_shader_parameter("lut", Textures.lire("lut")); m.set_shader_parameter("fil", Textures.lire("fil")); ciel = Ciel.new(); ciel.mat = m; add_child(ciel)
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var fond := Objets.piece(q, m); fond.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5); fond.name = "fond"; m.render_priority = 100; ciel.add_child(fond)   # le ciel est un carre au fond, pas le ciel du moteur : lui laissait des pixels noirs au bord des feuilles
	env.background_mode = Environment.BG_COLOR; ciel.env = env; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true; env.glow_intensity = .8; env.glow_bloom = 0.; env.glow_hdr_threshold = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)

func ombres(a: PackedVector4Array, b: PackedVector4Array, tailles: PackedInt32Array) -> void:
	var gc := PackedVector4Array(); var gn: Array[Vector2i] = []; var i := 0; var vue := get_viewport().get_camera_3d()
	for n in tailles:   # une sphere d'influence par personnage ou ballon ; hors du champ, on l'oublie
		var c := Vector3.ZERO; var r := 0.
		for x in range(i, i + n): c += (Vector3(a[x].x, a[x].y, a[x].z) + Vector3(b[x].x, b[x].y, b[x].z)) / (2. * n)
		for x in range(i, i + n): r = maxf(r, a[x].w)
		var R := .9 + r * 3.2 if n > 1 else r * 5.; var dedans := true
		if vue != null:
			for pl in vue.get_frustum(): if pl.distance_to(c) > R: dedans = false
		if dedans and gn.size() < 11: gc.append(Vector4(c.x, c.y, c.z, R * R)); gn.append(Vector2i(i, i + n))
		i += n
	for m in materiaux: m.set_shader_parameter("nb_gr", gn.size()); m.set_shader_parameter("gr_c", gc); m.set_shader_parameter("gr_n", gn); m.set_shader_parameter("cap_a", a); m.set_shader_parameter("cap_b", b)
