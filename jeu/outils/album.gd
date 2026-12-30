extends Node3D
## Photos du jeu en marche, situation par situation. -- --sans-auto --fenetre --sortie=dossier --quoi=seau,des,poker,...
var P: Node3D; var J: Jeu; var o := {}; var _garde := PackedStringArray()
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	RenderingServer.render_loop_enabled = false; Carnet.d.jetons = 1240; P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	print("charge ", Time.get_ticks_msec() / 1000., " s")
	J = P.jeu; Reglages.d.auto = 0; get_viewport().msaa_3d = Viewport.MSAA_4X if o.has("lisse") else Viewport.MSAA_DISABLED; P.menu.porte.survol = -1
	if not o.quoi.begins_with("m_"): P._entrer(); await att(1.6); P.hud._duree = -1.
	var garde: PackedStringArray = o.get("photo", "").split(",", false); _garde = garde
	for q: String in o.quoi.split(","):
		var t := Time.get_ticks_msec()
		if q.begins_with("m_"): await _menu(q.substr(2))
		elif q.begins_with("y_"): await _parc(q)
		else: await call("_" + q)
		print(q, " ", (Time.get_ticks_msec() - t) / 1000, " s")
	get_tree().quit()
func att(s: float) -> void: await get_tree().create_timer(s).timeout
func photo(n: String) -> void:
	if DisplayServer.get_name() == "headless" or not _garde.is_empty() and not n in _garde: print("  ", n); return   # --photo=a,b : on ne dessine que celles-la
	RenderingServer.render_loop_enabled = true
	for k in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_jpg("%s/%s.jpg" % [o.sortie, n], .93); _verifier(im); print("  ", n, " ", Time.get_ticks_msec() / 1000., " s"); RenderingServer.render_loop_enabled = false
func libre() -> void:
	if J.mode != null: J.mode.quitter()
	if J.joueur.siege != null: J.joueur.lever_du_siege()
	await att(.3)
func poser_a(x: float, z: float, cap: float, tang := -.12) -> void: await libre(); J.joueur.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z))); J.joueur.cap = cap; J.joueur.lacet = cap + PI; J.joueur.tangage = tang; await att(.7)
func touche(a: String, s := .05) -> void:   # par la file des evenements : une pression faite en fin d'image serait manquee
	for b: bool in [true, false]: var e := InputEventAction.new(); e.action = a; e.pressed = b; Input.parse_input_event(e); await att(s if b else .1)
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

func _triche() -> void:   # le panneau, une carte volee, un flagrant delit
	var t := J.tables[0]; await _a_table(t, 1, 2); await _tour(t); J.triche._bots = 999.; await touche("tricher"); await att(.7); await photo("tr_1"); J.triche.fermer(); var j: Dictionary = t.partie.joueurs[t.partie.rang(1)]; t.partie.tricher(j, "regarder"); t.partie.change = true; await att(1.4); await photo("tr_2")
	var b := -1; for p: Dictionary in t.vue.p: if p.id < 0 and not p.dehors: b = p.id
	J.triche.tenter(b, 0); J.triche.en[b].ok = false; await att(1.0); await photo("tr_3"); await att(1.75); await photo("tr_4"); if J.triche.en.has(b): J.triche.en[b].erase("quand")
	var g := J.qui(b); var c := J.joueur.cam.global_position; var d := g.global_position + Vector3(0, .8, 0) - c; J.joueur.lacet = atan2(-d.x, -d.z); await att(.4); J.triche.accuser(1, b); await att(.65); await photo("tr_5")
func _face(k: int, n: String, x: float, z: float) -> void:   # une manche contre un habitue : on doit toujours se voir
	var s: Stand = J.stands[k]; await poser_a(x, z, 0.); s.demander("entrer"); await att(.8); print("   inscrits ", s.e.l); if s.e.l.size() < 2: return
	var b: Pote = J.qui(s.e.l[1]); s.prendre() if not s.actif else null; for i in 120: if not b.a_son_poste(): await att(.1)
	print("   en place ", b.a_son_poste(), " ", b.global_position.snapped(Vector3.ONE * .01)); await att(1.5); await photo(n + "_moi")
	for i in 4:
		if s.e.t != 0 or s.e.fini: break
		match k:
			0: s.traiter(1, "tirer", [.02, .6])
			1: s.traiter(1, "lancer", Vector2(.03, .05))
			2: s.traiter(1, "lancer", [Vector3(Pong.C.x, 1.3, Pong.C.z - Pong.L), Vector3(0, 1.5, 2.)])
		await att(5. if k == 0 else 3.6)
	print("   a lui ", s.e.t, " ", s.e.txt); var avant := str(s.e); await att(1.6 if k > 0 else 1.2); await photo(n + "_lui"); for i in 160: if str(s.e) == avant: await att(.1)
	print("   il a joue ", str(s.e) != avant, " ", s.e.txt); s.demander("sortir"); await att(.4); print("   sorti ", s.e.l, " ", b.poste)
func _fl_b() -> void: await _face(1, "fl", 8.6, -7.6)
func _po_b() -> void: await _face(2, "po", -7.7, -12.8)
func _bi_b() -> void: await _face(0, "bi", J.billard.position.x - 1.6, J.billard.position.z)

