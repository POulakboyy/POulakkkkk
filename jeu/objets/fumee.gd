class_name Fumee extends MultiMeshInstance3D
## Fumee de cigarette et de cigare : volutes qui montent, s'etalent et se dissipent.
const N := 140
var p := PackedVector3Array(); var v := PackedVector3Array(); var t := PackedFloat32Array(); var d := PackedFloat32Array(); var a := PackedFloat32Array(); var r := PackedFloat32Array(); var k := 0; var vent := Vector3(.04, 0, -.03)
func _init() -> void:
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); multimesh.mesh = q; multimesh.instance_count = N; material_override = Objets.matiere("fumee"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; multimesh.physics_interpolation_quality = 0; custom_aabb = AABB(Vector3(-14, -2, -18), Vector3(28, 8, 26)); cast_shadow = SHADOW_CASTING_SETTING_OFF
	p.resize(N); v.resize(N); t.resize(N); d.resize(N); a.resize(N); r.resize(N)
	for i in N: multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
func souffler(ou: Vector3, vit: Vector3, taille: float, duree: float, densite: float) -> void: var i := k % N; k += 1; p[i] = ou; v[i] = vit; t[i] = 0.; d[i] = duree; a[i] = densite; r[i] = taille
func _process(dt: float) -> void:
	for i in N:
		if d[i] <= 0.: continue
		t[i] += dt; var u := t[i] / d[i]
		if u >= 1.: d[i] = 0.; multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); continue
		v[i] = v[i].lerp(Vector3(sin(t[i] * 2.1 + i) * .06, .17, cos(t[i] * 1.7 + i * 2.) * .06) + vent, 1. - exp(-dt * 1.9)); p[i] += v[i] * dt; multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * r[i] * (1. + 7. * pow(u, .7))), p[i])); multimesh.set_instance_custom_data(i, Color(t[i], fposmod(i * .618, 1.), a[i] * minf(u * 14., 1.) * pow(1. - u, 1.6), 0))
