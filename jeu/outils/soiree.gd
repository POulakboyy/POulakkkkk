extends Node3D
## Vraie soiree a deux : deux jeux lances cote a cote, relies par le code, qui jouent ensemble. -- --role=hote|invite --rdv=dossier
var P: Node3D; var J: Jeu; var R: Reseau; var o := {}; var hote := false; var _n := 0; var rate := 0; var autre := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	hote = o.role == "hote"; if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; R = P.reseau; Carnet.d.jetons = 1000; Reglages.d.prenom = "Marcel" if hote else "Simone"; R.dit.connect(func(t: String) -> void: print("     « ", t, " »")); R.coupe.connect(func(t: String) -> void: print("     coupe : ", t))
	if hote: P._inviter(); await att(.5); dire("code " + R.code, R.code.length() == 8 and P.en_jeu and J.potes.size() == 4); var f := FileAccess.open(o.rdv + "/code", FileAccess.WRITE); f.store_string(R.code); f.close()
	else:
		while not FileAccess.file_exists(o.rdv + "/code"): await att(.2)
		await att(.3); R.rejoindre(Reseau.joli(FileAccess.get_file_as_string(o.rdv + "/code")).to_lower())
	for k in 60: if J.invites.is_empty(): await att(.2)
	await att(.6); dire("a deux : %d membres, %d habitues" % [R.membres.size(), J.potes.size()], R.membres.size() == 2 and J.potes.is_empty() and J.invites.size() == 1); if J.invites.is_empty(): finir(); return
	autre = J.invites.keys()[0]; var g: Invite = J.invites[autre]; dire("je vois %s, %s" % [g.nom, g.p.espece], g.nom == ("Simone" if hote else "Marcel") and g.p.espece == ("chat" if hote else "ours"))
	if not hote and o.has("seul") and not "_vehicule" in ("_" + str(o.seul)): J.voyage.aller(0); J.garage.trajet = 0; J.joueur.aller(Transform3D(Basis(), Vector3(-1.1, .02, 1.6))); await att(.4)
	for x: String in ["_vehicule", "_dehors", "_course", "_personnel", "_maison", "_defis", "_positions", "_gestes", "_bousculer", "_coups", "_bar", "_table", "_ailleurs", "_triche", "_poker", "_flechettes", "_gobelets", "_billard", "_petard", "_ballon", "_radio", "_telephone", "_film", "_airplay", "_voix", "_roues", "_fermeture", "_depart"]:
		var l := ("_" + str(o.get("seul", ""))).split(","); if x == "_fermeture" and not x in l or x == "_depart" and "_fermeture" in l: continue
		if x in ["_film", "_airplay"] and not x in l: continue   # demandent un vrai navigateur, ou un faux iPhone
		if o.has("seul") and not x in l and x != "_depart": continue
		await rdv(); print("-- ", x.substr(1)); await call(x, g if is_instance_valid(g) else null)
	finir()
func finir() -> void: print("FIN ", rate, " rate"); get_tree().quit()
func dire(t: String, ok: bool) -> void: rate += int(not ok); print("ok   " if ok else "RATE ", t)
func att(s: float) -> void: await get_tree().create_timer(s).timeout
func rdv() -> void:   # les deux jeux s'attendent
	_n += 1; FileAccess.open("%s/%s%d" % [o.rdv, o.role, _n], FileAccess.WRITE).close(); var t := 0.
	while not FileAccess.file_exists("%s/%s%d" % [o.rdv, "invite" if hote else "hote", _n]) and t < 25.: await att(.05); t += .05
	await att(.25)
func aller(x: float, z: float, cap := 0.) -> void:
	if J.joueur.siege != null: J.joueur.lever_du_siege()
	J.joueur.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z))); J.joueur.cap = cap
func jusque(f: Callable, s := 6.) -> bool:
	var t := 0.; while t < s: 
		if f.call(): return true
		await att(.05); t += .05
	return false

func _vehicule(g: Invite) -> void:   # l'invite se reveille chez lui, sort, prend sa voiture ; l'hote le voit de loin, puis monte a cote
	var moi_: Marcheur = J.joueur; var lui: Marcheur = g
	if hote:
		var m := int(R.membres[autre].site); dire("il a sa maison : %s" % J.voyage.nom(m), m > 0); await rdv(); var loin := Voyage.carte(lui.global_position); var chez: Vector3 = J.voyage.maisons[m][1]; dire("il est chez lui, a %.0f m de moi" % loin.length(), loin.distance_to(chez) < 12. and loin.length() > 300.)
		var v := J.garage.engins[Garage.RESERVE + m - 1]; dire("sa voiture est devant chez lui", v.actif and Voyage.carte(v.vue.origin).distance_to(chez) < 25.); await rdv(); dire("il monte", await jusque(func() -> bool: return lui.monture == v and lui.place == 0, 5.)); if lui.monture == null: return
		await rdv(); var de := v.vue.origin; var saut := 0.; var avant := de; var t := 0.
		while t < 3.: await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; saut = maxf(saut, v.vue.origin.distance_to(avant) - v.vitesse.length() * dt * 1.6 - .03); avant = v.vue.origin
		dire("je la vois rouler %.1f m, plus gros a-coup %.3f m" % [de.distance_to(v.vue.origin), saut], de.distance_to(v.vue.origin) > 8. and saut < .25); dire("et lui dedans", lui.p.global_position.distance_to(v.pieds(0, lui).origin) < .02 and lui.p.assise != null)
		await rdv(); await att(1.6); dire("garee devant la villa %s" % v.vue.origin.snapped(Vector3.ONE * .1), v.vue.origin.distance_to(Vector3(14, 0, 5)) < 6.); J.garage.demander("monter", v.n, 1); dire("je monte a cote", await jusque(func() -> bool: return moi_.monture == v and moi_.place == 1, 2.)); await rdv(); var o := moi_.global_position; await att(1.8); dire("on m'emmene : %.1f m" % o.distance_to(moi_.global_position), o.distance_to(moi_.global_position) > 2.)
		await rdv(); J.garage.demander("descendre", v.n); dire("je descends", await jusque(func() -> bool: return moi_.monture == null, 2.)); dire("il descend", await jusque(func() -> bool: return lui.monture == null, 3.)); await att(.5); dire("sa place vue juste", lui.collision_layer == 2 and lui.p.assise == null)
	else:
		var m := int(R.membres[R.multiplayer.get_unique_id()].site); dire("je me reveille chez moi : %s %s" % [J.voyage.nom(m), moi_.global_position.snapped(Vector3.ONE * .1)], Voyage.k == m and m > 0 and Vector2(moi_.global_position.x, moi_.global_position.z).length() < 6.); await rdv()
		var v := J.garage.engins[J.garage.trajet - 1]; dire("ma voiture est dehors %s" % v.global_position.snapped(Vector3.ONE * .1), v.actif and v.global_position.length() < 22.); await rdv(); moi_.aller(Transform3D(Basis(), Vector3(-1.1, .02, 6.4))); J.garage.demander("monter", v.n, 0); dire("je monte", await jusque(func() -> bool: return moi_.monture == v and moi_.place == 0, 4.)); if moi_.monture == null: return
		dire("la route est tracee : %s" % J.decor.monde.distance_dite(Voyage.carte(v.global_position)), J.decor.monde.chemin(Voyage.carte(v.global_position), Monde.PORTAIL).size() > 40); await rdv(); Input.action_press("reculer"); await att(3.); Input.action_release("reculer"); await rdv(); J.garage.sauter_trajet(); await att(.8); dire("raccourci pris %s, repere %d" % [v.global_position.snapped(Vector3.ONE * .1), Voyage.k], v.global_position.x > 12. and Voyage.k == 0 and v.global_position.length() < 25.); await rdv()
		dire("il est a cote de moi", await jusque(func() -> bool: return lui.monture == v and lui.place == 1, 2.)); Input.action_press("reculer"); await att(1.6); Input.action_release("reculer"); await rdv(); await att(.6); J.garage.demander("descendre", v.n); dire("descendu", await jusque(func() -> bool: return moi_.monture == null, 2.)); await att(.5)