func _mouille() -> void: await poser_a(-1., 3.9, PI); J.joueur.p.mouiller(); await att(.5); await photo("mo_1"); await att(4.5); await photo("mo_2"); await poser_a(-2., 1., .6); J.potes[1].vexe(J.joueur, "gifle"); J.emotion("rire", J.joueur.p.levres()); await att(1.); await photo("mo_3")
const VUES := {"rebord": [Vector3(2.5, 1.35, 3.0), Vector3(1.8, .76, 2.2), 46.], "mur2": [Vector3(4.2, 1.6, 1.6), Vector3(2.2, 1.5, 5.), 60.],   # tour des matieres : ou se poser, ou regarder, ouverture
	"brique": [Vector3(3.4, 1.55, 3.7), Vector3(3.4, 1.35, 5.), 60.], "sol": [Vector3(-2.6, 1.5, 3.9), Vector3(-2., 0., 2.6), 62.], "murvert": [Vector3(6.3, 1.5, -3.4), Vector3(8., 1.1, -3.9), 62.], "bar": [Vector3(-3.6, 1.6, 1.2), Vector3(-5.6, 1.0, .6), 60.],
	"canape": [Vector3(5.2, 1.5, -.7), Vector3(7., .6, -2.2), 60.], "table": [Vector3(1., 1.65, 3.5), Vector3(1., .8, 1.8), 55.], "plafond": [Vector3(-1., 1.6, 2.), Vector3(1.4, 3.3, 0.), 70.], "terrasse": [Vector3(2., 1.6, -6.4), Vector3(3.2, 0., -8.6), 65.],
	"facade": [Vector3(9.3, 1.6, -7.2), Vector3(9.3, 1.4, -5.2), 62.], "piscine": [Vector3(-4.2, 1.7, -7.4), Vector3(1.5, -.4, -12.), 65.], "rideau": [Vector3(-5.6, 1.6, -3.), Vector3(-7., 1.5, -4.7), 60.], "salon": [Vector3(-3.2, 1.75, 4.4), Vector3(4.2, 1., -3.), 68.],
	"nuit": [Vector3(6.5, 1.8, -15.), Vector3(-2., 1.2, -5.), 68.], "ardoise": [Vector3(-5.6, 1.75, -2.2), Vector3(-8., 1.75, -2.35), 50.], "comptoir": [Vector3(-4.4, 1.6, -.4), Vector3(-7.6, 1.5, -.9), 66.]}
func _audit() -> void:
	J.joueur.visible = false; P.hud.visible = false
	for n: String in VUES: var c := _vue(VUES[n][0], VUES[n][1], VUES[n][2]); await att(.2); await photo("t_" + n); c.queue_free()

func _fiesta() -> void: J.radios[0].demande.rpc_id(1, "station", "Fiesta"); await att(3.5); await poser_a(-1.6, 3.4, PI - .4, -.02); J.joueur.p.danser(3) if J.joueur.p.has_method("danser") else null; await att(1.3); await photo("fi_1"); J.joueur.visible = false; P.hud.visible = false; var c := _vue(Vector3(5.6, 1.7, 3.9), Vector3(-1., 1.5, -1.), 68.); await att(.4); await photo("fi_2"); c.queue_free()

func _coupe() -> void:   # tous les verres de la carte, poses sur le comptoir
	J.joueur.visible = false; P.hud.visible = false; var c := _vue(Vector3(-4.42, 1.42, 1.9), Vector3(-5.2, 1.20, 1.9), 62.)
	for r in 10: var n := Objets.cocktail(Boisson.recette(r)); n.position = Vector3(-5.02, 1.122 + Bar._pied(Boisson.RECETTES[r][1]), 1.9 + (4.5 - r) * .125); Objets.remplir(n, .92); J.add_child(n)
	await att(.3); await photo("ba_verres"); c.queue_free()
func _barman() -> void:
	var B := Bar.ici; await poser_a(-6.4, 1.9, PI / 2); B.demander("entrer"); await att(1.2); B.ligne = 3; B._arrive = .1; await att(3.5); B.ligne = 3; B.e.c.append({"id": -4, "r": 3, "z": 2.75}); B.ligne = 1 if B.e.c.size() > 1 else 0; B.choix = 3.; Input.action_press("agir"); await att(1.05); Input.action_release("agir"); await att(.4)
	B.choix = 4.; await touche("choix1"); await touche("choix1"); Input.action_press("agir"); await att(1.5); await photo("ba_verse"); await att(.9); Input.action_release("agir"); await att(.4); B.choix = 7.; Input.action_press("agir"); await att(.65); Input.action_release("agir"); for i in 3: await touche("choix2")
	await att(.5); await photo("ba_pret"); await touche("choix3"); await att(.5); await photo("ba_glisse"); await att(2.6); await photo("ba_bu")
func _carte() -> void: await poser_a(-4.5, 2.6, -PI / 2, -.06); await touche("utiliser"); await att(1.2); await touche("utiliser"); await att(.5); Bar.ici.ligne = 5; await att(.4); await photo("ba_carte")
func _feu() -> void:
	var g: Pote = J.potes[3]; g.poste = null; g.chemin.clear(); g.aller(Transform3D(Basis(Vector3.UP, .4), Vector3(-1.4, .02, 2.4))); var q := []; q.resize(12); q.fill(0.); q[11] = 3.; q[9] = 10.; g.mains.auto = false; g.mains.servir(Boisson.faire(q, 1, 2, 2, 1., 10)); J.joueur.visible = false; P.hud.visible = false; var c := _vue(Vector3(-.5, 1.35, 4.3), Vector3(-1.3, 1.1, 2.4), 50.); await att(.6); g.mains.boire(); await att(1.5); await photo("ba_feu"); c.queue_free()
