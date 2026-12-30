extends Node3D
## Le film de presentation : la vraie partie, jouee par des touches simulees et enregistree par le moteur avec le son.
## godot --write-movie film.avi --fixed-fps 30 outils/film.tscn -- --sans-auto --de=0 --a=9
var P: Node3D; var J: Jeu; var L: Joueur; var o := {}; const FPS := 30.
var noir := ColorRect.new()
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	seed(5); var plans := [ecran, porte, vestiaire, terrasse, plongeon, bousculade, comptoir, billard, canape, fin, seau, des, flechettes, gobelets, danse, gain, arrivee, dans_la_piscine, boutique, chez_soi, flagrant, gifle, photo, melange]; var de := int(o.get("de", "0")); var fin_ := int(o.get("a", str(plans.size() - 1))); RenderingServer.render_loop_enabled = de == 0
	if de == 0: await ecran()
	P = load("res://principal.tscn").instantiate(); add_child(P); RenderingServer.render_loop_enabled = false; var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl); noir.color = Color.BLACK; noir.set_anchors_preset(Control.PRESET_FULL_RECT); noir.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(noir)
	if not P.pret: await P.charge
	Reglages.d.qualite = 2; Reglages.d.auto = 0; Reglages.appliquer(get_viewport(), P.jeu); get_viewport().msaa_3d = Viewport.MSAA_DISABLED; get_viewport().scaling_3d_scale = 1. if o.has("essai") else .85; AudioServer.set_bus_volume_linear(0, .9); J = P.jeu; L = J.joueur; P.hud._duree = 0.; await att(1.); print("DEBUT ", Engine.get_frames_drawn(), " ", Engine.get_process_frames())
	if de >= 3: P._entrer(); await att(1.8)
	for i in range(maxi(de, 1), fin_ + 1): L = J.joueur; await plans[i].call(); couper()
	print("FINI ", Engine.get_process_frames()); get_tree().quit()
var _n := 0; var _vu := false   # --essai=1 : pas de film, une photo toutes les 0,8 s
func att(s: float) -> void: for i in int(s * FPS): await pas_()
func _process(_dt: float) -> void: if Reseau.ici != null: Reseau.ici._avance = int(Engine.get_process_frames() * 1000. / FPS) - Time.get_ticks_msec()   # le film a son heure a lui : une image, un trentieme de seconde
func pas_() -> void:
	await get_tree().process_frame
	if not o.has("essai") or not _vu: return
	_n += 1
	if _n % 24 == 1: RenderingServer.render_loop_enabled = true; await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/f_%s_%03d.jpg" % [o.sortie, o.get("de", "0"), _n / 24], .9); RenderingServer.render_loop_enabled = false
func voir() -> void: RenderingServer.render_loop_enabled = not o.has("essai"); _vu = true; noir.visible = false; print("PLAN ", Engine.get_process_frames())
func couper() -> void: _vu = false; print("COUPE ", Engine.get_process_frames()); RenderingServer.render_loop_enabled = false; noir.visible = true; for a: String in ["avancer", "reculer", "gauche", "droite", "courir", "agir", "sauter"]: Input.action_release(a)
func touche(k: int) -> void: for b: bool in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = b; Input.parse_input_event(e); await get_tree().process_frame
func ici(x: float, z: float, cap: float, vue: float, haut := -.12) -> void: L.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z))); L.lacet = vue; L.tangage = haut; L._c = Vector3.INF
func tourner(vers: float, s: float, haut := INF) -> void:   # mouvement de souris souple
	var a := L.lacet; var b := L.tangage; var n := int(s * FPS)
	for i in n: var k := smoothstep(0., 1., (i + 1.) / n); L.lacet = lerpf(a, vers, k); L.tangage = b if haut == INF else lerpf(b, haut, k); await get_tree().process_frame
func ecran() -> void:
	print("PLAN ", Engine.get_process_frames()); var c := Chargement.new("comptoir"); add_child(c)
	for i in 84: c.part = clampf(i / 66., 0., 1.); await get_tree().process_frame
	print("COUPE ", Engine.get_process_frames()); c.queue_free()