func _dehors(g: Invite) -> void:   # les voisins, les canards, les frites, les fusees et la petanque : les deux voient la meme chose
	aller(4. if hote else 2.5, 22.2); await att(1.5); var ecart := 0.; var bouge := 0.; var de: Array = J.trafic.gens.map(func(q: Passant) -> Vector3: return q.global_position)
	for k in 3:
		await rdv(); var t := Reseau.horloge() + 900; while Reseau.horloge() < t: await get_tree().process_frame
		var l := []; for q in J.trafic.gens: l.append([q.global_position.x, q.global_position.z])
		for c: Vector3 in J.canards.places(): l.append([c.x, c.z])
		var n := "%s/pos_%s_%d" % [o.rdv, o.role, k]; FileAccess.open(n, FileAccess.WRITE).store_string(JSON.stringify([t, l])); await rdv(); var a: Array = JSON.parse_string(FileAccess.get_file_as_string(n.replace(o.role, "invite" if hote else "hote")))
		for i in l.size():
			var d := Vector2(l[i][0], l[i][1]).distance_to(Vector2(a[1][i][0], a[1][i][1])); if d > 1.: print("     %d a %.1f m, decalage %d ms" % [i, d, int(a[0]) - t])
			ecart = maxf(ecart, d - absf(float(a[0]) - t) * .012)
	for i in 6: bouge = maxf(bouge, de[i].distance_to(J.trafic.gens[i].global_position))
	dire("voisins et canards au meme endroit chez les deux, a %.2f m pres" % ecart, ecart < 2.5); dire("ils ont bouge de %.0f m" % bouge, bouge > 10.); await rdv()
	aller(-4.6 if hote else -2., 24.8); await att(.6); if hote: Carnet.d.jetons = 500; J.friterie.commander(1)
	if hote: dire("servi", await jusque(func() -> bool: return J.mains.verre != null, 4.))
	else: dire("je vois son cornet", await jusque(func() -> bool: return g.mains.verre != null and g.mains.verre.has_meta("frites"), 5.))
	await rdv(); aller(4., 42. if hote else 40.); await att(.3); if not hote: J.artifice.lance.rpc(1, 7)
	dire("la fusee part chez les deux", await jusque(func() -> bool: return not J.artifice._g.is_empty(), 1.5)); await rdv()
	var s: Petanque = _stand("Petanque"); aller(-1.2 if hote else -.6, 33.); await att(.4); if hote: s.demander("entrer")
	await jusque(func() -> bool: return s.e.l.size() == 1); await rdv(); if not hote: s.demander("entrer")
	dire("petanque a deux", await jusque(func() -> bool: return s.e.l.size() == 2, 3.)); var t := 0.; var lances := 0
	while t < 45. and not s.e.b.size() >= 4:
		if s.a_moi() and s.sim.is_empty() and s.e.n[s.e.t] > 0: var v := Vector3(randf_range(-.4, .4), 3.4, 5.6); s.demander("lancer", [Vector3(Petanque.C.x, 1.05, Petanque.LIGNE + .3), v]); lances += 1; await att(1.); t += 1.
		await att(.1); t += .1
	await jusque(func() -> bool: return s.sim.is_empty(), 6.); await att(.6); await rdv(); var n := "%s/boules_%s" % [o.rdv, o.role]; FileAccess.open(n, FileAccess.WRITE).store_string(JSON.stringify(s.e.b)); var nb: int = s.e.b.size(); await rdv(); dire("%d boules, dont %d a moi, aux memes places" % [nb, lances], nb >= 4 and lances > 0 and FileAccess.get_file_as_string(n) == FileAccess.get_file_as_string(n.replace(o.role, "invite" if hote else "hote"))); await rdv()
	s.demander("sortir"); await att(.6)
func _course(g: Invite) -> void:   # deux voitures sur la ligne, le meme depart, le meme classement
	var c: Course = J.course; var v: Vehicule = J.garage.engins[0 if hote else 2]; var l := Trafic.point(Course.S0 - 3., 1.6 if hote else -1.6)
	if hote:
		for i in 2: J.garage.teleporte.rpc([0, 2][i], Transform3D(Basis(Vector3.UP, PI / 2), Trafic.point(Course.S0 - 3., [1.6, -1.6][i]) + Vector3(0, .06, 0)))
	await att(.5); aller(l.x, l.z + (1.9 if l.z > 18.5 else -1.9)); await att(.3); J.garage.demander("monter", v.n, 0); dire("au volant", await jusque(func() -> bool: return J.joueur.monture == v, 3.)); await rdv()
	if hote: c.demander("lancer")
	dire("depart donne", await jusque(func() -> bool: return c.e.ph == "course", 20.)); dire("deux inscrits %s" % [c.e.l], c.e.l.size() == 2); var de := J.joueur.global_position; var a: Vehicule = J.garage.engins[2 if hote else 0]; var da := a.vue.origin; Input.action_press("avancer"); await att(2.5); Input.action_release("avancer")
	dire("je roule %.0f m, et je vois l'autre rouler" % de.distance_to(J.joueur.global_position), de.distance_to(J.joueur.global_position) > 8. and da.distance_to(a.vue.origin) > 5.); print("     ", c.panneau()); await rdv()
	c.demander("abandon"); dire("course rangee", await jusque(func() -> bool: return c.e.ph == "", 3.)); J.garage.demander("descendre", v.n); await att(1.)