# ------------------------------------------------------------------ la rue : --quoi=rue --photo=r_facade,...
const RUE := {"r_facade": [Vector3(4.5, 1.9, 22.), Vector3(-1.4, 1.5, 5.)], "r_station": [Vector3(-13, 2.2, 23), Vector3(-31, 1.6, 38)], "r_shop": [Vector3(-28.5, 1.7, 35.4), Vector3(-26.5, 1.2, 44)], "r_allee": [Vector3(14.4, 1.9, 13.5), Vector3(11.5, .9, -9)], "r_loin": [Vector3(30, 1.8, 58.5), Vector3(-20, 1.6, 61)], "r_terrasse": [Vector3(15, 1.9, -12.5), Vector3(4, .3, -11)], "r_rue": [Vector3(-30, 1.8, 17.5), Vector3(30, 1.4, 12)], "r_haut": [Vector3(0, 46, 98), Vector3(0, 0, 30)], "r_ouest": [Vector3(-40, 2., 20), Vector3(-60, 4, 18)], "r_frites": [Vector3(-2.2, 1.7, 21.8), Vector3(-4.7, 1.3, 27.)], "r_boules": [Vector3(1.9, 2.1, 31.2), Vector3(-1.5, 0., 38.5)], "r_flaque": [Vector3(13., 1.6, 21.), Vector3(8., -.1, 16.5)], "r_jardin": [Vector3(-14., 1.6, 53.), Vector3(-6., .6, 40.)], "r_porte": [Vector3(.4, 1.6, 8.4), Vector3(-1.2, 1.35, 5.)], "r_entree": [Vector3(-.2, 1.6, .5), Vector3(-1.2, 1.3, 5.)]}
func _rue() -> void:
	J.joueur.set_process(false); P.hud.visible = false; J.joueur.global_position = Vector3(-1.1, 0, -3) if not "r_entree" in _garde else Vector3(-.5, 0, 3.9); var c := Camera3D.new(); c.fov = 62.; c.far = 900.; add_child(c); c.make_current(); await att(.6)
	for k: String in RUE: if k in _garde: c.look_at_from_position(RUE[k][0], RUE[k][1]); await att(.3); await photo(k)
func _vie() -> void:   # ce qui vit dehors : les canards, les voisins, les frites, les fusees, la petanque
	P.hud.visible = false; var K := J.canards; for i in 6: K.l[i].p = Vector3(3.2 - i * .33, 0, 21.6); K.l[i].cap = PI / 2
	K._k = 3; J.joueur.visible = false
	if "z_canards" in _garde: J.joueur.global_position = Vector3(3., 0, 24.8); var c := _cam(Vector3(3.5, .55, 23.9), Vector3(2.4, .12, 21.6), 40.); await att(.7); K._pause = 0.; await photo("z_canards"); c.queue_free()
	if "z_canards2" in _garde:
		for i in 6: K.l[i].p = Vector3(4.6 - i * .33, 0, 12.); K.l[i].cap = PI / 2
		J.joueur.global_position = Vector3(3., 0, 9.); var c := _cam(Vector3(4.6, .7, 14.2), Vector3(3.8, .12, 12.), 40.); await att(1.2); print("canards ", K.places(), " ", K.l.map(func(d: Dictionary) -> float: return d.n.global_position.y if d.has("n") else -9.)); await photo("z_canards2"); c.queue_free()
	if "z_josiane" in _garde: var g := J.trafic.gens[3]; J.joueur.global_position = g.but() + Vector3(4, 0, 3); await att(.8); var o := g.global_position; var c := _cam(o + Vector3(2.6, 1.35, 1.7), o + Vector3(.3, .85, 0), 44.); await att(.4); await photo("z_josiane"); c.queue_free()
	if "z_frites" in _garde: J.joueur.visible = true; await poser_b(-4.6, 24.9, 0.); J.mains.servir(Friterie.plat(true)); await att(.6); J.joueur.p.gesticuler(0); var c := _cam(Vector3(-2.6, 1.5, 26.) if false else Vector3(-3.1, 1.35, 23.6), Vector3(-4.6, 1.05, 24.9), 44.); J.joueur.p.global_rotation.y = 0.; J.joueur.cap = 2.4; await att(.6); await photo("z_frites"); c.queue_free()
	if "z_fusee" in _garde: J.joueur.global_position = Vector3(4, 0, 40); _cam(Vector3(-6, 1.7, 30.), Vector3(4., 15., 45.), 70.); for k in 3: J.artifice.lance(k, 3 + k * 4)
	if "z_fusee" in _garde: await att(1.45); await photo("z_fusee"); await att(.5); await photo("z_fusee2")
	if "z_boules" in _garde:
		var s: Petanque = J.stands[8]; await poser_b(-1.2, 33.4, 0.); s.demander("entrer_seul"); await att(.4); for k in 2: s.coup_bot(0); await att(3.4)
		s.prendre(); P.hud.visible = true; await att(.6); Input.action_press("agir"); await att(.8); await photo("z_boules"); Input.action_release("agir")
	if "z_course" in _garde:
		var v: Vehicule = await _engin(0, Vector3(-18, .1, 20.2), PI / 2); P.hud.visible = true; J.joueur.visible = true; J.course.demander("lancer"); await att(6.); await photo("z_course")
