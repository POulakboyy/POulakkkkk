extends Node3D
## Qui pese combien : triangles par famille, dans le salon. -- --sans-auto --fenetre
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; var P: Node3D = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	var s := {}
	for n: Node in P.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if m == null or not n.is_visible_in_tree(): continue
		var t := 0
		for i in m.get_surface_count(): var a := m.surface_get_arrays(i); t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null and a[Mesh.ARRAY_INDEX].size() > 0 else a[Mesh.ARRAY_VERTEX].size()) / 3
		if n is MultiMeshInstance3D: t *= n.multimesh.instance_count if n.multimesh.visible_instance_count < 0 else n.multimesh.visible_instance_count
		var k := str(P.get_path_to(n)).get_slice("/", 0) + "/" + str(P.get_path_to(n)).get_slice("/", 1) + "/" + str(P.get_path_to(n)).get_slice("/", 2); s[k] = s.get(k, 0) + t
	var l := s.keys(); l.sort_custom(func(a: String, b: String) -> bool: return s[a] > s[b])
	for k: String in l.slice(0, 26): print("%8d  %s" % [s[k], k])
	get_tree().quit()