func _maison(g: Invite) -> void:   # l'hote amenage, l'invite voit, se sert, s'assoit, offre
	var m := J.maison; if hote: Carnet.d.jetons = 1000; R.bourse()
	aller(3. if hote else 1.4, -4.5 if hote else 3.4); await att(.4); await rdv()
	if hote:
		m.ouvrir(); m.ligne = 0; m._montrer("pouf"); m._bon = {"t": Transform3D(Basis(), Vector3(-2., 0., -4.2))}; m._ok = true; m._poser(); m.quitter(); await att(.3); m.demander("couleur", ["murs", 1]); dire("pouf achete : %d jetons" % Carnet.d.jetons, Carnet.d.jetons == 880 and m.e.o.size() == 1 and Carnet.d.chez_moi.size() == 1)
	dire("le pouf est la", await jusque(func() -> bool: return m.objets.size() == 1, 3.)); dire("murs repeints", await jusque(func() -> bool: return int(m.e.c.get("murs", 0)) == 1, 3.)); await rdv()
	if not hote: aller(-2., -3.5, PI); await att(.4); var l: Array = m.offres(J.joueur.global_position); dire("offre : %s" % str(l[2][0][1] if not l.is_empty() else "rien"), not l.is_empty() and l[2].size() == 1); if not l.is_empty(): (l[2][0][2] as Callable).call()
	dire("assis sur le pouf", await jusque(func() -> bool: return (g if hote else J.joueur).siege != null, 3.)); await rdv(); await att(.5)
	if not hote: Carnet.d.jetons = 1000; m.ouvrir(); m.ligne = 5; m._montrer("canard"); m._bon = {"t": Transform3D(Basis(), Vector3(2., 0., -6.4))}; m._ok = true; m._poser(); m.quitter(); dire("cadeau paye", Carnet.d.jetons == 400); m.demander("ranger", 1)
	dire("le canard offert est la", await jusque(func() -> bool: return m.objets.size() == 2, 3.)); if hote: dire("son nom reste dessus : %s" % str(m.e.o[2][3]), m.e.o[2][3] == "Simone")
	await att(.5); dire("un invite ne range rien", m.e.o.size() == 2); await rdv(); if hote: m.demander("ranger", 1)
	dire("range : il se releve", await jusque(func() -> bool: return m.objets.size() == 1 and (g if hote else J.joueur).siege == null, 3.)); if hote: dire("retour en stock", Catalogue.stock("pouf") == 1)
	await rdv(); if hote: m.demander("ranger", 2); m.demander("couleur", ["murs", 0]); Carnet.d.jetons = 1000
	if not hote: Carnet.d.jetons = 1000
	R.bourse(); await att(.4)
func _defis(g: Invite) -> void:
	var D := J.defis; aller(-3. if hote else 1., -7.8); Reglages.d.defis = 0; await att(.6); await rdv(); if hote: D.lancer_un(Defis.LISTE[0], autre)
	dire("defi recu : %s" % str(D.d.get("t", "")), await jusque(func() -> bool: return D.d.get("k", "") == "piscine", 2.)); if not hote: aller(0., -11.4)
	dire("gagne par l'invite", await jusque(func() -> bool: return str(D.d.get("bilan", "")).begins_with("Simone"), 4.)); await att(.3); dire("payes : %d" % Carnet.d.jetons, Carnet.d.jetons == (1000 if hote else 1150)); await rdv()
	aller(0., 4.2 if hote else 5.0, 0. if hote else PI); await att(1.); await rdv(); if hote: D.d = {}; D.lancer_un(Defis.LISTE[1], autre); await att(.3); J.armes.frapper(true)
	dire("gifle reussie", await jusque(func() -> bool: return str(D.d.get("bilan", "")).begins_with("Marcel"), 4.)); await rdv()
	Carnet.d.jetons = 1000 if hote else 40; R.bourse(); await att(.5); if hote: var l: Array = D.offres(J.joueur.global_position); dire("je peux preter", not l.is_empty()); if not l.is_empty(): (l[2][0][2] as Callable).call()
	dire("pret recu : %d" % Carnet.d.jetons, await jusque(func() -> bool: return Carnet.d.jetons == (800 if hote else 240), 3.)); if not hote: await att(.3); dire("dette notee %s" % str(Carnet.d.dettes), int(Carnet.d.dettes.get("Marcel", 0)) == 200)
	await rdv(); if not hote: var l: Array = D.offres(J.joueur.global_position); dire("je peux rendre", not l.is_empty()); if not l.is_empty(): (l[2][0][2] as Callable).call()
	dire("rendu : %d" % Carnet.d.jetons, await jusque(func() -> bool: return Carnet.d.jetons == (1000 if hote else 40), 3.)); await rdv()
	Carnet.d.jetons = 1000 if hote else 90; R.bourse(); await att(.3)
	if hote:
		var s := J.stands[1]; s.e.l = [1, 99]; s.neuf(); await att(.3); D._parier(autre, ["Flechettes", 1]); D._parier(autre, ["Flechettes", 99]); D._parier(1, ["Flechettes", 99]); dire("un seul pari, et pas sur soi", D.paris.get("Flechettes", {}).size() == 1); D.regler(s, 1); await att(.3); s.e.l = []; s.neuf()
	else: dire("pari gagne : %d" % Carnet.d.jetons, await jusque(func() -> bool: return Carnet.d.jetons == 140, 3.))
	await rdv()
	await rdv(); if hote: print("     palmares ", D.palmares()); J.souvenirs.fin = 0; J.souvenirs.resultat.rpc(D.palmares())
	dire("palmares chez tous", await jusque(func() -> bool: return J.souvenirs.palm.get("l", []).size() >= 2, 3.)); Carnet.d.jetons = 1000; R.bourse(); await att(.3)