func _engin(i: int, ou: Vector3, cap: float) -> Vehicule: var v := J.garage.engins[i]; v.placer(Transform3D(Basis(Vector3.UP, cap), ou)); J.garage.demander("monter", i, 0); await att(.8); return v
func _monde() -> void:   # la grande carte : --quoi=monde --photo=noms de VUES_M, ou w_x_y_z_vx_vy_vz ; --heure=0..1 --pluie=0..1
	P.hud.visible = false; J.joueur.visible = false; var c := Camera3D.new(); c.far = 6000.; add_child(c); c.make_current(); if J.garage: J.garage.visible = true
	J.decor.ciel.force = float(o.get("heure", ".16")); J.decor.ciel.force_pluie = float(o.get("pluie", "0"))
	var v := {"w_haut": [0, 1500, 1900, 0, -60, -100], "w_terrasse": [0, 2, -8, 0, -4, -60], "w_corniche": [-150, 0, 30, -200, -12, 40], "w_ville": [-211, -61, -500, -211, -52, -700], "w_ville2": [-212, -62, -800, -330, -50, -780], "w_place": [-160, -62, -760, -240, -50, -850], "w_plage": [-1440, -58, -60, -1700, -62, -180], "w_foret": [612, -1.5, 121, 690, -12, 195], "w_tunnel": [1447, 36, 128, 1449, 34, 90], "w_dans": [1449, 31.6, 60, 1443, 21.4, -20], "w_col": [1240, -10, 600, 1330, 0, 500], "w_lac": [840, -52, 1300, 1000, -58, 1100], "w_plaine": [260, -55, 1284, 60, -58, 1300], "w_pins": [500, 10, 100, 540, 2, 60], "w_mer": [-1445, -60, -700, -1480, -62, -480], "w_quartier": [-140, 30, 160, 0, -10, 30]}
	for n: String in _garde:
		var q: Array = v.get(n, []); if q.is_empty() and n[0] == "k":   # k_route_metres(_-1 : dans l'autre sens) : derriere une voiture qui y roulerait
			var e := n.split("_"); var l: Array = J.decor.monde.infos.routes[e[1]].p; var i := clampi(int(e[2]) / 3, 8, l.size() - 9); var de := -1 if e.size() > 3 else 1; var g := func(k: int) -> Vector3: var a: Array = l[clampi(i + k * de, 0, l.size() - 1)]; return Vector3(a[0], a[1], a[2])
			var o1: Vector3 = g.call(0); var o2: Vector3 = g.call(6); q = [o1.x, o1.y + 2.4, o1.z, o2.x, o2.y + 1.1, o2.z]
		elif q.is_empty(): q = Array(n.split("_")).slice(1).map(func(e: String) -> float: return float(e.replace("m", "-")))
		c.fov = 60.; c.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5])); await att(.5); await photo(n); print(n, " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _plan() -> void:   # le quartier vu du ciel
	P.hud.visible = false; J.joueur.global_position = Vector3(0, 0, 30); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = float(o.get("taille", "130")); c.far = 900.; c.near = 1.; add_child(c); c.make_current(); var u := Vector3(float(o.get("px", "0")), 200, float(o.get("pz", "33"))); c.look_at_from_position(u, u - Vector3(0, 200, 0), Vector3(0, 0, -1)); await att(.4); await photo("plan"); await photo(str(o.get("nom", "plan2")))
func _parc(n: String) -> void:   # y_<genre> : de trois quarts, de dos, au guidon
	var g := n.substr(2); J.garage._refaire(0, g); await att(.3); var v: Vehicule = await _engin(0, Vector3(3, .1, 18.6), PI / 2); await att(1.2); P.hud.visible = false; var c := Camera3D.new(); c.fov = 44.; c.far = 900.; add_child(c); c.make_current(); var x := v.vue; var l: float = (v.T.demi as Vector3).z; var h: float = (v.T.centre as Vector3).y
	for k: Array in [["a", Vector3(-1.2 - l * .75, h + .75, 1.2 + l * 1.35), Vector3(0, h + .15, 0)], ["c", Vector3(2.3 + l * 1.1, h + .45, .1), Vector3(0, h + .15, 0)], ["d", Vector3(1.1 + l * .7, h + 1., -1.2 - l * 1.2), Vector3(0, h + .15, 0)]]: c.look_at_from_position(x * (k[1] as Vector3), x * (k[2] as Vector3)); await att(.15); await photo(n + "_" + k[0])
func _voiture() -> void:   # de trois quarts avant, au volant, et en vraie conduite
	var v: Vehicule = await _engin(0, Vector3(3, .1, 18.6), PI / 2); await att(1.2); await photo("v_suite"); P.hud.visible = false; var c := Camera3D.new(); c.fov = 46.; c.far = 900.; add_child(c); c.make_current(); var x := v.vue
	for k: Array in [["v_avant", Vector3(-2.7, 1.55, 4.4), Vector3(0, .62, .2)], ["v_arriere", Vector3(2.9, 1.7, -4.4), Vector3(0, .62, -.2)], ["v_cote", Vector3(5., 1.1, .1), Vector3(0, .65, 0)], ["v_phares", Vector3(-4.2, 2.6, -5.5), Vector3(0, .2, 6)], ["v_volant", Vector3(-.95, 1.75, 1.75), Vector3(.25, .95, -.05)]]: c.look_at_from_position(x * (k[1] as Vector3), x * (k[2] as Vector3)); await att(.15); await photo(k[0])
func _moto() -> void:
	var v: Vehicule = await _engin(1, Vector3(3, .1, 18.6), PI / 2); await att(1.2); await photo("o_suite"); P.hud.visible = false; var c := Camera3D.new(); c.fov = 42.; c.far = 900.; add_child(c); c.make_current(); var x := v.vue
	for k: Array in [["o_avant", Vector3(-1.9, 1.35, 2.7), Vector3(0, .75, 0)], ["o_cote", Vector3(3.4, 1.0, .1), Vector3(0, .72, 0)], ["o_arriere", Vector3(1.7, 1.5, -2.7), Vector3(0, .75, 0)]]: c.look_at_from_position(x * (k[1] as Vector3), x * (k[2] as Vector3)); await att(.15); await photo(k[0])
func _seuil() -> void:   # la porte vue de l'interieur, ouverte puis fermee
	var c := Camera3D.new(); c.fov = 62.; c.far = 900.; await poser_a(-1.1, 3.9, 0.); P.hud.visible = false; add_child(c); c.make_current(); c.look_at_from_position(Vector3(.3, 1.6, .6), Vector3(-1.1, 1.2, 5.)); await att(.8); await photo("s_ouverte"); J.joueur.global_position = Vector3(3, 0, -3); await att(1.2); await photo("s_fermee")
func _piscine2() -> void:   # garee dans la piscine
	var v: Vehicule = await _engin(0, Vector3(9., .5, -11.4), -PI / 2); v.linear_velocity = Vector3(-7, 1., 0); await att(.55); P.hud.visible = false; var c := Camera3D.new(); c.fov = 58.; c.far = 900.; add_child(c); c.make_current(); c.look_at_from_position(Vector3(5.5, 2.6, -5.6), Vector3(0, .2, -11.4)); await photo("p_plouf"); await att(3.); await photo("p_garee"); print("piscine ", v.global_position, v.noyee)
func _cam(o: Vector3, vers: Vector3, champ := 50.) -> Camera3D: var c := Camera3D.new(); c.fov = champ; c.far = 2600.; add_child(c); c.look_at_from_position(o, vers); c.make_current(); return c
func _meubles() -> void:   # les dix objets, au salon
	await poser_a(-6., -3.8, 0.); P.hud.visible = false; var l := ["pouf", "lampe", "cactus", "flamant", "nain", "canard", "bonbons", "buste", "trone"]; J.renvoyer_les_habitues()
	for i in l.size(): var m := Catalogue.modele(l[i]); add_child(m); m.position = Vector3(1.9 - (i % 5) * .95, .0, 3.9 - (i / 5) * .0); if i >= 5: m.position = Vector3(1.6 - (i - 5) * 1.05, 0, 2.6 - 6.)
	var p := Catalogue.modele("poisson"); add_child(p); p.position = Vector3(-3.2, 1.6, -3.4)
	_cam(Vector3(0, 1.35, .75), Vector3(0, .75, 3.9), 62.); await photo("me_1"); _cam(Vector3(.1, 1.3, -.3), Vector3(.1, .72, -3.4), 62.); await photo("me_2")
func _amenage() -> void:
	Carnet.d.jetons = 6400; await poser_a(.6, 3.7, 0.); await att(.3); await photo("am_offre"); var m := J.maison; m.ouvrir(); await poser_b(-1.6, .2, PI); m.ligne = 4; m._montrer("nain"); await att(.6); await photo("am_nain"); m._poser(); await att(.3); await touche("choix3"); await touche("choix2"); await att(.2); await photo("am_coul"); m.quitter()
func poser_b(x: float, z: float, cap: float, tang := -.12) -> void: J.joueur.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z))); J.joueur.cap = cap; J.joueur.lacet = cap + PI; J.joueur.tangage = tang; await att(.7)
func _couleurs() -> void:
	P.hud.visible = false; J.renvoyer_les_habitues(); await poser_a(-6.5, -4., 0.); var c := {"murs": 1, "feutre": 1, "cuir": 2, "velours": 3, "tapis": 1}; var i := 0
	for x: Dictionary in [{}, {"murs": 1, "feutre": 2, "cuir": 1, "velours": 3, "tapis": 1}, {"murs": 2, "feutre": 4, "cuir": 5, "velours": 5, "tapis": 4}, {"murs": 5, "feutre": 5, "cuir": 4, "velours": 1, "tapis": 5}]: J.maison.colorer(x); _cam(Vector3(-2.6, 1.9, 2.6), Vector3(5.2, .9, -2.2), 72.); await photo("co_%d" % i); i += 1
