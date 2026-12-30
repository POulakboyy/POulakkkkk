extends "res://outils/balade.gd"
## Les bugs deja corriges ne doivent jamais revenir. godot --headless --path . outils/retours.tscn -- --sans-auto --fenetre
func _stand(n: String) -> Stand:
	for s in J.stands: if s.get_script().get_global_name() == n: return s
	return null
func _ready() -> void:
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; await att(.2)
	ok(get_viewport().get_camera_3d() == P.menu.cam, "au menu, la camera du menu"); var avant: String = Reglages.d.animal; Reglages.d.animal = "ours" if avant != "ours" else "chat"; P._habiller(); await att(.2); ok(get_viewport().get_camera_3d() == P.menu.cam, "changer de personnage au menu garde la camera du menu"); Reglages.d.animal = avant
	P._entrer(); await att(1.6); ok(get_viewport().get_camera_3d() == J.joueur.cam, "en jeu, la camera du personnage")
	var vis := 0; for n in J.find_children("*", "GeometryInstance3D", true, false): if n.visibility_range_end > 0.: vis += 1
	ok(vis > 200, "%d objets cessent d'etre dessines au loin" % vis); ok(P.find_children("Chauffe*", "", false, false).is_empty(), "rien ne reste de la preparation des shaders"); ok(_stand("Boutique").vendeur != null and not _stand("Boutique").vendeur.visible, "le vendeur est pret, mais cache")
	# --- un meuble deplace reste visible
	var m := J.maison; Carnet.d.jetons = 5000; Carnet.d.chez_moi = []; m.neuf(); m.montrer(); J.joueur.aller(Transform3D(Basis(), Vector3(3., .02, -4.5))); m.ouvrir(); m.ligne = 0; m._montrer("pouf"); m._bon = {"t": Transform3D(Basis(), Vector3(-2., 0., -4.2))}; m._ok = true; m._poser(); if J.mode == m: m.quitter()
	await att(.3); ok(m.objets.size() == 1, "pouf pose : %d objets, etat %s, mode %s" % [m.objets.size(), m.e.o, J.mode]); var id: int = m.e.o.keys()[0]; m._reprendre(id); await att(.2); if m._bouge != 0: m._bon = {"t": Transform3D(Basis(), Vector3(-1., 0., -4.8))}; m._ok = true; m._poser()
	await att(.4); if J.mode == m: m.quitter()
	var pouf: Node3D = m.objets.values()[0]; ok(pouf.visible and m.e.o.size() == 1, "deplace, il est toujours la et visible")
	# --- le billard remet ses billes
	var b: Billard8 = _stand("Billard8"); for i in range(1, 16): b.b.dedans[i] = false
	b.neuf(); ok(b.b.dedans.count(true) == 16, "nouvelle partie de billard : toutes les billes sur la table")
	# --- partir de l'autre bout de la carte
	J.voyage.aller(3); J.joueur.aller(Transform3D(Basis(), Vector3(-1.1, .02, 2.))); await att(.3); ok(Voyage.k == 3 and J.potes.all(func(x: Marcheur) -> bool: return not x.visible), "chez un autre, les habitues restent a la villa"); J.guide.vers(J.voyage.maisons[4][1], "x"); await att(.2); J.revenir(); await att(.4)
	ok(J.potes.all(func(x: Marcheur) -> bool: return not x.visible) if Voyage.k > 0 else J.potes.all(func(x: Marcheur) -> bool: return x.visible), "les habitues ne sont visibles qu'a la villa (repere %d)" % Voyage.k)
	J.remettre(); await att(.4); ok(Voyage.k == 0 and J.joueur.global_position.length() < 20. and J.joueur.global_position.y > -1., "quitter une soiree de loin ramene a la villa %s" % J.joueur.global_position.snapped(Vector3.ONE * .1)); ok(J.potes.all(func(x: Marcheur) -> bool: return x.visible), "et les habitues y sont")
	# --- les oeufs restent en main apres un changement de tenue
	J.oeufs.sortir(); await att(.2); var vus := func() -> bool: return is_instance_valid(J.oeufs._main) and J.joueur.p.sk.is_ancestor_of(J.oeufs._main)
	ok(vus.call(), "les oeufs sont en main"); J.peupler("cochon"); await att(.3); ok(vus.call() and J.mains.oeuf, "nouvelle tenue, ils y sont encore"); J.oeufs.sorti = false; J.oeufs._montrer(); await att(.2)
	# --- changer sa mise a table
	J.joueur.asseoir(J.sieges[14]); await att(1.2); Input.action_press("avancer"); await att(1.); Input.action_release("avancer"); await att(.2); ok(J.joueur.siege == null, "hors partie, avancer fait lever"); print("rate : ", rate); get_tree().quit()