func _positions(g: Invite) -> void:
	aller(-1. if hote else 1., 4.6, 0.); await att(1.); var q := Vector3(1. if hote else -1., 0, 4.6); dire("place juste a %.3f m" % Vector2(g.global_position.x - q.x, g.global_position.z - q.z).length(), Vector2(g.global_position.x - q.x, g.global_position.z - q.z).length() < .06)
	Input.action_press("avancer"); J.joueur.lacet = 0.; await att(.8); dire("il marche, vitesse %.1f" % g.p.vitesse.length(), g.p.vitesse.length() > .8); Input.action_release("avancer"); await att(.5)
func _gestes(g: Invite) -> void:
	aller(-1. if hote else 1., 4.6, 0.); await att(.5); J.joueur.p.gesticuler(1 if hote else 3); dire("geste recu", await jusque(func() -> bool: return g.p.geste >= 24 if hote else g.p.geste == 1, 1.5)); J.mains.servir(not hote); J.mains.allumer(hote); await rdv(); await att(1.); dire("verre et fumee vus", g.mains.verre != null and g.mains.fume != null and (g.mains.bois.r != Boisson.BIERE) == hote); await rdv(); J.mains.poser(); J.mains.allumer(hote); await rdv(); await att(.8); dire("mains vides vues", g.mains.verre == null and g.mains.fume == null)
	if J.joueur.p.geste >= 24: J.joueur.p.gesticuler(3)
func _bousculer(g: Invite) -> void:
	aller(0., 4.2 if hote else 5.1, 0. if hote else PI); await att(1.)
	if hote: J.pousser(); await att(.9); dire("il est a terre chez moi", g.p.chute != null); await att(2.5)
	else: dire("je tombe", await jusque(func() -> bool: return J.joueur.p.chute != null, 3.)); await att(2.)
	dire("releve", await jusque(func() -> bool: return g.p.chute == null and J.joueur.p.chute == null, 7.))
func _coups(g: Invite) -> void:
	aller(0., 4.2 if hote else 5.0, 0. if hote else PI); await att(1.); var A := J.armes; var fixe := J.joueur
	if hote: A.frapper(true); await att(.6); dire("gifle vue chez moi", g.p.geste == 22 or not A._etoiles.is_empty())
	else: dire("je prends la gifle", await jusque(func() -> bool: return A._recus > .3, 2.)); dire("une gifle ne couche pas", fixe.p.chute == null)
	await rdv(); aller(0., 4.2 if hote else 5.0, 0. if hote else PI); await att(1.)
	if hote: A.demander("prendre", 0); dire("j'ai la batte", await jusque(func() -> bool: return A.moi() == 0 and J.mains.arme != null, 2.)); A.frapper(); dire("il vole chez moi", await jusque(func() -> bool: return g.p.chute != null, 2.))
	else: dire("je vois sa batte", await jusque(func() -> bool: return g.mains.arme != null, 3.)); dire("la batte me couche", await jusque(func() -> bool: return fixe.p.chute != null, 3.))
	await rdv(); dire("tout le monde debout", await jusque(func() -> bool: return g.p.chute == null and fixe.p.chute == null, 7.)); await att(2.6); await rdv(); if hote: A.ranger(); await att(.6)
	if not hote: A.demander("prendre", 0); dire("je reprends la batte posee", await jusque(func() -> bool: return A.moi() == 0, 2.)); A.demander("prendre", 2); await att(.5); dire("une seule arme a la fois", A.e.l[2].port == 0); A.ranger(); await att(.5); dire("batte posee", A.moi() < 0 and J.mains.arme == null)
	await rdv(); aller(-1.8 if hote else 1.8, 4.6, PI / 2 if hote else -PI / 2); await att(1.)
	if not hote:
		A.demander("prendre", 2); await jusque(func() -> bool: return A.moi() == 2, 2.); fixe.lacet = PI / 2; fixe.tangage = -.05; await att(.6)
		for i in 6: A.frapper(); await att(.5)
		dire("six balles tirees", A.e.l[2].n <= 1 or A.e.l[2].n == 6)
	else: dire("le revolver me couche", await jusque(func() -> bool: return fixe.p.chute != null, 5.)); dire("balles comptees par l'hote", A.e.l[2].n < 6)
	await rdv(); if not hote: A.ranger(); await att(3.); dire("releve", await jusque(func() -> bool: return g.p.chute == null and fixe.p.chute == null, 7.))
func _bar(g: Invite) -> void:   # l'invite sert, l'hote commande : c'est le chemin le plus long
	var B := Bar.ici; if J.mains.verre != null: J.mains.poser()
	aller(-4.2 if hote else -6.4, 2.4, -PI / 2 if hote else PI / 2); await att(.6); await rdv()
	if hote: B.ouvrir_carte(); B.ligne = 3; B.comptoir.rpc_id(1, "veut", 3); B.quitter(); dire("je peux reprendre une biere en attendant", B.service(J.joueur.global_position).size() == 3)
	else: B.demander("entrer"); dire("je passe derriere", await jusque(func() -> bool: return B.actif, 3.)); dire("la commande arrive : %s" % str(B.e.c), await jusque(func() -> bool: return B.e.c.size() == 1, 5.))
	await rdv(); var av: int = Carnet.d.jetons
	if not hote:
		B.ligne = 0; B.choix = 3.; for x: Array in [[3., 4.], [4., 10.], [7., 2.]]:
			B.choix = x[0]; Input.action_press("agir"); await jusque(func() -> bool: return B.q[int(x[0])] >= x[1] - .1, 5.); Input.action_release("agir"); await att(.4)
		B.glace = 2; B.deco = 3; await att(.3); var n := Boisson.note(B.q, 2, 3, B.melange, 3); dire("le verre est bon : %.2f" % n, n > .75); await rdv(); B.envoyer_verre(); dire("pourboire", await jusque(func() -> bool: return Carnet.d.jetons > av + 30, 3.)); await rdv(); B.quitter()
		await jusque(func() -> bool: return g.mains.verre != null, 4.); await att(.4); dire("je vois son verre, le bon : %s" % str(g.mains.bois.get("r")), g.mains.verre != null and g.mains.bois.r == 3 and g.mains.bois.d == 3); await rdv(); await rdv(); await att(.7); dire("il crache le feu chez moi aussi", g.mains._brule > 0. or g.mains._jet != null)
	else:
		dire("je le vois verser", await jusque(func() -> bool: return B.verre != null and B.filet.visible, 6.)); await rdv(); dire("le verre glisse vers moi", await jusque(func() -> bool: return B.e.s.size() == 1 and B.servis.size() == 1, 4.)); await att(1.2); await rdv()
		var l: Array = B.service(J.joueur.global_position); dire("offre : %s" % str(l[2][0][1] if l.size() == 3 else l), l.size() == 3); if l.size() == 3: (l[2][0][2] as Callable).call()
		dire("je l'ai en main", await jusque(func() -> bool: return J.mains.verre != null and J.mains.bois.r == 3, 3.) and B.e.s.is_empty()); await rdv(); var q := []; q.resize(12); q.fill(0.); q[11] = 3.; q[9] = 9.; J.mains.servir(Boisson.faire(q, 1, 0, 0, 1., 10)); await att(.6); J.mains.boire(); await rdv(); await att(.6)
	if J.mains.verre != null: J.mains.poser()
	await att(.4)
