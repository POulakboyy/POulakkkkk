extends Node
## Essai de la rue sans ecran : les voisins roulent, on les ejecte, la course, la petanque, les frites, les canards, les fusees. -- --sans-auto --fenetre --sans-box [trafic|course|petanque|divers]
var P: Node3D; var J: Jeu; var rate := 0
func ok(b: bool, t: String) -> void: print("  ok   " if b else "  RATE ", t); rate += 0 if b else 1
func att(s: float) -> void:
	for i in int(s * 60.): await get_tree().physics_frame
func _ready() -> void:
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; P._entrer(); await att(1.); Reseau.ici.dit.connect(func(t: String) -> void: print("       > ", t)); Carnet.d.jetons = 5000
	for x: String in ["trafic", "course", "petanque", "divers"]: if x in OS.get_cmdline_user_args(): await call(x)
	print("rate : ", rate); get_tree().quit()
func trafic() -> void:
	var T := J.trafic; for i in 20: var s := i * Trafic.TOUR / 20. + 1.; if absf(wrapf(Trafic.ou_sur(Trafic.point(s)) - s, -100., 100.)) > .05 or absf(Quartier._ecart_route(Trafic.point(s).x, Trafic.point(s).z)) > .1: ok(false, "point %.1f -> %.1f" % [s, Trafic.ou_sur(Trafic.point(s))])
	J.joueur.aller(Transform3D(Basis(), Vector3(16., .1, 13.))); var fait := {}; var av := {}; for i in 3: fait[i] = 0.; av[i] = T._ia[i].s
	var ecart := 0.; var arrets := 0; var g0 := T.gens[3].global_position
	for k in 60 * 45:
		await get_tree().physics_frame
		if "trace" in OS.get_cmdline_user_args() and k % 180 == 0:
			for i in 3: var v_ := J.garage.engins[6 + i]; print("       %d %s va %.1f gaz %.2f br %.2f devant %s ia %s" % [i, v_.global_position.snapped(Vector3.ONE * .1), v_.linear_velocity.dot(v_.global_basis.z), v_.gaz, v_.braque, T._obstacle(v_, 3.), T._ia[i]])
			print("       josiane ", T.gens[3].global_position.snapped(Vector3.ONE * .1), " envie ", T.gens[3].envie, " but ", T.gens[3].but().snapped(Vector3.ONE * .1), " loin ", T.gens[3]._loin)
		for i in 3: var s := Trafic.ou_sur(J.garage.engins[6 + i].global_position); fait[i] += wrapf(s - av[i], -100., 100.); av[i] = s; var o := J.garage.engins[6 + i].global_position; ecart = maxf(ecart, Quartier._ecart_route(o.x, o.z)); if J.garage.engins[6 + i].linear_velocity.length() < .3: arrets += 1
	for i in 3: ok(absf(fait[i]) > 90., "%s a fait %.0f m en 45 s, sens %d" % [Trafic.GENS[i].nom, fait[i], Trafic.GENS[i].sens])
	ok(ecart < 4.2, "personne ne sort de la route (%.1f m de l'axe), %d images a l'arret" % [ecart, arrets]); ok(T.gens[3].global_position.distance_to(g0) > 8., "Josiane se promene (%.1f m) y %.2f" % [T.gens[3].global_position.distance_to(g0), T.gens[3].global_position.y])
	for i: int in [3, 4, 5]: ok(T.gens[i].global_position.distance_to(T.gens[i].but()) < 3.5, "%s a l'heure, a %.1f m" % [Trafic.GENS[i].nom, T.gens[i].global_position.distance_to(T.gens[i].but())])
	var v := J.garage.engins[7]; J.joueur.aller(Transform3D(Basis(), Trafic.point(Trafic.ou_sur(v.global_position) - 14., 1.75) + Vector3(0, .1, 0))); var t := 0.; while v.linear_velocity.length() > .2 and t < 12.: await get_tree().physics_frame; t += 1. / 60.
	ok(t < 12. and J.joueur.p.chute == null, "Monique s'arrete devant moi en %.1f s" % t); await att(3.); ok(v.klaxon or T._ia[1].attend > 1.5, "elle klaxonne (%.1f)" % T._ia[1].attend)
	J.joueur.aller(Transform3D(Basis(), v.vue * Vector3(1.6, .1, 0))); await att(.3); var o := T.offres(J.joueur.global_position); ok(not o.is_empty() and str(o).contains("Virer"), "on peut la virer : %s" % str(o).left(140)); T.virer(1); await att(.6)
	ok(J.joueur.monture == v and v.pilote() == Reseau.moi(), "au volant de sa voiture"); ok(T.gens[1].monture == null, "Monique est dehors"); await att(5.); ok(T.gens[1].p.chute == null, "elle s'est relevee en %s" % T.gens[1].global_position.snapped(Vector3.ONE * .1)); J.garage.demander("descendre", 7); await att(.8); ok(J.joueur.monture == null, "descendu")
	J.joueur.aller(Transform3D(Basis(), Vector3(0., .1, 0.))); t = 0.; while v.pilote() != -102 and t < 60.: await get_tree().physics_frame; t += 1. / 60.
	ok(v.pilote() == -102 and T.gens[1].monture == v, "elle l'a reprise apres %.0f s" % t); J.joueur.aller(Transform3D(Basis(), T.gens[3].global_position + Vector3(0, .05, 1.))); await att(.3); T.poches(3); await att(3.); T.causer(3)
	var n := J.armes.numero(T.gens[4]); ok(J.qui(n) == T.gens[4], "numero %d" % n); J.armes.frappe_de(Reseau.moi(), "gifle", n, Vector3.RIGHT); await att(3.); J.garage.demander("monter", 9, 0); await att(.5); ok(J.garage.engins[9].pilote() == Reseau.moi() and J.garage.engins[9].alarme > 5., "l'alarme du voisin hurle"); J.garage.demander("descendre", 9); await att(.5)
