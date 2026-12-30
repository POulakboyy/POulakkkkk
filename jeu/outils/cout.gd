extends "res://outils/balade.gd"
## Le prix d'une image, lieu par lieu : la meilleure de sept, pour comparer deux versions. -- --points=ville,bois:60 --qualite=2
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; Reglages.d.qualite = int(o.get("qualite", "2")); Reglages.appliquer(get_viewport(), J); get_viewport().msaa_3d = 0; P._entrer(); await att(1.2); P.hud._duree = 0.; var m := J.decor.monde; var cam := Camera3D.new(); cam.far = J.joueur.cam.far; cam.fov = 75.; add_child(cam); var r := ""
	for pt: String in o.get("points", "villa,ville,bois:60,plaine:60").split(","):
		var q := pt.split(":"); var a := Vector3(-3, 1.7, 4.); var b := Vector3(1.6, 1, -3)
		if q[0] == "rue": a = Vector3(20, 1.7, 19); b = Vector3(-40, 1, 20)
		elif q[0] == "ville": a = Vector3(-211, m.infos.plaine + 1.7, -1040); b = a + Vector3(0, 0, 30)
		elif q.size() > 1: var l: Array = m.infos.routes[q[0]].p; var i := mini(int(q[1]), l.size() - 6); a = Vector3(l[i][0], l[i][1] + 1.8, l[i][2]); b = Vector3(l[i + 5][0], l[i + 5][1] + 1.6, l[i + 5][2])
		J.joueur.global_position = a + (b - a).normalized() * 3.6 + Vector3(.9, -1.6, 0); J.joueur.velocity = Vector3.ZERO; cam.look_at_from_position(a, b); cam.make_current(); for i in 4: await get_tree().process_frame
		get_tree().paused = true; RenderingServer.force_draw(false); RenderingServer.force_draw(false); var mi := 1e9; for i in 7: var t := Time.get_ticks_usec(); RenderingServer.force_draw(false); mi = minf(mi, (Time.get_ticks_usec() - t) / 1000.)
		r += "%s %d ms %dk/%d   " % [pt, mi, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]; get_tree().paused = false
	print("cout : ", r); get_tree().quit()