func _triche(g: Invite) -> void:
	var t: Table = J.tables[0]; var T := J.triche; J.joueur.asseoir(J.sieges[0 if hote else 1]); await jusque(func() -> bool: return t.assises().size() == 2, 4.); await rdv()
	if hote: t.demande("lancer", 2)
	await jusque(func() -> bool: return t.vue.get("ph", "") == "encheres", 4.); dire("les ruses du poker", T.sujet(Reseau.moi()) == t); await rdv()
	if not hote: T.demande.rpc_id(1, "voir", 0); dire("je vois mes chances", await jusque(func() -> bool: return T.vue.get("l", []).size() == 2, 2.)); T.demande.rpc_id(1, "tenter", 0); dire("je commence", await jusque(func() -> bool: return T.moi_t >= 0., 2.))
	else: dire("je le vois fouiller", await jusque(func() -> bool: return g.p.geste == Triche.GESTE, 4.)); T.demande("accuser", g.id)
	dire("flagrant delit", await jusque(func() -> bool: return T.verdict.get("g", false) and T.verdict.qui == (g.id if hote else Reseau.moi()), 3.)); await rdv()
	if hote: await jusque(func() -> bool: return t.vue.get("ph", "") == "encheres", 6.); await att(4.8); T.demande("accuser", g.id)
	dire("accuser a tort coute", await jusque(func() -> bool: return T.verdict.get("g", true) == false, 9.)); await rdv()
	if not hote:
		T.demande.rpc_id(1, "tenter", 0); await att(3.); var sait: bool = t.vue.p.any(func(p: Dictionary) -> bool: return p.id != Reseau.moi() and p.main.any(func(c: int) -> bool: return c >= 0)); print("     triche ", "reussie" if sait else "ratee"); dire("reponse recue", T.moi_t < 0.)
	else: await att(3.)
	await rdv(); J.joueur.lever_du_siege(); await att(.8)
func _jouer(t: Table, s: float) -> void:   # joue au hasard parmi ce que la table propose
	var u := 0.
	while u < s:
		var l: Array = t.vue.get("act", [])
		if not l.is_empty():
			var a: Array = l[randi() % l.size()]; var n: int = {"annoncer": 0, "poser": 1}.get(a[0], t.montant)
			if a[0] == "annoncer": n = t.pari[0] * 10 + t.pari[1]
			t.demande.rpc_id(1, a[0], n)
		await att(.12); u += .12
func _ailleurs(g: Invite) -> void:   # l'invite joue seul au blackjack pendant que l'hote est dans une autre maison ; changer sa mise ne fait pas lever ; partir avant la donne rend la mise
	var t := J.tables[1]; aller(3.4, -1.6); await att(.4); await rdv()
	if hote:
		J.voyage.aller(6); aller(0., 2.); await rdv(); dire("vu de l'autre maison, sa partie commence", await jusque(func() -> bool: return J.voyage.k == 6 and t.partie != null and t.assises().size() == 1, 6.)); await rdv(); dire("et elle continue", t.partie != null); await rdv(); J.voyage.aller(0); J.joueur.asseoir(J.sieges[15]); await att(1.2); dire("revenu, on est deux a table", J.a_table == t and g.siege != null and t.assises().size() == 2); await rdv(); await rdv()
	else:
		await rdv(); J.joueur.asseoir(J.sieges[14]); await att(1.2); dire("a la table", J.a_table == t); if t.vue.is_empty(): t.demande.rpc_id(1, "lancer", 0)
		dire("la partie commence sans l'hote", await jusque(func() -> bool: return t.vue.get("ph", "") == "mises", 3.)); var m0: int = t.montant; Input.action_press("avancer"); await att(.7); Input.action_release("avancer"); dire("mise %d puis %d, toujours assis" % [m0, t.montant], t.montant != m0 and J.joueur.siege != null and J.a_table == t); await rdv(); await rdv(); await rdv()
		dire("nouvelle donne a deux", await jusque(func() -> bool: return t.vue.get("ph", "") == "mises" and t.vue.p.size() == 2, 25.)); var av: int = Carnet.d.jetons; t.demande.rpc_id(1, "miser", 100); dire("mise payee", await jusque(func() -> bool: return Carnet.d.jetons == av - 100, 1.5)); J.joueur.lever_du_siege(); aller(3.4, -1.6); dire("parti avant la donne, mise rendue", await jusque(func() -> bool: return Carnet.d.jetons == av, 3.)); await rdv()
	aller(3.4, -1.6 if hote else -2.6); await att(1.5); dire("table liberee", t.vue.is_empty())
func _table(g: Invite) -> void:
	var av: int = Carnet.d.jetons; J.joueur.asseoir(J.sieges[0 if hote else 3]); await att(1.2); var t := J.tables[0]; dire("assis ensemble", t.assises().size() == 2 and g.siege != null and J.a_table == t)
	if hote: t.demande.rpc_id(1, "lancer", 0)
	dire("Le Seau commence", await jusque(func() -> bool: return t.vue.get("j", "") == "Le Seau", 2.)); await att(.4); var moi := {}; var lui := {}
	for p: Dictionary in t.vue.get("p", []):
		if p.id == Reseau.moi(): moi = p
		else: lui = p
	dire("mes cartes visibles, pas les siennes : %s et %s, au tour de %s" % [moi.get("main"), lui.get("main"), t.vue.get("t")], moi.get("main", []).size() == 5 and moi.main.min() >= 0 and lui.get("main", []).size() in [2, 3, 4, 5] and lui.main.max() < 0); dire("mise payee : %d" % (Carnet.d.jetons - av), Carnet.d.jetons - av == -50); await _jouer(t, 6.); dire("la partie avance : « %s »" % Table.lire(t.vue.get("txt", "")), not t.vue.is_empty())
	J.joueur.lever_du_siege(); aller(-1. if hote else 1., 4.6); dire("table liberee", await jusque(func() -> bool: return t.vue.is_empty(), 12.)); await att(.5); print("     jetons ", Carnet.d.jetons)
