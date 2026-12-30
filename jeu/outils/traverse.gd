extends "res://outils/balade.gd"
## La camera file le long d'une route de la carte : temps de calcul, objets et triangles dessines, a-coups. -- --route=littoral --vite=30 --detail
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.substr(2, i - 2) if i > 0 else a.substr(2)] = a.substr(i + 1) if i > 0 else "1"
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; Reglages.d.qualite = int(o.get("qualite", "2")); Reglages.appliquer(get_viewport(), J); P._entrer(); await att(1.); var v := J.garage.engins[0]; J.garage._refaire(0, o.get("genre", "voiture")); v = J.garage.engins[0]; J.joueur.aller(Transform3D(Basis(), v.global_position + Vector3(2, 0, 0))); J.garage.demander("monter", 0, 0); await att(.5)
	if o.has("sans-mot"): P.hud._duree = 0.
	var ch: Chrono = null; if o.has("detail"): ch = Chrono.new(P); add_child(ch)
	var vit := float(o.get("vite", "30"))
	for nom: String in o.get("route", "corniche,ville,littoral,bois,plaine,col").split(","):
		var l := []; if nom == "ville": for k in 60: l.append([-211., J.decor.monde.infos.plaine, -1018. + k * 8.])
		else: l = J.decor.monde.infos.routes[nom].p
		var n := 0; var obj := 0; var tri := 0; var app := 0; var pt := 0.; var ph := 0.; var mt := 0.; var i := 1; var im := []; var pire := []
		while i < l.size() - 1:
			var a := Vector3(l[i][0], l[i][1], l[i][2]); var b := Vector3(l[i - 1][0], l[i - 1][1], l[i - 1][2]); var d := (a - b).normalized(); v.placer(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), Voyage.ici(a) + Vector3(0, .3, 0))); v.linear_velocity = d * vit
			var dist := 0.; while dist < a.distance_to(b): var t0 := Time.get_ticks_usec(); await get_tree().process_frame; dist += vit / 60.; im.append((Time.get_ticks_usec() - t0) / 1000.); pt += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); var q := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); obj = maxi(obj, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)); app = maxi(app, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); tri = maxi(tri, q); mt += q; n += 1
			i += int(o.get("pas", "1"))
		im.sort(); print("%-10s images %4d  calcul %.2f ms + physique %.2f ms   image : mediane %.1f, 99e %.1f, pire %.1f ms   objets %d appels %d triangles moy %dk max %dk" % [nom, n, pt / n * 1000., ph / n * 1000., im[n / 2], im[int(n * .99)], im[-1], obj, app, mt / n / 1000., tri / 1000])
		if ch != null: ch.dire(n)
	print("video : textures %d Mo, maillages %d Mo" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6]); get_tree().quit()
