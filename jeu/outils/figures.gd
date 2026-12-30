extends "res://outils/dehors.gd"
## Essai du pilotage : tremplin, bowling, derapage, choc, livraison, oeufs, tremplin de la mer. -- --sans-auto --fenetre --sans-box [piste|livre|oeufs|mer]
var dits: Array = []
func _ready() -> void:
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; P._entrer(); await att(1.); Reseau.ici.dit.connect(func(t: String) -> void: print("       > ", t); dits.append(t)); Carnet.d.jetons = 5000
	for x: String in ["piste", "livre", "oeufs", "mer", "salto"]: if x in OS.get_cmdline_user_args(): await call(x)
	print("rate : ", rate); get_tree().quit()
func _presser(x: float, y: float) -> void: for a: Array in [["gauche", x], ["droite", -x], ["avancer", y], ["reculer", -y]]: (Input.action_press(a[0], a[1]) if a[1] > .02 else Input.action_release(a[0]))
func au_volant(i: int, w: Vector3, cap: float) -> Vehicule:   # w : sur la carte
	var v := J.garage.engins[i]; J.garage._sortir(1); await att(.1); J.joueur.aller(Transform3D(Basis(), Voyage.ici(w + Vector3(3, .3, 0)))); await att(.4); J.garage.teleporte(i, Transform3D(Basis(Vector3.UP, cap), w + Vector3(0, .1, 0))); J.garage.demander("monter", i, 0); await att(.5); return v
func piste() -> void:
	for x: Array in [[0, "voiture"], [1, "moto"], [9, "combi"]]:
		var i: int = x[0]; J.figures._bilan = {}; J.acrobaties.sauts = {}; var v: Vehicule = await au_volant(i, Vector3(-280., -50.36, 1392.), PI / 2.); ok(J.joueur.monture == v, v.genre + " : au volant sur la piste, repere %d" % Voyage.k); var t := 0.; var vm := 0.; var pm := 0; var ph := 0.; var bas := 1.; var bil := {}
		while t < 42.:
			await get_tree().physics_frame; t += 1. / 60.; var o := Voyage.carte(v.global_position); var a := v.global_transform.affine_inverse() * Voyage.ici(Vector3(o.x + 22., o.y, 1392.)); _presser(clampf(atan2(a.x, a.z) * 2.4, -1., 1.), 1. if o.x < 246. else 0.); vm = maxf(vm, v.linear_velocity.length()); pm = maxi(pm, J.figures.total()); ph = maxf(ph, o.y + 50.4); bas = minf(bas, v.global_basis.y.y)
			if not J.figures._bilan.is_empty(): bil = J.figures._bilan.duplicate()
			if J.joueur.monture == null: print("      tombe a x %.0f" % o.x); break
			if o.x > 330. or o.x > 246. and v.linear_velocity.length() < .5: break
		_presser(0., 0.); await att(3.2); ok(J.acrobaties.sauts.has(1), "%s : saut %s, pointe %.0f km/h, haut %.1f m, debout %.2f" % [v.genre, J.acrobaties.sauts.get(1), vm * 3.6, ph, bas]); print("      points max ", pm, "  bilan ", bil, "  quilles tombees ", J.acrobaties.tombees()); ok(pm > 100, "la serie compte"); await att(8.); ok(J.acrobaties.tombees() == 0, "les quilles se relevent")
	var v: Vehicule = await au_volant(0, Vector3(-60., -50.36, 1384.), PI / 2.); var t := 0.; _presser(0., 1.); await att(2.6); Input.action_press("sauter"); _presser(.8, 1.); await att(.4); Input.action_release("sauter")   # derapage a la main
	while t < 2.6: await get_tree().physics_frame; t += 1. / 60.; _presser(clampf((v.angle + 32. * signf(-v.angle)) * .05, -1., 1.), 1.)
	print("      derapage ", J.figures.genres, " ", J.figures.total()); ok(J.figures.genres.has("derape"), "le derapage compte"); J.garage.choque.rpc(0, Vector3.ZERO, .6); ok(J.figures.pts == 0., "un choc casse la serie"); _presser(0., 0.); J.garage._sortir(1); await att(.5)
func livre() -> void:
	J.joueur.aller(Transform3D(Basis(), Livraison.OU + Vector3(0, .02, -.9))); await att(.6); print("      offres ", J.offres.map(func(o: Array) -> String: return o[1])); ok(J.offres.any(func(o: Array) -> bool: return str(o[1]) == "Livrer une commande"), "Gustave cherche un livreur"); J.livraison.demander("prendre"); await att(.3); ok(J.livraison.moi() and J.guide.actif(), "la commande est prise, %s, %.0f s, %d jetons" % [J.guide.nom, J.livraison.e.dur, J.livraison.e.gain])
	var s: Vector3 = J.voyage.maisons[int(J.livraison.e.site)][1]; var v: Vehicule = await au_volant(0, s + Garage.ALLEE + Vector3(0, .2, 60), PI); J.garage.choque.rpc(0, Vector3.ZERO, .7); await att(.2); ok(float(J.livraison.e.reste) < 80., "un choc renverse des frites : reste %.0f" % float(J.livraison.e.reste)); var j0 := int(Carnet.d.jetons)
	J.garage.teleporte(0, Transform3D(Basis(), s + Garage.ALLEE + Vector3(0, .3, 5))); await att(2.); ok(J.livraison.e.is_empty() and int(Carnet.d.jetons) > j0, "livre, %d jetons de plus" % (int(Carnet.d.jetons) - j0)); J.garage._sortir(1); await att(.4)
