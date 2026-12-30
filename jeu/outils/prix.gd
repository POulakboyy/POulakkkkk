extends "res://outils/balade.gd"
## Le prix de chaque matiere : on la remplace par une couleur unie et on redessine. -- --points=ville,plaine:60
func _ms() -> float:
	var m := 1e9; RenderingServer.force_draw(false)
	for i in 2: var t := Time.get_ticks_usec(); RenderingServer.force_draw(false); m = minf(m, (Time.get_ticks_usec() - t) / 1000.)
	return m
func _ready() -> void:
	RenderingServer.render_loop_enabled = false   # dessin a la demande seulement
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; Reglages.d.qualite = int(o.get("qualite", "2")); Reglages.appliquer(get_viewport(), J); get_viewport().msaa_3d = 0; P._entrer(); await att(1.2); P.hud._duree = 0.; var m := J.decor.monde; var cam := Camera3D.new(); cam.far = J.joueur.cam.far; cam.fov = 75.; add_child(cam); var plat := Shader.new(); plat.code = "shader_type spatial; render_mode unshaded; void fragment() { ALBEDO = vec3(.2, .3, .1); }"; var env := J.decor.env
	for pt: String in o.get("points", "ville,plaine:60").split(","):
		var q := pt.split(":"); var a := Vector3(-3, 1.7, 4.); var b := Vector3(1.6, 1, -3)
		if q[0] == "rue": a = Vector3(20, 1.7, 19); b = Vector3(-40, 1, 20)
		elif q[0] == "ville": a = Vector3(-211, m.infos.plaine + 1.7, -1040); b = a + Vector3(0, 0, 30)
		elif q.size() > 1: var l: Array = m.infos.routes[q[0]].p; var i := mini(int(q[1]), l.size() - 6); a = Vector3(l[i][0], l[i][1] + 1.8, l[i][2]); b = Vector3(l[i + 5][0], l[i + 5][1] + 1.6, l[i + 5][2])
		J.joueur.global_position = a + (b - a).normalized() * 3.6 + Vector3(.9, -1.6, 0); J.joueur.velocity = Vector3.ZERO; cam.look_at_from_position(a, b); cam.make_current(); m.bois._dt = 1.; for i in 3: await get_tree().process_frame
		_ms(); var tout := _ms(); var r := ["%s : %d ms" % [pt, tout]]
		for k: String in ["sol", "route", "rue", "bati"]: var s: Shader = m.mats[k].shader; m.mats[k].shader = plat; r.append("%s %d" % [k, tout - _ms()]); m.mats[k].shader = s
		m.herbes.visible = false; r.append("herbes %d" % (tout - _ms())); m.herbes.visible = true; m.bois.visible = false; r.append("arbres %d" % (tout - _ms())); m.bois.visible = true
		env.glow_enabled = false; r.append("halo %d" % (tout - _ms())); env.glow_enabled = true; env.background_mode = Environment.BG_COLOR; r.append("ciel %d" % (tout - _ms())); env.background_mode = Environment.BG_SKY
		P.hud.visible = false; r.append("hud %d" % (tout - _ms())); P.hud.visible = true; P.nettete.visible = false; r.append("nettete %d" % (tout - _ms())); P.nettete.visible = true
		m.visible = false; r.append("toute la carte %d" % (tout - _ms())); m.visible = true; RenderingServer.viewport_set_disable_3d(get_viewport().get_viewport_rid(), true); r.append("3D %d" % (tout - _ms())); RenderingServer.viewport_set_disable_3d(get_viewport().get_viewport_rid(), false); print("   ".join(r))
	get_tree().quit()
