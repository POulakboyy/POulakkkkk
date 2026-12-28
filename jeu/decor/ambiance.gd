class_name Ambiance extends Node3D
## Ce qui bouge tout seul dehors : la fumee des cheminees, les papillons autour des lampes, les flaques.
const FLAQUES := [[9.5, 17.2, 1.7, .55], [-19., 20.3, 2.2, .6], [33., 16.4, 1.5, .5], [54., 28.5, .7, 1.8], [-58., 47., .8, 2.1], [-15., 57.2, 2.4, .7], [22., 59.6, 1.8, .6], [45., 57., 1.4, .5], [-1.5, 21.3, 1.1, .4]]
static func flaques(q: Quartier) -> void:
	var s := ShaderMaterial.new(); s.shader = load("res://decor/flaque.gdshader"); s.set_shader_parameter("lut", Textures.lire("lut")); s.set_shader_parameter("ciel", Textures.lire("ciel")); s.render_priority = -1; var l := PackedVector4Array()
	for g: Array in q.infos.glow: if float(g[1]) == 1.5 and l.size() < 26: l.append(Vector4(g[0][0], g[0][2], -float(g[0][1]), 1.))
	s.set_shader_parameter("nb", l.size()); l.resize(26); s.set_shader_parameter("lampes", l)
	for f: Array in FLAQUES: var p := PlaneMesh.new(); p.size = Vector2(f[2], f[3]) * 2.9; var n := Objets.piece(p, s); n.position = Vector3(f[0], -.096, f[1]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = 60.; q.add_child(n)
static func poser(q: Quartier) -> void:
	flaques(q); var l := []; for f: Array in q.infos.fumees: for i in 9: l.append([Vector3(f[0], f[2], -float(f[1])), Color(0, i / 9. + float(f[0]) * .013, randf(), 1.)])
	for g: Array in q.infos.glow: if float(g[1]) > 1.2 and g[0][2] < 5.: for i in 6: l.append([Vector3(g[0][0], g[0][2] - .1, -float(g[0][1])), Color(1, randf(), randf(), 1.)])
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = QuadMesh.new(); m.instance_count = l.size(); for i in l.size(): m.set_instance_transform(i, Transform3D(Basis(), l[i][0])); m.set_instance_custom_data(i, l[i][1])
	var n := MultiMeshInstance3D.new(); n.multimesh = m; var s := ShaderMaterial.new(); s.shader = load("res://decor/ambiance.gdshader"); s.set_shader_parameter("lut", Textures.lire("lut")); s.render_priority = 2; n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-90, -1, -20), Vector3(180, 30, 110)); q.add_child(n); q.halos.visibility_changed.connect(func() -> void: n.visible = q.halos.visible)