func _poker(_g: Invite) -> void:
	var total := await _bourses("avant"); J.joueur.asseoir(J.sieges[1 if hote else 4]); await att(1.2); var t := J.tables[0]
	if not hote: t.demande.rpc_id(1, "lancer", 2)
	dire("poker lance par l'invite", await jusque(func() -> bool: return t.vue.get("j", "") == "Poker", 2.)); await _jouer(t, 7.); J.joueur.lever_du_siege(); aller(-1. if hote else 1., 4.6); dire("fini", await jusque(func() -> bool: return t.vue.is_empty(), 12.)); await att(.6)
	var fin := await _bourses("apres"); dire("rien ne se perd : %d puis %d" % [total, fin], total == fin)
func _bourses(x: String) -> int:   # la somme des deux bourses
	var n := "%s/%s_" + x; var f := FileAccess.open(n % [o.rdv, o.role], FileAccess.WRITE); f.store_string(str(Carnet.d.jetons)); f.close(); await rdv(); return int(FileAccess.get_file_as_string(n % [o.rdv, "hote"])) + int(FileAccess.get_file_as_string(n % [o.rdv, "invite"]))
func _stand(n: String) -> Stand: return J.stands.filter(func(s: Stand) -> bool: return str(s.name) == n)[0]
func _entrer(s: Stand) -> void:
	if not hote: await att(.4)
	s.demander("entrer"); dire(s.titre() + " : a deux", await jusque(func() -> bool: return s.e.l.size() == 2, 2.))
func _flechettes(_g: Invite) -> void:
	var s: Flechettes = _stand("Flechettes"); aller(8.4 if hote else 9.2, -8.2); await _entrer(s); var u := 0.; var av: Array = s.e.s.duplicate()
	while u < 7.: 
		if s.a_moi(): s.demander("lancer", Vector2(randf_range(-.03, .03), randf_range(-.03, .03)))
		await att(.3); u += .3
	dire("scores %s -> %s" % [av, s.e.s], s.e.s.any(func(x: int) -> bool: return x < 301)); await att(.4)
	if hote: s.demander("sortir")
	await att(.5); s.demander("sortir"); await att(.4); dire("ardoise effacee", s.e.l.is_empty())
func _gobelets(_g: Invite) -> void:
	var s: Pong = _stand("Pong"); aller(-9.2 if hote else -6.3, -11.2); await _entrer(s); var u := 0.; var vu := 0
	while u < 7.:
		if s.a_moi() and s.sim.is_empty(): var c := s._cote(); s.demander("lancer", [Vector3(Pong.C.x + .1, 1.3, Pong.C.z + c * (Pong.L + .2)), viser_gobelet(s, c)]); await att(.3)
		vu += int(not s.sim.is_empty()); await att(.1); u += .1
	dire("balles vues %d, gobelets %s" % [vu, s.e.v], vu > 5 and s.e.v != [63, 63]); await rdv(); s.demander("sortir"); await att(.7); dire("rince", s.e.l.is_empty())
func viser_gobelet(s: Pong, c: float) -> Vector3:   # cherche un lancer qui rentre, avec la vraie physique
	var o := Vector3(Pong.C.x + .1, 1.3, Pong.C.z + c * (Pong.L + .2))
	for k in 400:
		var v := Vector3(randf_range(-.4, .4), randf_range(.8, 2.4), -c * randf_range(2.2, 4.4)); var m := {"o": o, "v": v, "in": -1, "r": false}
		for i in 400: if Pong.pas(m, [s.e.v[0], s.e.v[1]], 1. / 240.) == "dans" or m.o.y < .2: break
		if m.in >= 0 and m.in / 6 == (1 if c < 0. else 0): return v
	return Vector3(0, 1.6, -c * 3.)
func _billard(_g: Invite) -> void:
	var s: Billard8 = _stand("Billard8"); aller(-2.65 if hote else -2.65, -1.6 if hote else -3.); await _entrer(s); var u := 0.; var tirs := 0
	while u < 9.:
		if s.a_moi() and not J.billard.bouge: s.demander("tirer", [(0. if tirs == 0 else randf() * TAU), .9]); tirs += 1; await att(.4)
		await att(.1); u += .1
	await jusque(func() -> bool: return not J.billard.bouge, 9.); await att(1.); var f := FileAccess.open("%s/%s_billes" % [o.rdv, o.role], FileAccess.WRITE); f.store_var(J.billard.p); f.close(); await rdv(); var a: Variant = FileAccess.open(o.rdv + "/hote_billes", FileAccess.READ).get_var(); var b: Variant = FileAccess.open(o.rdv + "/invite_billes", FileAccess.READ).get_var(); var e := 0.
	for i in 16: e = maxf(e, (a[i] as Vector2).distance_to(b[i]))
	dire("memes billes, ecart %.4f m, %d tirs, %s" % [e, tirs, s.e.txt], e < .002); s.demander("sortir"); await att(.6)
func _petard(_g: Invite) -> void:
	var s: Petard = _stand("Petard"); aller(-4.4, 2.6 if hote else 3.3, -PI / 2); await att(.8)
	if hote: s.allumer.rpc_id(1)
	dire("allume", await jusque(func() -> bool: return s.en_jeu(), 2.)); var u := 0.; var passes := 0
	while u < 32. and s.en_jeu():
		if s.e.qui == Reseau.moi() and randf() < .08: s.passer.rpc_id(1, autre); passes += 1
		await att(.1); u += .1
	dire("il a saute apres %.0f s, %d passes" % [u, passes], not s.en_jeu() and u < 32.); await att(3.)
func _ballon(_g: Invite) -> void:
	aller(-8. if hote else -4., -8.); var b := J.ballons[0]; await att(.5)
	if hote: J.prend_balle.rpc(0); await att(.2); b.linear_velocity = Vector3(2.5, 3., 0)
	await att(2.5); var f := FileAccess.open("%s/%s_ballon" % [o.rdv, o.role], FileAccess.WRITE); f.store_var(b.global_position); f.close(); await rdv(); var e := (FileAccess.open(o.rdv + "/hote_ballon", FileAccess.READ).get_var() as Vector3).distance_to(FileAccess.open(o.rdv + "/invite_ballon", FileAccess.READ).get_var()); dire("meme ballon a %.2f m pres" % e, e < .5)