func porte() -> void:
	P.menu._p += Vector3(-.5, .05, -.6); voir(); await att(.7)
	for i in 4: P.menu.porte.survol = i; P.menu._clavier = false; await att(.42)
	P.menu.porte.survol = 1; await att(.3); P.menu.porte.activer(1); await att(1.6)
func vestiaire() -> void:
	voir(); var v: Platine = P.menu.vest
	for x: Array in [[5, 1, .7], [4, 1, .55], [4, 1, .55], [2, 1, .5], [0, 1, .9], [0, 1, .9], [0, 1, .8], [4, 1, .6], [5, 3, .9]]:
		v.survol = x[0]; await att(.12); for k: int in x[1]: v.activer(x[0], 1)
		await att(x[2])
	Reglages.d.animal = "lapin"; Reglages.d.tenue = {}; P.menu._relire(); P.menu.ouvrir("porte"); couper(); await att(1.5); P.menu.porte.survol = 0; voir(); await att(.5); P.menu.porte.activer(0); await att(2.9); L = J.joueur
func terrasse() -> void:
	ici(-7.2, -7.2, PI / 2, -PI / 2 + .5); await att(.6); voir(); Input.action_press("avancer"); L.lacet = -PI / 2 + .5; tourner(-PI / 2 - .25, 1.6); await att(1.6); Input.action_press("courir"); await att(.6); L.veut_sauter = .13; Input.action_press("sauter"); await att(.35); Input.action_release("sauter"); await att(.55); Input.action_release("courir"); await att(.5); Input.action_release("avancer"); await att(.7)
func plongeon() -> void:
	ici(-1.4, -4.9, PI, 0., -.16); await att(.6); voir(); Input.action_press("avancer"); await att(1.35); L.veut_sauter = .13; Input.action_press("sauter"); await att(.5); Input.action_release("sauter"); await att(1.0); tourner(-.9, 2.6, -.26); await att(1.7); Input.action_release("avancer"); await att(1.2)
func bousculade() -> void:
	var b: Pote = null
	for g in J.potes: if g.p.espece == "ours": b = g
	b.aller(Transform3D(Basis(Vector3.UP, -.4), Vector3(1.0, .02, -6.7))); ici(-.9, -6.7, PI / 2, -PI / 2 + .95, -.10); await att(.9); voir(); Input.action_press("droite"); L.lacet = .55; await att(.35); Input.action_release("droite"); Input.action_press("avancer"); L.lacet = -PI / 2 + .1; await att(.42); Input.action_release("avancer"); L.cap = PI / 2; J.pousser(); await att(.3); tourner(-PI / 2 + .9, 1.6); await att(4.4); b.aller(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-6.55, 0, .9)))
func comptoir() -> void:
	ici(-3.2, .3, -PI / 2, PI / 2 - .5, -.10); await att(.8); voir(); Input.action_press("avancer"); L.lacet = PI / 2 - .25; await att(.62); Input.action_release("avancer"); await att(.35); await touche(KEY_E); await att(.8); await touche(KEY_E); await att(.5); tourner(PI / 2 + 1.15, 1.8, -.08); await att(.9); Input.action_press("agir"); await att(.1); Input.action_release("agir"); await att(3.0)
func billard() -> void:
	J.mains.poser(); if L.siege != null: L.lever_du_siege()
	ici(-2.65, -2.35, PI / 2, -PI / 2, -.12); await att(.8); voir(); await att(.5); await touche(KEY_E); await att(1.1); Input.action_press("agir"); await att(1.15); Input.action_release("agir"); await att(3.4); await touche(KEY_E); await att(.2)
func canape() -> void:
	L.asseoir(J.sieges[7]); L.lacet = PI + .9; L.tangage = -.05; L.recul = 2.3; await att(.9); await touche(KEY_G); await att(.4); voir(); tourner(PI + 1.95, 4.6, -.10); await att(1.6); Input.action_press("agir"); await att(.1); Input.action_release("agir"); await att(3.6)
func fin() -> void:
	P.menu.titre.visible = true; P._pause(); P.menu.ouvrir("porte", true); await att(.3); P.menu._p = Vector3(-6.6, 1.9, -9.6); P.menu._v = Vector3(-3., 1.2, -2.); voir(); await att(3.4)
