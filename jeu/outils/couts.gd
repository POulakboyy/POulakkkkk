extends Node3D
## Ce que coute chaque element d une image : on l eteint, on remesure. -- --sans-auto --fenetre --lieu=0
var P: Node3D; var J: Jeu
const LIEUX := [[0., -1., 0., -.12], [0., -6.5, 3.14, -.15], [0., 14., 3.14, 0.]]
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; Reglages.d.qualite = 2; P.menu.porte.survol = -1; P._entrer(); await get_tree().create_timer(1.6).timeout
	var li := 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("--lieu="): li = int(a.substr(7))
	var l: Array = LIEUX[li]; J.joueur.aller(Transform3D(Basis(Vector3.UP, l[2]), Vector3(l[0], .02, l[1]))); J.joueur.cap = l[2]; J.joueur.lacet = l[2] + PI; J.joueur.tangage = l[3]; await get_tree().create_timer(.7).timeout
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED; get_viewport().scaling_3d_scale = 1.
	var env: Environment = get_world_3d().environment if get_world_3d().environment else get_viewport().find_world_3d().environment
	for w in find_children("*", "WorldEnvironment", true, false): env = w.environment
	if "--crans" in OS.get_cmdline_user_args():
		await _mesure("chauffe")
		for q in 4: Reglages.d.qualite = q; Reglages.appliquer(get_viewport(), J); get_viewport().msaa_3d = Viewport.MSAA_DISABLED; await _mesure("qualite %d" % q)
		get_tree().quit(); return
	await _mesure("chauffe"); var base := await _mesure("tout")
	var v := get_viewport(); v.scaling_3d_scale = .5; await _mesure("4x moins de pixels", base); v.scaling_3d_scale = 1.
	env.glow_enabled = false; await _mesure("sans halo", base); env.glow_enabled = true
	var pm := env.sky.process_mode; env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL; await _mesure("ciel incremental", base); env.sky.process_mode = pm
	env.background_mode = Environment.BG_COLOR; await _mesure("sans ciel", base); env.background_mode = Environment.BG_SKY
	for g in J.gens: g.p.visible = false
	await _mesure("sans personnages", base)
	for g in J.gens: g.p.visible = true
	P.hud.visible = false; await _mesure("sans HUD", base); P.hud.visible = true
	J.quartier.visible = false; await _mesure("sans quartier", base); J.quartier.visible = true
	for n in ["decor", "eau", "maison", "garage", "tables"]:
		var x: Variant = J.get(n)
		if x is Node3D: x.visible = false; await _mesure("sans " + n, base); x.visible = true
	get_tree().quit()
func _mesure(n: String, base := 0.) -> float:
	RenderingServer.render_loop_enabled = true; var t := 0; var k := 3
	for i in k + 1:
		await get_tree().process_frame; await RenderingServer.frame_post_draw
		if i == 0: get_viewport().get_texture().get_image(); t = Time.get_ticks_usec()
	get_viewport().get_texture().get_image(); var d := (Time.get_ticks_usec() - t) / 1000. / k; RenderingServer.render_loop_enabled = false
	print("%-18s %7.0f ms  %s  objets %d  appels %d  triangles %d" % [n, d, "%+.0f %%" % ((d - base) / base * 100.) if base > 0. else "", RenderingServer.get_rendering_info(0), RenderingServer.get_rendering_info(2), RenderingServer.get_rendering_info(1)]); return d
