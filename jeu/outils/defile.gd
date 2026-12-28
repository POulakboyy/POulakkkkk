extends Node3D
## Verifie les personnages : -- --sortie=dossier --plan=ligne|marche|tete
var d: Decor; var ps: Array[Perso] = []; var c := Camera3D.new(); var o := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.substr(2, i - 2)] = a.substr(i + 1)
	d = Decor.new(); add_child(d); c.fov = 40.; add_child(c); var i := 0
	for e: String in ["ours", "chat", "lapin", "cochon", "canard"]:
		var p := Perso.new(e); add_child(p); p.placer(Transform3D(Basis(Vector3.UP, PI + .0), Vector3(3.9 - i * .98, 0, -1.4))); ps.append(p); i += 1
	RenderingServer.render_loop_enabled = false   # avec --fixed-fps : le temps passe sans dessiner
	call(o.get("plan", "ligne"))
func photo(n: String) -> void:
	var a := PackedVector4Array(); var b := PackedVector4Array()
	for p in ps: p.capsules(a, b)
	d.ombres(a, b, PackedInt32Array(ps.map(func(p: Perso) -> int: return a.size() / ps.size()))); RenderingServer.render_loop_enabled = true
	for k in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/d_%s.jpg" % [o.sortie, n], .93); RenderingServer.render_loop_enabled = false
func ligne() -> void:
	for k in 40:
		for p in ps: p.regard = Vector3(1.9, 1.5, -6.6); p._clin = 2.; p.animer(1 / 60.)
	c.look_at_from_position(Vector3(1.9, 1.35, -5.2), Vector3(1.9, .82, -1.4)); await photo("ligne"); c.fov = 24.; c.look_at_from_position(Vector3(3.3, 1.7, -4.2), Vector3(3.35, 1.45, -1.4)); await photo("tete"); c.look_at_from_position(Vector3(.4, 1.5, -4.2), Vector3(.9, 1.12, -1.4)); await photo("tete2"); get_tree().quit()
func mesure() -> void:
	o.sortie = "non"
	for e: String in ["ours", "chat", "lapin", "cochon", "canard"]:
		for v: String in ["1.0", "2.0", "4.4"]: o.qui = e; o.v = v; await marche(false)
	get_tree().quit()
func marche(fin := true) -> void:   # planche de marche vue de cote + glissement des pieds mesure
	var q: Perso
	for p in ps: p.visible = p.espece == o.get("qui", "ours")
	for p in ps:
		if p.visible: q = p
	for v: float in [float(o.get("v", "2.0"))]:
		var x := -4.6; q.placer(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, -1.9))); var gl := 0.; var nb := 0; var pire := 0.; var av := {"G": Vector3.INF, "D": Vector3.INF}; var im := 0; var vx := 0.; var genou := 0.
		for k in 200:
			vx = move_toward(vx, v if k < 150 else 0., 7. / 60); q.position.x += vx / 60; q.vitesse = Vector3(vx, 0, 0); q.regard = q.position + Vector3(4, 1.4 * q.ech, .0); q.animer(1 / 60.)
			for c: String in ["G", "D"]:
				var f: Pied = q.pieds[c]; var b := q.os_monde("pied" + c) * ((q.R[q.N["orteil" + c]] - q.R[q.N["pied" + c]]) ); b.y = 0
				if f.pose and f.tangage <= .001:
					if av[c] != Vector3.INF: var g: float = b.distance_to(av[c]) * 60.; gl += g; nb += 1; pire = maxf(pire, g)
					av[c] = b
				else: av[c] = Vector3.INF
			if (o.sortie != "non" and (k >= 90 and k % 4 == 0 and im < 10)) or (k == 199 and o.sortie != "non"): c.fov = 24.; c.look_at_from_position(q.position + Vector3(.25, 1.0, 5.2) , q.position + Vector3(.1, .85, 0)); await photo("m%02d" % im); im += 1
		print("MESURE %s v=%.1f glissement moyen %.1f cm/s, pire %.1f cm/s, pas %.2f m" % [q.espece, v, gl / maxi(nb, 1) * 100, pire * 100, q.pas])
	if fin: get_tree().quit()