func _boutique() -> void:
	Carnet.d.jetons = 6400; await poser_a(-23.4, 41.9, PI / 2); await att(.6); await photo("bo_offre"); var b: Boutique = J.stands[6]; b.ouvrir(); await att(1.4); await photo("bo_1"); b.ligne = 5; b._montrer(); await att(.9); await photo("bo_2"); b.onglet = 1; b.ligne = 6; b._montrer(); await att(1.1); await photo("bo_3"); b.ligne = 9; b._montrer(); await att(1.); await photo("bo_4"); b.quitter()
func _noir() -> void:   # recherche : le decor devient-il noir avec le temps ou avec un changement de matiere ?
	P.hud.visible = false; await poser_a(-6.5, -4., 0.); _cam(Vector3(-2.6, 1.9, 2.6), Vector3(5.2, .9, -2.2), 72.)
	for i in 4: await photo("no_%d" % i); await att(.5)
func _objets() -> void:   # chaque article au comptoir, de face
	Carnet.d.jetons = 6400; await poser_a(-23.4, 41.9, PI / 2); await att(.6); var b: Boutique = J.stands[6]; b.ouvrir(); P.hud.visible = false; var i := 0
	for k: String in Catalogue.OBJETS: b.ligne = i; b._montrer(); b._t = .9; await att(.9); await photo("ob_%s" % k); i += 1
