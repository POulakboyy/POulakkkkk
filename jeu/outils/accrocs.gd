extends "res://outils/balade.gd"
## Tout ce qui se fabrique en pleine partie, chronometre : au-dela de 8 ms ici, l'image se fige chez un joueur. godot --headless --path . outils/accrocs.tscn -- --sans-auto --fenetre
func t(n: String, f: Callable) -> void:
	var a := Time.get_ticks_usec(); f.call(); var d := (Time.get_ticks_usec() - a) / 1000.; var a2 := Time.get_ticks_usec(); await get_tree().process_frame; var e := (Time.get_ticks_usec() - a2) / 1000.; if d > 3. or e > 14.: print("  %-34s %6.1f ms   puis image de %5.1f ms%s" % [n, d, e, "   <<<" if d > 8. else ""]); if d > 8.: rate += 1
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	print("chargement %d ms" % (Time.get_ticks_msec() - t0)); J = P.jeu; Reglages.d.auto = 0; await t("entrer", P._entrer); await att(1.5)
	for tour in 2:
		print("tour ", tour + 1)
		for a: String in Marcheur.TRAITS: var m: Array = [null]; await t("personnage " + a, func() -> void: m[0] = Marcheur.new(a, (Perso.TENUES[a][0] if Perso.TENUES[a][0] is Array else Perso.TENUES[a]), {}); J.add_child(m[0])); m[0].queue_free(); await get_tree().process_frame
		for g: String in Vehicule.TYPES: await t("engin " + g, func() -> void: J.garage._refaire(0, g))
		await t("pause", P._pause); await t("menu porte", func() -> void: P.menu.ouvrir("porte")); await t("menu reglages", func() -> void: P.menu.ouvrir("reglages")); await t("menu vestiaire", func() -> void: P.menu.ouvrir("vestiaire")); await t("rentrer", P._entrer)
		await t("carte", func() -> void: P.hud.carte.basculer()); await t("qualite 0", func() -> void: Reglages.d.qualite = 0; Reglages.appliquer(get_viewport(), J)); await t("qualite 2", func() -> void: Reglages.d.qualite = 2; Reglages.appliquer(get_viewport(), J))
		await t("heberger", func() -> void: P._inviter()); await att(.3); await t("vers maison 3", func() -> void: J.voyage.aller(3)); await t("retour", func() -> void: J.voyage.aller(0))
		await t("guide vers le col", func() -> void: J.guide.vers(J.voyage.maisons[4][1], "x")); await t("oublier", J.guide.oublier); await t("tonneau de fumee", func() -> void: J.artifice.lance(1, 5))
		await t("boutique", func() -> void: J.stands[6]._process(.016))
	print("au-dela de 8 ms : ", rate); get_tree().quit()