func _radio(g: Invite) -> void:
	var r := J.radios[1]; aller(-6. if hote else -5., -7.4)
	if not hote: r.demande.rpc_id(1, "prendre", 0)
	dire("il porte l'enceinte", await jusque(func() -> bool: return r.e.port != 0, 2.) and (r.e.port == autre) == hote); await att(.3)
	if not hote: r.demande.rpc_id(1, "suivant", 0)
	dire("musique : " + r.titre(), await jusque(func() -> bool: return r.e.st == "Fiesta" and r.lecteur.stream != null, 3.)); await att(1.2); var m := Radio.moment(r.e.st, Reseau.horloge() - r.e.t0); dire("calee a %.2f s" % absf(r.lecteur.get_playback_position() - m[1]), absf(r.lecteur.get_playback_position() - m[1]) < .35 or DisplayServer.get_name() == "headless"); dire("elle suit le porteur", r.lecteur.global_position.distance_to((g if hote else J.joueur).global_position) < 1.6)
	if not hote: r.demande.rpc_id(1, "poser", [Vector3(-5., 0., -8.), 0.])
	dire("posee", await jusque(func() -> bool: return r.e.port == 0, 2.) and J.porte == 0)
func _telephone(_g: Invite) -> void:
	var r := J.radios[1]
	if not hote:   # c'est l'invite qui relie son telephone ; on joue le role du telephone
		r.relier(); var t := Radio.telephone; await att(.3); var h := HTTPRequest.new(); add_child(h); h.request("http://127.0.0.1:%d/%s/" % [int(t.adresse.get_slice(":", 2).get_slice("/", 0)), t.mot]); var x: Array = await h.request_completed; dire("page servie, %d octets" % x[3].size(), x[1] == 200 and x[3].size() > 3000); h.request("http://127.0.0.1:%d/mauvais/" % int(t.adresse.get_slice(":", 2).get_slice("/", 0))); x = await h.request_completed; dire("sans le mot secret : %d" % x[1], x[1] == 404)
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 32000; w.stereo = true; var b := PackedByteArray(); b.resize(32000 * 4 * 6)
		for i in 32000 * 6: var v := int(sin(i * .08) * 9000.); b.encode_s16(i * 4, v); b.encode_s16(i * 4 + 2, v)
		w.data = b; w.save_to_wav(o.rdv + "/chanson.wav"); h.request_raw("http://127.0.0.1:%d/%s/musique?g=wav&titre=Ma%%20chanson" % [int(t.adresse.get_slice(":", 2).get_slice("/", 0)), t.mot], [], HTTPClient.METHOD_POST, FileAccess.get_file_as_bytes(o.rdv + "/chanson.wav")); x = await h.request_completed; dire("musique acceptee : %d" % x[1], x[1] == 200)
	dire("tout le monde a le morceau : " + r.titre(), await jusque(func() -> bool: return r.e.st == "tel" and r._morceau != null and r._num == r.e.tel.n, 20.)); dire("duree %.1f s" % (r._morceau.get_length() if r._morceau != null else 0.), r._morceau != null and absf(r._morceau.get_length() - 6.) < .1); await rdv(); r.demande.rpc_id(1, "station", "")
func _film(_g: Invite) -> void:   # la meme video chez les deux, au meme instant
	var t := J.tele; aller(4.0 if hote else 5.6, -1.2); await att(.3); var v := func() -> Dictionary: var q: Variant = t.nav.etat.get("v"); return q if q is Dictionary else {}
	var ecart := func() -> float: return absf(float(v.call().get("t", -99.)) + (0. if t.e.pause else (Time.get_ticks_msec() - float(t.nav.etat.get("ms", 0))) / 1000.) - t.instant())
	if hote: dire("j'allume", t.mettre("http://127.0.0.1:8765/soir.html"))
	dire("la video joue ici", await jusque(func() -> bool: return v.call().get("t", 0.) > .3, 30.)); await rdv(); await att(5.); var e: float = ecart.call(); dire("a %.2f s de l'heure commune, %s" % [e, t.e.nom], e < .5 and t.e.nom == "Le film du soir"); await rdv()
	if not hote: t._pause()
	dire("un ami met en pause", await jusque(func() -> bool: return t.e.pause and v.call().get("p", false), 5.)); var p0 := t.instant(); await rdv(); if not hote: t._sauter(10.)
	dire("il avance de 10 s", await jusque(func() -> bool: return absf(t.instant() - p0 - 10.) < .6 and ecart.call() < .5, 6.)); await rdv(); if hote: t._pause()
	dire("je relance", await jusque(func() -> bool: return not t.e.pause and v.call().has("p") and not v.call().p, 5.)); await rdv(); if not hote: t.demander("main"); await att(.4); t.mettre("http://127.0.0.1:8765/page2.html")
	dire("l'invite change de film", await jusque(func() -> bool: return t.e.url.ends_with("page2.html") and str(t.nav.etat.get("u")).ends_with("page2.html") and v.call().get("t", 0.) > .3, 20.)); await rdv(); await att(5.); e = ecart.call(); dire("encore ensemble, a %.2f s" % e, e < .5); await rdv(); if hote: t.demander("eteindre")
	dire("eteint chez tout le monde", await jusque(func() -> bool: return t.e.url == "" and t.nav._fil == null, 6.))
func _airplay(_g: Invite) -> void:   # l'iPhone de l'invite : son programme le recoit, l'hote l'entend
	var r := J.radios[1]; aller(-6. if hote else -5., -7.4); r.demande.rpc_id(1, "station", "Fiesta"); await att(.3); var a := Airplay.ici
	if not hote: r.relier(); dire("l'enceinte se montre : %s" % a.nom, a.visible_ and await jusque(func() -> bool: return a._ok, 5.)); FileAccess.open(o.rdv + "/iphone", FileAccess.WRITE).store_string(a.nom)
	dire("la musique de l'iPhone arrive", await jusque(func() -> bool: return r.e.st == "air" and a._lance, 60.)); await att(2.5); dire("titre : " + r.titre(), r.titre().begins_with("Encore un, La villa")); var n := a.recus; var trous := 0; var u := 0.
	while u < 4.: await get_tree().process_frame; u += get_process_delta_time(); trous += int(not a._lance)
	dire("%d paquets en 4 s, %d images sans son" % [a.recus - n, trous], a.recus - n > (40 if hote else 150) and trous < 4); await rdv()
	if hote: r.demande.rpc_id(1, "station", "")
	dire("coupe", await jusque(func() -> bool: return r.e.st == "", 3.)); await att(1.5); dire("et ca ne revient pas tout seul", r.e.st == ""); await rdv(); if hote: r.demande.rpc_id(1, "suivant", 0); r.demande.rpc_id(1, "suivant", 0); r.demande.rpc_id(1, "suivant", 0)
	dire("on la retrouve dans les stations", await jusque(func() -> bool: return r.e.st == "air" and a._lance, 4.)); dire("fin du morceau : retour au calme", await jusque(func() -> bool: return r.e.st != "air", 40.))
