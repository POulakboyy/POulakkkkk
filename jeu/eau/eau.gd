class_name Eau extends Node3D
## Surface du bassin : ondes simulees sur la carte graphique, ecume, gouttes et caustiques.
const T := Vector2i(256, 124); const Y := -.12
var vues: Array[SubViewport] = []; var pas_mat: Array[ShaderMaterial] = []; var tour := 0; var m := ShaderMaterial.new(); var decor: Decor; var file: Array[Vector4] = []; var actif := true
var mm := MultiMesh.new(); var g_p := PackedVector3Array(); var g_v := PackedVector3Array(); var g_t := PackedFloat32Array(); var g_i := 0

func _init(d: Decor) -> void:
	decor = d
	for i in 2:
		var v := SubViewport.new(); v.size = T; v.use_hdr_2d = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; var c := ColorRect.new(); c.size = T; var s := ShaderMaterial.new(); s.shader = load("res://eau/ondes.gdshader"); c.material = s; v.add_child(c); add_child(v); vues.append(v); pas_mat.append(s)
	for i in 2: pas_mat[i].set_shader_parameter("avant", vues[1 - i].get_texture())
	var pl := PlaneMesh.new(); pl.size = Vector2(10, 4.8); pl.subdivide_width = 95; pl.subdivide_depth = 47; var mi := MeshInstance3D.new(); mi.mesh = pl; mi.position = Vector3(0, Y, -11.4); m.shader = load("res://eau/eau.gdshader"); Decor.reflets(m); m.set_shader_parameter("houle", Textures.lire("houle")); m.set_shader_parameter("fil", Textures.lire("fil")); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	for x in d.materiaux: x.set_shader_parameter("caust", Textures.lire("caustique"))
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = 160; var mg := MultiMeshInstance3D.new(); mg.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mg.multimesh = mm; var gm := ShaderMaterial.new(); gm.shader = load("res://eau/goutte.gdshader"); mg.material_override = gm; mg.custom_aabb = AABB(Vector3(-12, -2, -18), Vector3(24, 8, 20)); mg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mg)
	g_p.resize(160); g_v.resize(160); g_t.resize(160)
	for i in 160: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))

func remuer(p: Vector3, rayon: float, force: float) -> void:   # pousse la surface en un point du monde
	if absf(p.x) < 5.2 and absf(p.z + 11.4) < 2.6 and file.size() < 10: file.append(Vector4((p.x + 5.) / 10., (p.z + 13.8) / 4.8, rayon, force))

func eclabousser(p: Vector3, f: float) -> void:
	remuer(p, .34 + .22 * f, -.13 * f)
	for i in int(70 * clampf(f, .15, 1.2)):
		var a := randf() * TAU; var r := randf(); var k := g_i % 160; g_i += 1; g_p[k] = p + Vector3(cos(a), 0, sin(a)) * (.12 + .22 * r) * (.6 + f); g_v[k] = Vector3(cos(a) * (.5 + 1.5 * r), 1.6 + randf() * 3.2 * (1.15 - r * .7), sin(a) * (.5 + 1.5 * r)) * sqrt(clampf(f, .2, 1.4)); g_t[k] = 1.0

func _process(dt: float) -> void:
	if not actif: return
	tour = 1 - tour; var s := pas_mat[tour]; var l := PackedVector4Array(file); l.resize(10); s.set_shader_parameter("gouttes", l); s.set_shader_parameter("nb", file.size()); file.clear(); vues[tour].render_target_update_mode = SubViewport.UPDATE_ONCE; var t := vues[tour].get_texture(); m.set_shader_parameter("ondes", t); decor.materiaux[0].set_shader_parameter("ondes", t)
	for i in 160:
		if g_t[i] <= 0.: continue
		g_v[i].y -= 9.8 * dt; g_p[i] += g_v[i] * dt; g_t[i] -= dt * .8
		if g_p[i].y < Y and g_v[i].y < 0.:
			g_t[i] = 0.
			if randf() < .3: remuer(g_p[i], .10, -.012)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (.018 + .022 * fposmod(i * .37, 1.)) * (1. if g_t[i] > 0. else 0.)), g_p[i])); mm.set_instance_custom_data(i, Color(g_t[i], g_v[i].x, g_v[i].y, g_v[i].z))
