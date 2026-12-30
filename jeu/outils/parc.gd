extends Node3D
## Vitrine des engins, sans charger le jeu. -- --sortie=dossier --quoi=bulle,muscle --vue=avant,cote,arriere,haut --peint=0
const VUES := {"avant": [Vector3(-.80, .42, 1.25), Vector3(0, -.05, .05)], "cote": [Vector3(1.5, .26, .05), Vector3(0, -.05, 0)], "arriere": [Vector3(.85, .50, -1.25), Vector3(0, -.05, 0)], "haut": [Vector3(-.45, 1.2, -.75), Vector3(0, -.15, .05)], "face": [Vector3(0, .12, 1.7), Vector3(0, -.05, 0)]}
func _ready() -> void:
	var o := {}; for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.32, .30, .34); add_child(env)
	var sol := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); sol.mesh = pm; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(.22, .21, .23); sol.material_override = sm; add_child(sol)
	var c := Camera3D.new(); c.fov = 30.; add_child(c); c.make_current(); get_viewport().msaa_3d = Viewport.MSAA_4X; var ici := Vector3(float(o.get("x", "-4.6")), 0, float(o.get("z", "22.5"))); sol.position = ici
	for g: String in o.quoi.split(","):
		var inf := Vehicule.maille(g); var n := Node3D.new(); add_child(n); n.position = ici; var m := (Objets.matiere("vehicule", {}) as ShaderMaterial).duplicate() as ShaderMaterial; Vehicule.peindre(m, int(o.get("peint", "0"))); m.set_shader_parameter("feux", .6); n.add_child(Objets.piece(inf.m.caisse, m))
		var bo: AABB = (inf.m.caisse as Mesh).get_aabb(); if inf.m.has("vitre"): n.add_child(Objets.piece(inf.m.vitre, Objets.matiere("vitre")))
		if inf.m.has("fourche"): var f := Objets.piece(inf.m.fourche, m); n.add_child(f); f.position = Vehicule.V(inf.fourche)
		if inf.m.has("volant"): var v := Objets.piece(inf.m.volant, m); n.add_child(v); v.position = Vehicule.V(inf.volant); v.rotation.x = float(inf.get("incl", .42))
		for q: Array in inf.roues: var w := Objets.piece(inf.m[str(q[4]) if q.size() > 4 else "roue"], m); n.add_child(w); w.position = Vehicule.V(q)
		var ce := ici + Vector3(0, bo.get_center().y * .8, 0); var l := bo.size.length() * 1.12
		for k: String in str(o.get("vue", "avant,cote,arriere,haut")).split(","):
			var v: Array = VUES[k]; c.look_at_from_position(ce + (v[0] as Vector3) * l * .62, ce + Vector3.ZERO); for i in 2: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/p_%s_%s.jpg" % [o.sortie, g, k], .93)
		n.queue_free()
	get_tree().quit()