func attendre(f: Callable, max_ := 20.) -> void: for i in int(max_ * FPS): if not f.call(): await get_tree().process_frame
func seau() -> void:   # un mensonge pris : on tire la chainette, et le seau est plein
	var t := J.tables[0]; L.asseoir(J.sieges[0]); await attendre(func() -> bool: return t.vue.is_empty(), .8); t.demande.rpc_id(1, "lancer", 0); await attendre(func() -> bool: return not t.vue.get("act", []).is_empty()); voir(); await att(.7); t.pris = 1; await att(.35); t.pris = 5; await att(.5); t.demande.rpc_id(1, "poser", 5); t.partie._mouille = true; await att(1.4); couper()
	for k in 600:
		if t.vue.get("ph", "") in ["chaine", "suite"]: break
		if not t.vue.get("act", []).is_empty(): t.demande.rpc_id(1, "menteur", 0)
		t.partie._mouille = true; await att(.05)
	voir(); L.lacet -= .15; await att(4.2)
func des() -> void:
	var t := J.tables[0]; L.asseoir(J.sieges[3]); await att(.8); t.demande.rpc_id(1, "lancer", 1); await attendre(func() -> bool: return not t.vue.get("act", []).is_empty()); voir(); await att(1.3); t.demande.rpc_id(1, "annoncer", t.pari[0] * 10 + t.pari[1]); await att(1.2); couper()
	for k in 600:
		if t.vue.get("ph", "") != "annonces": break
		var x: Array = t.vue.get("act", []); if not x.is_empty(): t.demande.rpc_id(1, "menteur" if x.any(func(y: Array) -> bool: return y[0] == "menteur") else "annoncer", 0 if x.any(func(y: Array) -> bool: return y[0] == "menteur") else t.pari[0] * 10 + t.pari[1])
		await att(.05)
	voir(); await att(2.4)
func flechettes() -> void:
	var s: Flechettes = J.stands[1]; ici(8.72, -7.9, 0., PI, -.05); await att(.8); s.demander("entrer"); await att(.3); if not s.actif: s.prendre()
	await att(.9); voir(); for k in 2: Input.action_press("agir"); await att(.75); Input.action_release("agir"); await att(1.05)
	s.quitter()
func gobelets() -> void:
	var s: Pong = J.stands[2]; ici(-7.75, -9.7, PI, 0., -.1); await att(.6); s.demander("entrer"); await att(.3); if not s.actif: s.prendre()
	await att(1.2); voir(); await att(.7); var c := s._cote(); s.demander("lancer", [Vector3(Pong.C.x + .1, 1.3, Pong.C.z + c * (Pong.L + .2)), viser_gobelet(s, c)]); await att(2.6); s.quitter()
func danse() -> void:   # l'enceinte par terre, les amis autour, les chapeaux gagnes
	var r := J.radios[1]; J.renvoyer_les_habitues(); var l := Coffre.LISTE.keys(); var a := ["ours", "canard", "chat", "cochon", "lapin", "chat", "ours"]; var ou := Vector3(-1.4, .02, -7.3); r.demande.rpc_id(1, "suivant", 0); ici(6., -7., PI, 0., -.16)
	for i in 6:
		var b := Pote.new(a[i], [["h_hoodie", "h_tshirt", "h_chemise"][i % 3], "b_jean", "pieds" if a[i] == "canard" else "chaussures", l[i]] + (["avantbras"] if i % 3 else []), {"haut": ["8e3b2e", "2f5d62", "d9a441", "44527a", "6b7a3a", "a0567a"][i]}); J.add_child(b); b.regarde = L; b.aller(Transform3D(Basis(Vector3.UP, PI + (i - 2.5) * .2), ou + Vector3((i - 2.5) * .95, 0, .5 * float(i % 2)))); b.p.qualite(2)
	await att(1.2)
	for b in J.get_children(): if b is Pote and b.p.espece != "": b.p.gesticuler(24 + b.get_index() % 8)
	await att(.6); var c := Camera3D.new(); add_child(c); c.fov = 46.; c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; c.make_current(); voir()
	for i in int(5. * FPS): var k := smoothstep(0., 1., i / (5. * FPS)); c.global_position = ou + Vector3(lerpf(2.9, -1.3, k), 1.25, -4.6 + .5 * k); c.look_at(ou + Vector3(lerpf(.5, -.3, k), 1.0, 0)); await get_tree().process_frame
	c.queue_free(); L.cam.make_current()