func _voix(g: Invite) -> void:
	var v := Voix.ici
	for d: float in [1.5, 6., 13., 20.]:
		aller(0., -9.5 if hote else -9.5 + d, 0.); if d > 13.: aller(-10. if hote else 10., -8.)
		await att(.8); await rdv(); var m := 0.; var e := 0.
		for k in 24:
			if hote:
				var x := PackedFloat32Array(); x.resize(Voix.N); for i in Voix.N: x[i] = .3 * sin((i + k * Voix.N) * .06)
				Reglages.d.micro = 1; v._paquet(x)
			await att(.04); if v._l.has(autre): m = maxf(m, v._l[autre].force); e = v._l[autre].n.volume_db
		if not hote: dire("voix a %.1f m : %.2f, %.1f dB" % [J.joueur.global_position.distance_to(g.global_position), m, e], m > .5 if d < 14. else m < .1)
		await att(.4)
func _personnel(_g: Variant) -> void:
	J.joueur.aller(Transform3D(Basis(), Vector3(-1.5 if hote else 1.5, .02, -3.))); await att(.6); var x: Personnel = J.find_child("Personnel", false, false) as Personnel; dire("le chat du jukebox est la", x != null and x.dj != null)
func _fermeture(_g: Variant) -> void:   # l'hote ferme pour de vrai, par le menu : l'invite garde le palmares et rentre chez lui
	if hote: J.defis.soiree[autre] = {"gifles": 3., "depart": 0}; await P._au_revoir(); R.quitter(); await att(.5); dire("ferme", not R.en_ligne); return
	dire("palmares recu a la fermeture", await jusque(func() -> bool: return J.souvenirs.palm.get("l", []).size() >= 1, 5.)); dire("rentre chez moi quand l'hote ferme", await jusque(func() -> bool: return not R.en_ligne and J.potes.size() == 4, 12.))
func _depart(_g: Variant) -> void:
	if not hote: R.quitter(); await att(.5); dire("rentre chez moi avec les habitues", J.invites.is_empty() and J.potes.size() == 4 and not R.en_ligne)
	else: dire("il est parti, les habitues reviennent", await jusque(func() -> bool: return J.invites.is_empty() and J.potes.size() == 4, 5.))

func _roues(g: Invite) -> void:   # livraison, oeuf dans la figure, frein a main du passager, quilles, rallye, saut
	var j := J.joueur; var v := J.garage.engins[0]; j.aller(Transform3D(Basis(), Vector3(18. if hote else 22., .02, 21.))); await att(.8)
	if hote: J.livraison.demander("prendre")
	await att(.8); dire("la commande est a l'hote, chez tout le monde", int(J.livraison.e.get("id", 0)) == 1)
	if hote: J.garage.teleporte.rpc(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(20., .1, 19.5))); await att(.3); J.garage.demander("monter", 0, 0)
	else: await att(1.2); J.garage.demander("monter", 0, 1)
	await rdv(); await att(.6); dire("tous deux dans la voiture %s" % [v.occupants], v.occupants[0] == 1 and v.occupants[1] != 0)
	if not hote: J.livraison.demander("piquer")
	await att(1.); dire("une frite de moins : %.0f" % float(J.livraison.e.get("reste", 0.)), float(J.livraison.e.get("reste", 100.)) == 95.)
	if hote: Input.action_press("avancer"); await att(1.9); var tire_ := v.tire; await att(.5); print("     va ", snappedf(v.linear_velocity.length(), .1)); Input.action_release("avancer"); dire("le frein a main a ete tire", v.tire > -4.)
	else: await att(1.5); J.garage.tire.rpc(0); await att(.9)
	await att(1.5); await rdv(); if hote: J.livraison.demander("laisser")
	J.garage.demander("descendre", 0); await att(.8); dire("plus de commande", J.livraison.e.is_empty()); j.aller(Transform3D(Basis(), Vector3(-6. if hote else -2., .02, 21.5))); await att(.8)
	for k in 40: if j.p.chute != null or g.p.chute != null: await att(.2)
	await rdv(); j.aller(Transform3D(Basis(), Vector3(-6. if hote else -2., .02, 21.5))); await att(.8)
	if hote: J.mains.poser(); J.oeufs.sortir(); await att(.4); var d := (g.p.monde(g.p.P[g.p.N.tete]) - j.cam.global_position); j.lacet = atan2(-d.x, -d.z); j.tangage = atan2(d.y, Vector2(d.x, d.z).length()); await att(.3); J.oeufs.lancer(); await att(.8); print("     taches ", J.oeufs._taches.size(), " oeufs ", Oeufs.stock("oeufs")); dire("lance", Oeufs.stock("oeufs") == 5)
	else: await att(1.6); dire("recu : %d taches, %d dans les yeux" % [J.oeufs._taches.size(), J.oeufs._ecran.size()], J.oeufs._taches.size() == 1)
	await rdv(); if hote: J.acrobaties.saut.rpc(31.5, 1390.); J.acrobaties.resultat.rpc(10)
	await att(.6); dire("le saut a battre", absf(float((J.acrobaties.sauts.get(1, [0.]) as Array)[0]) - 31.5) < .1)
	if not hote: J.rallye.lancer(Vector3(60., -53.4, 1281.), "L'aérodrome")
	await att(1.); dire("rallye annonce, route tracee : %s" % J.guide.nom, not J.rallye.e.is_empty() and J.guide.actif() and J.rallye.bloque()); await att(6.); if hote: await att(1.5)
	j.aller(Transform3D(Basis(), Voyage.ici(Vector3(60., -52.8, 1281.)))); await att(4.); dire("classement %s" % [J.rallye.e.get("l", "fini")], J.rallye.e.is_empty()); J.voyage.aller(0); j.aller(Transform3D(Basis(), Vector3(-1.1, .02, 1.6))); await att(.6)
