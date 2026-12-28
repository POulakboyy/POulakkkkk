extends Node3D
## Photos du jeu en marche, situation par situation. -- --sans-auto --fenetre --sortie=dossier --quoi=seau,des,poker,...
var P: Node3D; var J: Jeu; var o := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	RenderingServer.render_loop_enabled = false; Carnet.d.jetons = 1240; P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	print("charge ", Time.get_ticks_msec() / 1000., " s")
	J = P.jeu; Reglages.d.auto = 0; get_viewport().msaa_3d = Viewport.MSAA_2X; P.menu.porte.survol = -1
	if not o.quoi.begins_with("m_"): P._entrer(); await att(1.6); P.hud._duree = -1.
	for q: String in o.quoi.split(","):
		var t := Time.get_ticks_msec()
		if q.begins_with("m_"): await _menu(q.substr(2))
		else: await call("_" + q)
		print(q, " ", (Time.get_ticks_msec() - t) / 1000, " s")
	get_tree().quit()
func att(s: float) -> void: await get_tree().create_timer(s).timeout
func photo(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [o.sortie, n], .93); print("  ", n, " ", Time.get_ticks_msec() / 1000., " s"); RenderingServer.render_loop_enabled = false
func libre() -> void:
	if J.mode != null: J.mode.quitter()
	if J.joueur.siege != null: J.joueur.lever_du_siege()
	await att(.3)
func poser_a(x: float, z: float, cap: float, tang := -.12) -> void: await libre(); J.joueur.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z))); J.joueur.cap = cap; J.joueur.lacet = cap + PI; J.joueur.tangage = tang; await att(.7)
func touche(a: String, s := .05) -> void: Input.action_press(a); await att(s); Input.action_release(a); await att(.1)
func _a_table(t: Table, siege: int, jeu: int) -> void:
	await libre(); J.joueur.asseoir(J.sieges[siege]); await att(1.); t.demande.rpc_id(1, "lancer", jeu)
	for k in 90: if t.vue.get("ph", "") == "": await att(.1)
func _tour(t: Table) -> void: for k in 200: if t.vue.get("act", []).is_empty() and not t.vue.is_empty(): await att(.1)
func _seau() -> void:
	var t := J.tables[0]; await _a_table(t, 0, 0); await _tour(t); await att(.6); t.pris = 5; await att(.4); await photo("seau_1"); t.demande.rpc_id(1, "poser", 5)
	for k in 300:
		if t.vue.get("ph", "") in ["chaine", "suite"]: break
		if not t.vue.get("act", []).is_empty(): t.demande.rpc_id(1, "menteur", 0)
		await att(.1)
	await att(1.2); await photo("seau_2"); t.partie._mouille = true
	for k in 100: if t._verse < 0.: await att(.05)
	await att(.45); await photo("seau_3")
func _des() -> void:
	var t := J.tables[0]; await _a_table(t, 3, 1); await _tour(t); await att(.8); await photo("des_1")
	for k in 300:
		if t.vue.get("ph", "") != "annonces": break
		var x: Array = t.vue.get("act", []); if not x.is_empty():
			if x.any(func(y: Array) -> bool: return y[0] == "menteur"): t.demande.rpc_id(1, "menteur", 0)
			else: t.demande.rpc_id(1, "annoncer", t.pari[0] * 10 + t.pari[1])
		await att(.1)
	await att(1.4); await photo("des_2")
func _poker() -> void:
	var t := J.tables[0]; await _a_table(t, 1, 2)
	for k in 500:
		if t.vue.get("c", []).size() >= 4 and not t.vue.get("act", []).is_empty(): break
		if not t.vue.get("act", []).is_empty(): t.demande.rpc_id(1, "suivre", 0)
		await att(.1)
	await att(.8); await photo("poker_1")
