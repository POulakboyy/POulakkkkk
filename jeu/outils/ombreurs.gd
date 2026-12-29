extends Node3D
## Compile chaque shader sur une vraie surface et dit lequel echoue. godot --path jeu outils/ombreurs.tscn
func _ready() -> void:
	var n := 0; var c := Camera3D.new(); add_child(c)
	for d: String in ["decor", "monde", "objets", "perso", "eau", "menu", "maison", "jeux", "hud"]:
		if not DirAccess.dir_exists_absolute("res://" + d): continue
		for f in DirAccess.get_files_at("res://" + d):
			if f.get_extension() != "gdshader": continue
			var s: Shader = load("res://%s/%s" % [d, f]); print("- ", d, "/", f)
			if s.code.contains("shader_type spatial"): var m := ShaderMaterial.new(); m.shader = s; var i := MeshInstance3D.new(); i.mesh = QuadMesh.new(); i.material_override = m; i.position = Vector3(0, 0, -3); add_child(i); n += 1
	for k in 3: await get_tree().process_frame
	print("ok ", n); get_tree().quit()
