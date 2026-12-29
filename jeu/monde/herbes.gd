class_name Herbes extends Node3D
## L'herbe, les cereales et le sous-bois autour de soi : deux nappes de touffes, une serree tout pres, une plus large au-dela.
var nappes: Array[MultiMeshInstance3D] = []
func _init() -> void:
	name = "Herbes"; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := k * PI / 3.; var d := Vector3(cos(a), 0, sin(a)) * .5; var p := [-d, d, d + Vector3.UP, -d + Vector3.UP]; var u := [Vector2(.005, .995), Vector2(.995, .995), Vector2(.995, .005), Vector2(.005, .005)]
		for i: int in [0, 1, 2, 0, 2, 3]: s.set_uv(u[i]); s.add_vertex(p[i])
	var me := s.commit()
	for q: Array in [[7000, 24., 0., 1.], [9000, 74., 9., 1.35]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = q[0]; var f := PackedFloat32Array(); f.resize(int(q[0]) * 12); for i in range(0, f.size(), 12): f[i] = 1.; f[i + 5] = 1.; f[i + 10] = 1.
		mm.buffer = f; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = Bois.matiere("herbe", {"herbes": Textures.lire("mat_h"), "relief": Textures.lire("relief"), "terre": Textures.lire("terres"), "cote": q[1], "trou": q[2], "taille": q[3]}); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 800, 6000)); add_child(n); nappes.append(n)
func regler(q: int) -> void:
	for n in nappes: n.multimesh.visible_instance_count = int(n.multimesh.instance_count * [.3, .6, 1., 1.][q])