func gain() -> void:
	ici(-1., 3.9, PI, PI + PI + 2.5, -.1); J.mains.servir(true); await att(1.2); voir(); await att(.3); J.fete(850); await att(1.1); L.p.gesticuler(4); await att(1.2); L.p.gesticuler(3); await att(1.6)
func viser_gobelet(s: Pong, c: float) -> Vector3:   # cherche un lancer qui rentre, avec la vraie physique
	var o := Vector3(Pong.C.x + .1, 1.3, Pong.C.z + c * (Pong.L + .2))
	for k in 400:
		var v := Vector3(randf_range(-.4, .4), randf_range(.8, 2.4), -c * randf_range(2.2, 4.4)); var m := {"o": o, "v": v, "in": -1, "r": false}
		for i in 400: if Pong.pas(m, [s.e.v[0], s.e.v[1]], 1. / 240.) == "dans" or m.o.y < .2: break
		if m.in >= 0 and m.in / 6 == (1 if c < 0. else 0): return v
	return Vector3(0, 1.6, -c * 3.)
func _cam(o_: Vector3, v: Vector3, champ := 48.) -> Camera3D: var c := Camera3D.new(); c.fov = champ; c.far = 900.; c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(c); c.look_at_from_position(o_, v); c.make_current(); return c
func _finir(c: Camera3D) -> void: c.queue_free(); L.cam.make_current()
func _volant(v: Vehicule, but: Vector3, vmax: float, rayon: float, max_ := 12.) -> void:   # conduit avec les memes touches qu'un joueur
	for i in int(max_ * FPS):
		await pas_(); var l := v.global_transform.affine_inverse() * but; if Vector2(l.x, l.z).length() < rayon: return
		var a := atan2(l.x, l.z); var va := v.linear_velocity.dot(v.global_basis.z); _gaz(clampf(a * 2.4, -1., 1.), clampf((vmax * (1. - .6 * minf(absf(a), 1.)) - va) * .6, -1., 1.))
func _gaz(x: float, y: float) -> void:
	for q: Array in [["gauche", x], ["droite", -x], ["avancer", y], ["reculer", -y]]:
		if q[1] > .02: Input.action_press(q[0], q[1])
		else: Input.action_release(q[0])
func arrivee() -> void:
	var v: Vehicule = J.garage.engins[0]; v.placer(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(40, .1, 18.4))); J.garage.demander("monter", 0, 0); await att(1.0); v.linear_velocity = Vector3(-9, 0, 0); await _volant(v, Vector3(33, 0, 18.4), 13., 3., 2.); voir(); await _volant(v, Vector3(24, 0, 18.4), 14., 4.); touche(KEY_H); await _volant(v, Vector3(16.5, 0, 17.6), 8., 4.); await _volant(v, Vector3(14., 0, 10), 7., 3.); await _volant(v, Vector3(13.9, 0, -2), 7., 4.); _gaz(0, -.6); await att(.7); _gaz(0, 0); await att(.3)
	J.garage.demander("descendre", 0, 0); J.garage.demander("depanneuse", 0, 0); await att(.5)
func dans_la_piscine() -> void:
	var v: Vehicule = J.garage.engins[0]; v.placer(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(10.4, .3, -11.4))); J.garage.demander("monter", 0, 0); await att(.8); P.hud.visible = false; var c := _cam(Vector3(4.6, 1.9, -5.4), Vector3(4., .4, -11.4), 60.); voir(); _gaz(0, 1); v.linear_velocity = Vector3(-6, 0, 0); touche(KEY_H)
	for i in int(3.4 * FPS): c.look_at(v.vue.origin.lerp(Vector3(1.5, .3, -11.2), .35) + Vector3(0, .3, 0)); await pas_()
	_gaz(0, 0); _finir(c); P.hud.visible = true; J.garage.demander("descendre", 0, 0); J.garage.demander("depanneuse", 0, 0); await att(.6)
func boutique() -> void:
	Carnet.d.jetons = 2400; ici(-23.4, 41.9, PI / 2, -PI / 2, -.1); await att(.9); var b: Boutique = J.stands[6]; b.ouvrir(); await att(.8); voir(); await att(.8); for k in 3: b.ligne += 1; b._montrer(); await att(.75)
	b.onglet = 1; b.ligne = 6; b._montrer(); await att(1.4); b.quitter()