func _dj() -> void:
	Personnel.toujours = true; P.hud.visible = false; await poser_a(1.5, -3.4, 0.); J.radios[0].demander("piste", 1) if J.radios[0].has_method("demander") else null; await att(3.); _cam(Vector3(-1.6, 1.5, .2), Vector3(-3.4, 1.0, 4.3), 56.); await photo("dj_1"); await att(.8); await photo("dj_2"); Personnel.toujours = false
func _tableau() -> void:   # la photo de groupe, puis le tableau de liege
	Carnet.d.photos = []; Reglages.d.prenom = "Marcel"; await poser_a(-1.3, -7.9, PI); for i in J.potes.size(): var b: Pote = J.potes[i]; if b.siege != null: b.lever_du_siege()
	for i in J.potes.size(): J.potes[i].aller(Transform3D(Basis(Vector3.UP, .15 * (1 - i)), Vector3(-.4 + i * .75, .02, -7.9 - .3 * (i % 2)))); J.potes[i].p.gesticuler([8, 16, 9, 1][i]); J.potes[i].regarde = null
	J.joueur.p.gesticuler(10); J.defis.d = {"k": "gifle", "t": "Gifler Simone. Simone : cours.", "fin": Reseau.horloge() + 31000, "dur": 50, "p": 150, "x": 0}; await att(.6); await photo("ta_defi"); J.defis.d = {}
	var s := J.souvenirs; s.fin = Reseau.horloge() + 60000; await photo("ta_compte"); s.fin = 0; RenderingServer.render_loop_enabled = true; Carnet.d.photos = []; s.eclair = 0.; await s.prendre(); s.resultat([["Le plus gros tricheur", "Simone", "pris 3 fois"], ["Le plus giflé", "Marcel", "14 coups reçus"], ["Meilleur créneau", "Jojo", "1 fois dans la piscine"], ["Le plus riche", "Nadia", "+2 350 jetons ce soir"]]); s.palm.t = 3.; await photo("ta_palm"); s.palm = {}; RenderingServer.render_loop_enabled = true
	for k in 8: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	P.hud.visible = false; J.renvoyer_les_habitues(); await poser_a(-6., -3.8, 0.); _cam(Vector3(.55, 1.42, 3.55), Vector3(.6, 1.42, 4.98), 52.); await photo("ta_liege")
func _temps() -> void:   # combien coute chaque morceau du decor, en rendu logiciel : seules les proportions comptent
	P.hud.visible = false; await poser_a(-6.5, -4., 0.); _cam(Vector3(-2.6, 1.9, 2.6), Vector3(5.2, .9, -2.2), 72.); await photo("no_0"); RenderingServer.render_loop_enabled = true; for k in 2: await RenderingServer.frame_post_draw
	for x: Array in [["tout", null], ["sans quartier", J.quartier], ["sans maison", J.maison], ["sans eau", J.eau], ["sans decor", J.decor], ["sans gens", J.joueur]]:
		if x[1] != null: x[1].visible = false
		await RenderingServer.frame_post_draw; var t := Time.get_ticks_msec(); await RenderingServer.frame_post_draw; print("  %s : %d ms, %d objets, %d triangles" % [x[0], Time.get_ticks_msec() - t, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if x[1] != null: x[1].visible = true
func _verifier(im: Image) -> void:   # un decor noir trahit un nombre invalide dans une matiere
	var n := 0; for i in 40: var c := im.get_pixel(int(im.get_width() * (.05 + .0225 * i)), int(im.get_height() * .93)); n += int(c.r + c.g + c.b < .004)
	if n < 30: return
	print("  NOIR ", n); var m := J.decor.materiaux[0]
	for k: String in ["nb_gr", "gr_c", "gr_n", "cap_a", "cap_b", "ech_a", "ech_b"]: print("    ", k, " ", m.get_shader_parameter(k))
	for k: String in ["ph0", "pd0", "ph1", "fete", "fete_b"]: print("    ", k, " ", RenderingServer.global_shader_parameter_get(k))

func _bord() -> void:   # au bord de la terrasse, la camera qui plonge derriere la rambarde : --quoi=bord
	P.hud.visible = false; var i := 0
	for v: Array in [[-5.2, -16.4, 2.2, -.95], [-5.2, -16.4, 3.6, -.6], [5., -16.4, 3.14, -.3], [5., -16.4, 2.6, -1.1], [0., -16.4, 3.14, .1], [-10.4, -13., 4.6, -.8]]:
		await poser_a(v[0], v[1], v[2], v[3]); await photo("bord_%d" % i); i += 1

func _balade() -> void:   # la camera d un joueur, partout et dans tous les sens : --quoi=balade --photo=t_0,t_1...
	P.hud.visible = false; J.renvoyer_les_habitues()
	var l := [[0., -1., 0., -.12], [-5., 1., 1.6, -.5], [5., 1., 4.4, .2], [-5.5, -3.8, 2.5, -.1], [6., -3.5, 0.6, -.15], [2., 3.6, 3.1, -.7],
		[0., -6.5, 3.14, -.15], [-7.5, -7., 0.8, -.1], [8.5, -9., 1.2, -.4], [9., -15.5, 5.2, -.1], [-9., -15.5, .7, 0.], [0., -15.2, 0., -.2],
		[-10., -9., 4.7, -.3], [10.3, -7., 1.57, -.5], [0., 7., 0., -.12], [6., 9., 3.6, .1], [-7., 9., 2.4, -.1], [0., 14., 3.14, 0.],
		[14., 16., 1.57, -.1], [-14., 16., 4.7, -.1], [30., 16., 1.57, -.05], [-32., 16., 4.7, -.05], [0., 24., 0., -.1], [-12., 0., 4., -.1]]
	for i in l.size():
		if not ("t_%d" % i) in _garde: continue
		await poser_a(l[i][0], l[i][1], l[i][2], l[i][3]); await photo("t_%d" % i)

func _loin() -> void:   # la vallee vue de la terrasse, sans personnage : --quoi=loin
	P.hud.visible = false; J.renvoyer_les_habitues(); J.joueur.p.visible = false; var i := 0
	for v: Array in [[Vector3(0, 1.7, -16.6), Vector3(-12, -4, -60)], [Vector3(-6, 1.7, -16.6), Vector3(-30, -22, -60)], [Vector3(84, 1.7, 30), Vector3(150, -14, 20)], [Vector3(6, 1.9, -14.), Vector3(60, -12, -90)]]: _cam(v[0], v[1], 58.); await photo("loin_%d" % i); i += 1

func _volant() -> void:   # au volant : compteur, copilote, pancartes, carte
	Carnet.d.km = 127.6; var g := J.garage; var v := g.engins[0]; var m: Monde = J.voyage.monde
	g.teleporte.rpc(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(20, .1, 20.2))); await att(.3); J.joueur.aller(Transform3D(Basis(), Vector3(20, .02, 22.6))); g.demander("monter", 0, 0); await att(.6)
	J.guide.vers(J.voyage.maisons[6][1] + Vector3(14, 0, 18.5), "Chez Simone"); await att(.5); print("virages ", J.guide.virages.size(), " pancartes ", J.guide._plantes.size(), " long ", J.guide.long[-1]); Input.action_press("avancer"); await att(2.2); await photo("bord_1"); Input.action_release("avancer")
	P.hud.carte.basculer(); await att(1.); P.hud.carte.vise = 7; await photo("bord_carte"); P.hud.carte.fermer(); await att(.5)
	J.guide.vers(Vector3(Monde.LX[3], -66., Monde.LZ[2]), "La ville"); await att(.3)
	for w: Dictionary in J.guide.virages: print("  virage ", w)
	for x in [1, 2]:
		if J.guide.virages.size() <= x: break
		var d: float = J.guide.virages[x].d - 31.; var a: Vector3 = J.guide._a(d); var b: Vector3 = J.guide._a(d + 3.); g.teleporte.rpc(0, Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)), Voyage.ici(a) + Vector3(0, .2, 0))); J.joueur.lacet = atan2(b.x - a.x, b.z - a.z) + PI; await att(1.2); await photo("bord_v%d" % x)