func _blackjack() -> void:
	var t := J.tables[1]; await _a_table(t, 15, 0); await att(.4); await photo("bj_mise")
	for k in 60:
		if t.vue.get("ph", "") not in ["mises", "mise"]: break
		var a: Array = t.vue.get("act", []); if not a.is_empty(): t.demande.rpc_id(1, a[0][0], 50)
		await att(.1)
	await _tour(t); await att(.6); await photo("bj_jeu")
func _flechettes() -> void:
	var s: Flechettes = J.stands[1]; await poser_a(8.72, -8.1, 0.); await photo("fl_offre"); s.demander("entrer"); await att(.2)
	for v: Vector2 in [Vector2(0, .1), Vector2(.06, -.03)]: s.demander("lancer", v); await att(.9)
	s.prendre(); await att(1.); Input.action_press("agir"); await att(.6); await photo("fl_vise"); Input.action_release("agir"); s.quitter()
func _pong() -> void:
	var s: Pong = J.stands[2]; await poser_a(-7.75, -9.7, PI); await photo("pg_offre"); s.demander("entrer"); await att(.2); s.prendre(); await att(1.2); Input.action_press("agir"); await att(.8); await photo("pg_vise"); Input.action_release("agir"); await att(.35); await photo("pg_vole"); s.quitter()
func _billard() -> void:
	var s: Stand = J.stands[0]; await poser_a(-2.65, -2.35, PI / 2); await photo("bi_offre"); s.demander("entrer"); await att(.3); s.prendre(); await att(1.4); Input.action_press("agir"); await att(.7); await photo("bi_vise"); Input.action_release("agir"); await att(2.6); await photo("bi_apres"); s.quitter()
func _petard() -> void: var s: Petard = J.stands[3]; await poser_a(-4.35, 3.75, -PI / 2 + .3, -.3); await photo("pe_offre"); s.allumer.rpc_id(1); await att(2.5); J.joueur.lacet += 2.6; await att(.8); await photo("pe_main")
func _enceinte() -> void:
	var r := J.radios[1]; await poser_a(-6.1, -7.2, PI, -.35); await photo("en_offre"); r.demande.rpc_id(1, "suivant", 0); r.demande.rpc_id(1, "prendre", 0); await att(.6); J.joueur.lacet += 2.4; await att(1.); await photo("en_porte"); r.relier(); await att(.6); await photo("en_qr"); Radio.telephone.fermer()
func _fete() -> void: await poser_a(-1., 3.9, PI); J.mains.servir(true); await att(.6); J.joueur.lacet += 2.5; await att(.6); J.fete(850); await att(.9); await photo("gain"); await att(.5); await photo("danse"); J.joueur.p.gesticuler(1); await att(.8); await photo("salut"); J.joueur.p.gesticuler(2); await att(.7); await photo("bravo")
func _lapin() -> void:
	for x: String in Coffre.LISTE: J.peupler("ours" if x == "x_couronne" else "canard" if x == "x_seau" else "chat", ["h_hoodie", "b_jean", "chaussures", x], {}); await poser_a(-1., 3.9, PI, 0.); J.joueur.recul = 1.5; J.joueur.lacet += PI - .5; await att(.8); await photo("ch_" + x.substr(2))
func _couronne() -> void:   # tous les chapeaux, chacun sur deux animaux
	var l := Coffre.LISTE.keys(); var a := ["lapin", "ours", "chat", "canard", "cochon"]
	J.peupler("lapin", null, {}); await poser_a(-1., 3.9, PI, 0.); var ou := J.joueur.global_position; J.renvoyer_les_habitues()
	for tour in 2:
		var r := []
		for i in l.size(): var p := Perso.new(a[(i + tour * 3) % 5], ["h_hoodie", "b_jean", "pieds" if a[(i + tour * 3) % 5] == "canard" else "chaussures", l[i]], {}); add_child(p); p.global_position = Vector3(-3.6 + i * .95, 0, 1.4); r.append(p)
		await att(.3); var c := Camera3D.new(); add_child(c); c.fov = 44.; c.global_position = Vector3(-.75, 1.75, 6.); c.look_at(Vector3(-.75, 1.35, 1.4)); c.make_current(); await photo("ch_%d" % tour)
		for p: Node in r: p.queue_free()