func _suivre(v: Vehicule, d: float) -> void:   # un pilote correct sur l'axe
	var a := v.global_transform.affine_inverse() * Trafic.point(Trafic.ou_sur(v.global_position) + 5. + d * .4, -1.2); var va := v.linear_velocity.dot(v.global_basis.z); var g := atan2(a.x, a.z)
	for x: Array in [["gauche", clampf(g * 2.4, -1., 1.)], ["droite", -clampf(g * 2.4, -1., 1.)], ["avancer", clampf((d - va) * .6, -1., 1.)], ["reculer", -clampf((d - va) * .6, -1., 1.)]]: (Input.action_press(x[0], minf(x[1], 1.)) if x[1] > .02 else Input.action_release(x[0]))
func course() -> void:
	var v := J.garage.engins[0]; J.garage.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Trafic.point(Course.S0 - 4., -1.75) + Vector3(0, .06, 0))); J.garage.demander("monter", 0, 0); await att(.6); ok(J.course.sur_la_ligne(v), "sur la ligne"); ok(str(J.garage.conduire(J.joueur)).contains("course"), "la course est proposee"); J.course.demander("lancer"); await att(1.)
	var k := J.garage.engins[8]; ok(J.course.e.ph == "attente" and Course.RIVAL in J.course.e.l and k.global_position.distance_to(v.global_position) < 6., "Kevin est la, a %.1f m" % k.global_position.distance_to(v.global_position)); var t := 0.; var fin := Time.get_ticks_msec() + 12000; while J.course.e.ph != "course" and Time.get_ticks_msec() < fin: await get_tree().physics_frame; t += 1. / 60.
	ok(J.course.e.ph == "course", "depart apres %.1f s" % t); t = 0.; var kmax := 0.; while J.course.e.ph == "course" and not J.course.e.fini and t < 150.: await get_tree().physics_frame; t += 1. / 60.; _suivre(v, 11.5); kmax = maxf(kmax, k.linear_velocity.length()); if int(t * 60.) % 900 == 0: print("       ", J.course.panneau().lignes)
	for a: String in ["gauche", "droite", "avancer", "reculer"]: Input.action_release(a)
	ok(J.course.e.fini, "finie en %.0f s : %s ; Kevin a %.1f m/s ; %s" % [t, J.course.e.txt, kmax, J.course.e.arr]); print("       record ", Carnet.d.record_course); await att(10.); ok(J.course.e.ph == "", "ligne rangee"); J.garage.demander("descendre", 0); await att(.5)
