extends "res://outils/balade.gd"
## La toute premiere image de chaque lieu, comparee a la suivante : l'ecart, c'est ce qui fige en roulant (shaders jamais prepares). -- --points=ville,bois:60
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	print("chargement %d ms" % (Time.get_ticks_msec() - t0)); RenderingServer.render_loop_enabled = false
	J = P.jeu; Reglages.d.auto = 0; P._entrer(); await att(1.2); var m := J.decor.monde; var cam := Camera3D.new(); cam.far = J.joueur.cam.far; cam.fov = 75.; add_child(cam); var l2 := []
	for pt: String in o.get("points", "villa,rue,ville,bois:60,littoral:60,plaine:60,col:40,corniche:40").split(","):
		var q := pt.split(":"); var a := Vector3(-3, 1.7, 4.); var b := Vector3(1.6, 1, -3)
		if q[0] == "rue": a = Vector3(20, 1.7, 19); b = Vector3(-40, 1, 20)
		elif q[0] == "ville": a = Vector3(-211, m.infos.plaine + 1.7, -1040); b = a + Vector3(0, 0, 30)
		elif q.size() > 1: var l: Array = m.infos.routes[q[0]].p; var i := mini(int(q[1]), l.size() - 6); a = Vector3(l[i][0], l[i][1] + 1.8, l[i][2]); b = Vector3(l[i + 5][0], l[i + 5][1] + 1.6, l[i + 5][2])
		J.joueur.global_position = a + (b - a).normalized() * 3.6 + Vector3(.9, -1.6, 0); J.joueur.velocity = Vector3.ZERO; cam.look_at_from_position(a, b); cam.make_current(); m.bois._dt = 1.; for i in 3: await get_tree().process_frame
		var r := []; for i in 3: var t := Time.get_ticks_usec(); RenderingServer.force_draw(false); r.append((Time.get_ticks_usec() - t) / 1000)
		l2.append("%s %d puis %d" % [pt, r[0], mini(r[1], r[2])])
	print("   ".join(l2)); get_tree().quit()