func chez_soi() -> void:
	Carnet.d.jetons = 6400; ici(-3.4, -5.6, PI, 0., -.12); L.cap = PI; await att(.8); var m := J.maison; m.ouvrir(); await att(.5); voir()
	for x: Array in [["flamant", 3], ["nain", 4]]: m.ligne = x[1]; m._montrer(x[0]); await att(.8); m._poser(); await att(.5); L.lacet += .35
	couper(); m.quitter(); ici(7., -15., PI, 0.); P.hud.visible = false; var c := _cam(Vector3(-2.6, 1.9, 2.6), Vector3(5.2, .9, -2.2), 72.); await att(.4); voir()
	for q: Dictionary in [{}, {"murs": 1, "feutre": 2, "cuir": 1, "velours": 3, "tapis": 1}, {"murs": 5, "feutre": 5, "cuir": 4, "velours": 1, "tapis": 5}]: m.colorer(q); await att(.75)
	m.colorer({}); await att(.5); _finir(c); P.hud.visible = true
func flagrant() -> void:   # il triche, on le voit, on le denonce
	var t := J.tables[0]; L.asseoir(J.sieges[0]); await att(.8); t.demande.rpc_id(1, "lancer", 2); await attendre(func() -> bool: return not t.vue.get("act", []).is_empty()); J.triche._bots = 999.; var b := 0
	for q: Dictionary in t.vue.p: if q.id < 0 and not q.dehors: b = q.id
	if b == 0: return
	var d := J.qui(b).global_position + Vector3(0, .8, 0) - L.cam.global_position; L.lacet = atan2(-d.x, -d.z); await att(.5); voir(); await att(.5); J.triche.tenter(b, 0); J.triche.en[b].ok = false; await att(2.1); await touche(KEY_J); J.triche.accuser(1, b); await att(3.2)
func gifle() -> void:
	var b: Pote = null
	for g in J.potes: if g.p.espece == "ours": b = g
	if L.siege != null: L.lever_du_siege()
	if b.siege != null: b.lever_du_siege()
	b.aller(Transform3D(Basis(Vector3.UP, PI), Vector3(-1.2, .02, -5.6))); ici(-1.2, -7.0, 0., PI + .5, -.1); L.cap = 0.; await att(.8); var c := _cam(Vector3(1.5, 1.35, -7.9), Vector3(-1.1, 1.1, -6.1), 48.); voir(); await att(.5); await touche(KEY_C); await att(3.4); _finir(c)
func photo() -> void:
	J.renvoyer_les_habitues(); var a := ["ours", "canard", "chat", "cochon"]; ici(.2, -8., PI, 0., -.1); L.cap = 0.; L.aller(Transform3D(Basis(Vector3.UP, 0.), Vector3(.15, .02, -8.1)))
	for i in 4:
		var b := Pote.new(a[i], [["h_hoodie", "h_tshirt", "h_chemise"][i % 3], "b_jean", "pieds" if a[i] == "canard" else "chaussures", Coffre.LISTE.keys()[i]] + (["avantbras"] if i % 3 else []), {"haut": ["8e3b2e", "2f5d62", "d9a441", "44527a"][i]}); J.add_child(b); b.p.qualite(2); b.aller(Transform3D(Basis(Vector3.UP, 0.), Vector3([-1.5, -.7, .95, 1.75][i], .02, -8.1 - .25 * (i % 2)))); b.regarde = null; b.p.gesticuler([8, 9, 10, 1][i])
	var c := _cam(Souvenirs.OEIL + Vector3(0, 0, .3), Souvenirs.VERS, 50.); await att(.5); J.souvenirs.prete(Reseau.horloge() + 2100); L.p.gesticuler(8); voir(); await att(2.6)
	J.souvenirs.resultat([["Le plus gros tricheur", "Simone", "pris 3 fois"], ["Le plus giflé", "Marcel", "14 coups reçus"], ["Meilleur créneau", "Jojo", "1 fois dans la piscine"], ["Le plus riche", "Nadia", "+2 350 jetons ce soir"]]); await att(3.6); _finir(c)
func melange() -> void:
	pass