func _menu(q: String) -> void:
	P.hud.actif = false; J.offres = []; P.menu.ouvrir(q); await att(1.7); if q == "vestiaire": P.menu.vest.lignes[4].i = 3; P.menu.vest.activer(4, 1); await att(.5)
	await photo("m_" + q)

func _rang(f: Callable) -> Array:   # les cinq animaux en ligne, vus de face
	await poser_a(-6., -2., 0.); J.joueur.p.visible = false; var l := []; var i := 0
	for e: String in ["ours", "chat", "lapin", "cochon", "canard"]:
		var g := Marcheur.new(e); J.add_child(g); g.aller(Transform3D(Basis(Vector3.UP, 0.), Vector3(-2.2 + i * 1.12, .02, 3.6))); var m := Mains.new(g, J.fumee); g.add_child(m); l.append([g, m]); g.p.qualite(3); f.call(g, m); i += 1
	return l
func _vue(de: Vector3, vers: Vector3, fov := 40.) -> Camera3D: var c := Camera3D.new(); add_child(c); c.look_at_from_position(de, vers); c.fov = fov; c.make_current(); return c
func _fume() -> void:
	J.renvoyer_les_habitues(); var l: Array = await _rang(func(_g: Marcheur, m: Mains) -> void: m.allumer(false)); var c := _vue(Vector3(.04, 1.35, 6.9), Vector3(.04, .95, 3.6), 62.); await att(1.5); await photo("fume_1")
	for x: Array in l: x[1].tirer()
	await att(1.); await photo("fume_2"); await att(2.6)
	for x: Array in l: x[1].servir(); x[0].p.gesticuler(2)
	await att(1.1); await photo("fume_3"); await att(1.6)
	for x: Array in l: x[1].allumer(); x[1].allumer(true); x[0].p.gesticuler(3)
	await att(1.4); await photo("fume_4")
	for x: Array in l: x[0].p.gesticuler(3); x[1].tirer()
	await att(1.05); await photo("fume_5"); c.look_at_from_position(Vector3(-1.4, 1.5, 2.2), Vector3(-1.1, 1.15, 3.6)); await photo("fume_6"); await att(1.); await photo("fume_7"); c.queue_free()

func _signes() -> void:   # chaque geste, sur les cinq animaux
	J.renvoyer_les_habitues(); var l: Array = await _rang(func(_g: Marcheur, _m: Mains) -> void: pass); _vue(Vector3(-.30, 1.30, 7.6), Vector3(-.0, 1.0, 3.6), 50.); await att(.6); for i in 5: (l[i][0] as Marcheur).p.regard = Vector3(-.3, 1.4, 7.6)
	for n: int in Array(o.get("n", "8,9,10,11,12,13,14,15,16,17,18,19,22").split(",")).map(func(x: String) -> int: return int(x)):
		for x: Array in l: x[0].p.gesticuler(n)
		await att({15: .5, 19: .26, 13: .5}.get(n, .85)); await photo("signe_%02d" % n); await att(.1)
func _danses() -> void:
	J.renvoyer_les_habitues(); var l: Array = await _rang(func(_g: Marcheur, _m: Mains) -> void: pass); _vue(Vector3(-.30, 1.30, 7.6), Vector3(-.0, 1.0, 3.6), 50.); await att(.6)
	for n: int in Array(o.get("n", "0,1,2,3,4,5,6,7").split(",")).map(func(x: String) -> int: return int(x)):
		for x: Array in l: x[0].p.gesticuler(24 + n)
		await att(1.2)
		for k in 3: await photo("danse_%d_%d" % [n, k]); await att([.37, .61, .1][k])