func _inter() -> void:   # l'interface, piece par piece : --quoi=inter
	var t: Table = J.tables[0]
	if "in_attente" in _garde: await libre(); J.joueur.asseoir(J.sieges[0]); await att(1.4); await photo("in_attente")
	if "in_seau" in _garde: await _a_table(t, 0, 0); await _tour(t); await att(1.5); await photo("in_seau"); Manette.active = true; Manette.marque = "xbox"; await photo("in_seau_m"); Manette.active = false
	if "in_revolver" in _garde:
		await poser_a(-1., 3.9, PI); for k in J.armes.e.l.size(): if J.armes.e.l[k].g == "revolver": J.joueur.aller(Transform3D(Basis(), J.armes.e.l[k].ou)); await att(.2); J.armes.demander("prendre", k)
		await att(.4); await poser_a(1., -1., PI); await photo("in_revolver"); J.armes.ranger(); await att(.4)
func _presse(x: float, y: float) -> void: for a: Array in [["gauche", x], ["droite", -x], ["avancer", y], ["reculer", -y]]: (Input.action_press(a[0], a[1]) if a[1] > .02 else Input.action_release(a[0]))
func _roues() -> void:   # tremplin, bowling, livraison, oeufs
	var g := J.garage; var F: bool = _garde.is_empty(); var v := g.engins[0]; var veut := func(a: Array) -> bool: return F or a.any(func(n: String) -> bool: return n in _garde)
	if veut.call(["ro_park", "ro_quilles"]):
		var w := Vector3(-116., -50.3, 1399.); J.joueur.aller(Transform3D(Basis(), Voyage.ici(w))); await att(1.2); J.acrobaties.saut(26.6, 1392.); J.joueur.lacet = -PI / 2 - .25; J.joueur.tangage = -.06; await att(1.); await photo("ro_park")
		J.joueur.aller(Transform3D(Basis(), Voyage.ici(Vector3(224., -50.3, 1397.)))); J.joueur.lacet = -PI / 2 + .3; await att(1.2); await photo("ro_quilles")
	if veut.call(["ro_saut", "ro_vol", "ro_choc", "ro_bilan"]):
		J.joueur.aller(Transform3D(Basis(), Voyage.ici(Vector3(-200., -50.3, 1396.)))); await att(.5); g.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-190., -50.3, 1392.))); g.demander("monter", 0, 0); await att(.6); _presse(0., 1.); var t := 0.
		while t < 20. and Voyage.carte(v.global_position).x < -76.: await get_tree().physics_frame; t += 1. / 60.; _presse(clampf((Voyage.carte(v.global_position).z - 1392.) * .2, -1., 1.), 1.)
		_presse(0., 1.); await att(.55); await photo("ro_vol"); await att(1.1); await photo("ro_saut"); g.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(215., -50.3, 1392.))); v.linear_velocity = Vector3(21., 0., 0.); await att(1.25); await photo("ro_choc"); await att(1.9); await photo("ro_bilan"); _presse(0., 0.); g._sortir(1); await att(2.)
	if veut.call(["ro_gustave", "ro_ticket"]):
		J.joueur.aller(Transform3D(Basis(), Livraison.OU + Vector3(.5, .02, -2.6))); J.joueur.lacet = PI + .2; J.joueur.tangage = -.22; await att(1.2); await photo("ro_gustave"); J.livraison.demander("prendre"); g.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(20, .1, 20.2))); g.demander("monter", 0, 0); await att(1.); g.choque.rpc(0, Vector3.ZERO, .5); await att(1.2); await photo("ro_ticket"); g._sortir(1); await att(1.)
	if veut.call(["ro_oeuf", "ro_tache", "ro_ecran", "ro_main"]):
		J.joueur.aller(Transform3D(Basis(), Vector3(4., .02, 21.4))); J.joueur.lacet = .9; await att(.8); J.oeufs.sortir(); await att(.8); await photo("ro_oeuf"); J.joueur.lacet = -1.4; await att(.5); await photo("ro_main"); J.joueur.lacet = .9
		g.teleporte(0, Transform3D(Basis(Vector3.UP, .5), Vector3(0.6, .1, 18.6))); await att(.6)
		for k in 5: var d := v.global_position + Vector3(.9 - .5 * k, .62 + .06 * k, .5 * k) - J.joueur.cam.global_position; J.joueur.lacet = atan2(-d.x, -d.z); J.joueur.tangage = atan2(d.y, Vector2(d.x, d.z).length()); await att(.3); J.oeufs.genre = "oeufs" if k != 2 else "tomates"; Oeufs.ajouter("tomates", 1); J.oeufs.lancer(); await att(.8)
		await photo("ro_tache"); J.oeufs._ecran.append({"t": .4, "g": "oeufs", "q": Vector2(.42, .36), "k": 3}); J.oeufs._ecran.append({"t": 1.2, "g": "tomates", "q": Vector2(.72, .30), "k": 5}); await att(.3); await photo("ro_ecran")
	if veut.call(["ro_shop", "ro_carte", "ro_depart", "ro_perdu"]):
		Carnet.d.jetons = 640; await poser_a(-23.4, 41.9, PI / 2); await att(.4); var b: Boutique = J.stands[6]; b.ouvrir(); await att(.8); b.onglet = 3; b.ligne = 0; b._montrer(); await att(1.); await photo("ro_shop");
		b.ligne = 1; b._montrer(); await att(1.); await photo("ro_x"); b.quitter(); await att(.6)
		await poser_a(12., 21., -PI / 2); J.rallye.depart(1, Vector3(60., -53.4, 1281.), "L'aérodrome", Reseau.horloge() + 1500); await att(.62); var fige := func() -> void: if not J.rallye.e.is_empty(): J.rallye.e.h = Reseau.horloge() + 1750
		get_tree().process_frame.connect(fige); await photo("ro_depart"); get_tree().process_frame.disconnect(fige); J.rallye.fini(); J.figures._bilan = {"n": 1240, "t": 0., "ok": false, "l": "Dérapage  +  Saut de 21 m"}; await att(.55); await photo("ro_perdu")