func oeufs() -> void:
	J.joueur.aller(Transform3D(Basis(Vector3.UP, 0.), Vector3(2., .02, 22.))); await att(.8); var n := Oeufs.stock("oeufs"); J.oeufs.sortir(); await att(.2); ok(J.oeufs.en_main(), "les oeufs sortent, %d" % n)
	var g: Marcheur = J.trafic.gens[3]; g.set_physics_process(false); J.trafic.set_physics_process(false); g.global_position = Vector3(6., 0., 24.5); J.joueur.aller(Transform3D(Basis(), Vector3(0.5, .02, 24.5))); await att(.3); var j := J.joueur
	for k in 3: var d := (g.global_position + Vector3(0, .8, 0) - j.cam.global_position); j.lacet = atan2(-d.x, -d.z); j.tangage = atan2(d.y, Vector2(d.x, d.z).length()); await att(.1); J.oeufs.lancer(); await att(.9)
	ok(Oeufs.stock("oeufs") == n - 3, "trois lances"); print("      taches ", J.oeufs._taches.size(), " sur ", J.oeufs._taches.map(func(t: Array) -> String: return str(t[0].get_parent().name))); ok(J.oeufs._taches.size() == 3, "trois taches"); J.oeufs.jet(Voyage.carte(j.p.monde(j.p.P[j.p.N.tete]) + Vector3(0, .12, 1.5)), Vector3(0, 0, -15), "tomates", -1); J.oeufs._vol[-1].id = -101; await att(.6); print("      dans les yeux ", J.oeufs._ecran.size()); J.oeufs.sortir(); await att(.2); ok(not J.oeufs.sorti, "on range")
	var po: Pote = J.potes[0]; J.oeufs.jet(Voyage.carte(po.p.monde(po.p.P[po.p.N.poitrine]) + Vector3(0, .1, 1.2)), Vector3(0, 0, -15), "oeufs", 1); J.oeufs._vol[-1].id = 1; await att(.5); ok(po.rancune > 0., "un habitue vise se vexe")
	j.aller(Transform3D(Basis(), Voyage.ici(Vector3(-1860., J.voyage.monde.infos.mer - 1.2, -160.)))); var u := 0.
	while u < 4. and Voyage.carte(j.global_position).x < -1800.: await att(.1); u += .1
	ok(Voyage.carte(j.global_position).x > -1800., "repeche a pied en %.1f s" % u)
func mer() -> void:
	var v: Vehicule = await au_volant(0, Vector3(-1590., J.voyage.monde.hauteur(Voyage.ici(Vector3(-1590., 0, -160.))) + Voyage.r.y, -160.), -PI / 2.); print("      depart ", Voyage.carte(v.global_position)); var t := 0.; var ph := -99.
	while t < 14. and v._bu < .5: await get_tree().physics_frame; t += 1. / 60.; var o := Voyage.carte(v.global_position); var a := v.global_transform.affine_inverse() * Voyage.ici(Vector3(o.x - 22., o.y, -160.)); _presser(clampf(atan2(a.x, a.z) * 2.4, -1., 1.), 1.); ph = maxf(ph, o.y) if o.x < -1720. else ph
	_presser(0., 0.); print("      a l'eau en ", Voyage.carte(v.global_position), " apres %.1f s, haut %.1f" % [t, ph]); ok(v._bu > 0. or ph > -67., "le saut dans la mer"); await att(3.); print("      ramenee en ", Voyage.carte(v.global_position))
func salto() -> void:   # roue arriere en l'air avec la moto, tonneau en voiture
	for x: Array in [[1, "reculer"], [0, "tonneau"]]:
		J.garage.teleporte(1 - x[0], Transform3D(Basis(), Vector3(20., .3, 21.) - Vector3.ZERO)); await att(.2); var v: Vehicule = await au_volant(x[0], Vector3(-280., -50.36, 1392.), PI / 2.); var t := 0.; var gros := false; var vu := {}
		while t < 22.:
			await get_tree().physics_frame; t += 1. / 60.; var o := Voyage.carte(v.global_position); var a := v.global_transform.affine_inverse() * Voyage.ici(Vector3(o.x + 22., o.y, 1392.)); var fait := maxf(absf(J.figures._tour.x), absf(J.figures._tour.z)) if J.figures._vol > 0. else 0.
			var fig: bool = v.en_air > .12 and o.x > -77. and fait < 4.6; _presser((1. if x[1] == "tonneau" else 0.) if fig else clampf(atan2(a.x, a.z) * 2.4, -1., 1.), (-1. if x[1] == "reculer" else 0.) if fig else 1.); (Input.action_press("sauter") if fig and x[1] == "tonneau" else Input.action_release("sauter"))
			for k: String in J.figures.genres: vu[k] = J.figures.genres[k]
			if J.joueur.monture == null: print("      tombe a x %.0f, tour %s" % [o.x, J.figures._tour]); break
			if o.x > 20.: break
		_presser(0., 0.); Input.action_release("sauter"); print("      ", v.genre, " ", vu, " debout %.2f " % v.global_basis.y.y, J.figures._bilan); ok(J.joueur.monture == v, "retombe sur ses roues"); _presser(0., -1.); await att(4.); _presser(0., 0.); await att(3.); J.garage._sortir(1); await att(5.)
