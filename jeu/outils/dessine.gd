extends "res://outils/balade.gd"
## Ce qui est envoye a la carte graphique, lieu par lieu et groupe par groupe (on cache un groupe, on recompte). -- --points=corniche:10,bois:60
var ms := 0.
func _n() -> Array:   # le deuxieme dessin compte : le premier absorbe les changements
	RenderingServer.force_draw(false); var t := Time.get_ticks_usec(); RenderingServer.force_draw(false); ms = (Time.get_ticks_usec() - t) / 1000.; return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
func _ready() -> void:
	RenderingServer.render_loop_enabled = false   # on ne dessine qu'a la demande (force_draw)
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; Reglages.d.qualite = int(o.get("qualite", "2")); Reglages.appliquer(get_viewport(), J); get_viewport().msaa_3d = 0; P._entrer(); await att(1.2); P.hud._duree = 0.; var m := J.decor.monde; var cam := Camera3D.new(); cam.far = J.joueur.cam.far; cam.fov = 75.; add_child(cam)
	var gr := {}; var ajoute := func(k: String, n: Node3D) -> void: if not gr.has(k): gr[k] = []
	for n in m.get_children():
		if not n is Node3D or n is CollisionObject3D: continue
		var s := str(n.name); var k := "carte divers"
		if n is Bois: for x in n.get_children(): ajoute.call("arbres pres" if n.get_children().find(x) < 16 else "arbres loin", x); gr["arbres pres" if n.get_children().find(x) < 16 else "arbres loin"].append(x)
		if n is Bois: continue
		if n is Herbes: k = "herbes"
		elif s == "loin": k = "sol lointain"
		elif s[0] == "t" and s.length() < 8: k = "sol"
		elif s.begins_with("b_r") or s == "b_sv": k = "routes"
		elif s.begins_with("b_g"): k = "bords (glissieres)"
		elif s.begins_with("b_v"): k = "batiments ville"
		elif s.begins_with("b_m"): k = "maisons"
		ajoute.call(k, n); gr[k].append(n)
	gr["villa"] = J.decor.get_children().filter(func(n: Node) -> bool: return n is GeometryInstance3D); gr["quartier"] = [J.quartier]; gr["personnages"] = J.gens.map(func(g: Node3D) -> Node3D: return g.p); gr["garage"] = [J.garage]; gr["trafic"] = [J.trafic]; gr["jeux"] = J.stands + J.tables + [J.billard]
	for pt: String in o.get("points", "villa,rue,corniche:10,ville,bois:60,littoral:60,plaine:60,col:40").split(","):
		var q := pt.split(":"); var a := Vector3(-3, 1.7, 4.); var b := Vector3(1.6, 1, -3)
		if q[0] == "rue": a = Vector3(20, 1.7, 19); b = Vector3(-40, 1, 20)
		elif q[0] == "ville": a = Vector3(-211, m.infos.plaine + 1.7, -1040); b = a + Vector3(0, 0, 30)
		elif q.size() > 1: var l: Array = m.infos.routes[q[0]].p; var i := mini(int(q[1]), l.size() - 6); a = Vector3(l[i][0], l[i][1] + 1.8, l[i][2]); b = Vector3(l[i + 5][0], l[i + 5][1] + 1.6, l[i + 5][2])
		J.joueur.global_position = a + (b - a).normalized() * 3.6 + Vector3(.9, -1.6, 0); J.joueur.velocity = Vector3.ZERO; cam.look_at_from_position(a, b); cam.make_current(); m.bois._dt = 1.; for i in 3: await get_tree().process_frame
		var t0 := Time.get_ticks_msec(); RenderingServer.force_draw(false); var pre := Time.get_ticks_msec() - t0; t0 = Time.get_ticks_msec(); _n(); var tot := _n(); var sec := ms; var l := []
		for k: String in gr:
			var v := []; for n: Node3D in gr[k]: v.append(n.visible); n.visible = false
			var r := _n(); for i in v.size(): gr[k][i].visible = v[i]
			if tot[1] - r[1] > 3 or tot[0] - r[0] > 3 or sec - ms > sec * .03: l.append([sec - ms, tot[1] - r[1], tot[0] - r[0], k])
		l.sort(); l.reverse(); print("%-12s %5dk triangles  %4d appels   (1re image %d ms, suivantes %d) : " % [pt, tot[1], tot[0], pre, sec], ", ".join(l.map(func(x: Array) -> String: return "%s %d ms %dk/%d" % [x[3], x[0], x[1], x[2]])))
		RenderingServer.viewport_set_scaling_3d_scale(get_viewport().get_viewport_rid(), .5); _n(); print("      a moitie de definition : %d ms" % ms); RenderingServer.viewport_set_scaling_3d_scale(get_viewport().get_viewport_rid(), 1.)
	print("video : textures %d Mo, maillages %d Mo" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6]); get_tree().quit()