func _carton() -> void:   # la carte du telephone, avec la ligne AirPlay
	Reglages.d.prenom = "Marcel"; await poser_a(3.6, 1.8, PI); J.radios[0].relier(); await att(.5); print("  ", Airplay.ici.nom, " ", Airplay.ici._ok, " ", Radio.telephone.adresse); await photo("ca_carte"); Radio.telephone.fermer(); await att(.5)
func _tele() -> void:   # l'ecran du salon : CHEZTOI_ESSAI=1 CHEZTOI_NAVIGATEUR=... et la page d'essai
	var c: Camera3D; var t := J.tele; var u: String = o.get("film", "http://127.0.0.1:8765/soir.html")
	var V := [["te_eteint", Vector3(6.3, 1.35, -2.2), Vector3(0., 1.2, -2.2), 70.], ["te_canape", Vector3(6.3, 1.35, -2.2), Vector3(0., 1.6, -2.2), 70.], ["te_dehors", Vector3(-.4, 1.5, -2.6), Vector3(7., 1.6, -2.2), 75.], ["te_haut", Vector3(7.2, 2.3, 1.8), Vector3(1.5, 1.2, -3.), 80.], ["te_table", Vector3(5.3, .95, -2.5), Vector3(4.9, .47, -2.0), 50.]]
	c = _cam(V[0][1], V[0][2], V[0][3]); await att(.5); await photo("te_eteint"); c.queue_free(); poser_a(3.9, -1.5, 2.); await att(.8); await photo("te_offre"); t.mettre(u); var r := Time.get_ticks_msec()
	while (t.nav.images < 8 or t._allume < 1.) and Time.get_ticks_msec() - r < 40000: await att(.1)
	print("  images ", t.nav.images, " ", t.nav.etat, " ", t.nav.erreur)
	for n: Array in V.slice(1): c = _cam(n[1], n[2], n[3]); await att(.6); await photo(n[0]); c.queue_free()
	J.joueur.cam.make_current(); t.ouvrir(); await att(2.); await photo("te_main"); t.nav.plein(false); r = Time.get_ticks_msec()
	while Time.get_ticks_msec() - r < 1500: await att(.1)
	await photo("te_page"); t.quitter()