func petanque() -> void:
	var S: Petanque = J.stands.filter(func(s: Stand) -> bool: return s is Petanque)[0]; J.joueur.aller(Transform3D(Basis(), Vector3(Petanque.C.x, .1, Petanque.LIGNE))); await att(.3); print("       ", str(S.offres(J.joueur.global_position)).left(200)); S.demander("entrer"); await att(2.); ok(S.inscrit(), "inscrit, %d joueurs %s" % [S.e.l.size(), S.e.l])
	var t := 0.; var n := 0; var bons := []; var menes := 0; var txt := ""
	while not S.e.fini and t < 400.:
		await get_tree().physics_frame; t += 1. / 60.; if S.e.txt != txt: txt = S.e.txt; if txt.contains("marque"): menes += 1; print("       %s  %s" % [txt, S.e.p])
		if S.a_moi() and S.sim.is_empty() and S.e.n[S.e.t] > 0: await att(.2); if S.a_moi() and S.sim.is_empty() and S.e.n[S.e.t] > 0: S.coup_bot(S.e.t); n += 1; await att(.4)
		if S.e.d > 0. and S.sim.is_empty(): bons.append(S.e.d)
	bons.sort(); ok(S.e.fini, "partie finie en %.0f s, %d menes, %s, plus proche mediane %.2f m" % [t, menes, S.e.p, bons[bons.size() / 2] if not bons.is_empty() else -1.]); ok(S.triches(0).size() == 0 or S.triches(0).size() == 2, "triches"); S.demander("encore"); await att(1.)
	if S.a_moi(): S.prendre(); await att(1.); ok(S.actif, "a moi de lancer"); Input.action_press("agir"); await att(1.); Input.action_release("agir"); await att(2.5); ok(S.e.b.size() + int(not S.sim.is_empty()) > 0, "ma boule est partie : %s" % str(S.e.b))
	if S.actif: S.quitter()
	S.demander("sortir"); await att(.4); ok(not S.inscrit() and J.joueur.p.visible, "sorti")
func divers() -> void:
	var F := J.friterie; J.joueur.aller(Transform3D(Basis(), Friterie.OU + Vector3(0, .1, 0))); await att(.6); ok(J.trafic.gens[6].p.visible and J.trafic.gens[6].global_position.distance_to(Vector3(-4.5, .47, 27.25)) < .1, "Gustave est a son poste"); ok(F.offres(J.joueur.global_position).size() == 3, "la carte"); var j0: int = Carnet.d.jetons; F.commander(1); await att(3.); ok(J.mains.verre != null and J.mains.verre.has_meta("frites") and Carnet.d.jetons == j0 - 12, "un cornet en main, %d jetons" % (j0 - Carnet.d.jetons))
	var c0 := J.canards.l[0].p as Vector3; J.canards.l[0].p = J.joueur.global_position + Vector3(6, 0, 0); await att(5.); ok((J.canards.l[0].p as Vector3).distance_to(J.joueur.global_position) < 1.6, "les canards ont suivi les frites : %.1f m" % (J.canards.l[0].p as Vector3).distance_to(J.joueur.global_position)); J.mains.ivresse = .5
	for i in 4: J.mains.boire(); await att(1.6)
	ok(J.mains.ivresse < .45 and J.mains.niveau < .9, "les frites epongent : %.2f, reste %.2f" % [J.mains.ivresse, J.mains.niveau]); J.mains.poser(); await att(.6)
	for i in 6: F._mystere(i); await att(1.8)
	await att(3.); J.joueur.aller(Transform3D(Basis(), Artifice.OU + Vector3(0, .1, 1.1))); await att(.3); ok(J.artifice.offres(J.joueur.global_position).size() == 3, "les mortiers"); J.artifice.lance(0, 5); J.artifice.lance(1, 12); await att(1.); ok(J.artifice._g.size() >= 2, "deux fusees en l'air"); await att(5.); ok(J.artifice._g.filter(func(g: Dictionary) -> bool: return not g.loin).is_empty(), "retombees")
	var v := J.garage.engins[0]; J.canards.l[2].p = Vector3(20, 0, 18.5); J.joueur.aller(Transform3D(Basis(), Vector3(20, .1, 12))); J.garage.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(16, .1, 18.5))); await att(.2); v.linear_velocity = Vector3(9, 0, 0); await att(.5); ok(J.canards.l[2].peur > 0., "le caneton a saute de cote"); print("       canard parti de ", c0)
