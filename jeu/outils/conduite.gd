extends Node
## Essai des engins sans ecran : on conduit de la rue du fond jusqu'a la terrasse, puis dans la piscine. -- --sans-auto --fenetre --sans-box
var P: Node3D; var J: Jeu; var rate := 0
func ok(b: bool, t: String) -> void: print("  ok   " if b else "  RATE ", t); rate += 0 if b else 1
func att(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; P._entrer(); await att(1.)
	for v in J.garage.engins.filter(func(e: Vehicule) -> bool: return (e.n < 6 or e.n > 8) and e.global_position.y > -100.): ok(v.global_position.distance_to(J.garage._place(v.n).origin) < .35 and v.global_basis.y.y > .9 and absf(v.linear_velocity.length()) < .2, "%s %d garee tranquille %s haut=%.3f v=%.3f" % [v.genre, v.n, v.global_position.snapped(Vector3.ONE * .01), v.global_basis.y.y, v.linear_velocity.length()])
	if "sanstrafic" in " ".join(OS.get_cmdline_user_args()): J.trafic._ia.clear(); for v in J.garage.engins: v.occupants[0] = 0
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--genres="): continue
		for g in a.substr(9).split(","):
			J.garage.demander("descendre", 0); while J.joueur.p.chute != null: await att(.2)
			await att(1.4); J.garage._refaire(0, g); await att(.6); await _trajet(0); await _virage(g)
		print("rate : ", rate); get_tree().quit(); return
	if not "piscine" in OS.get_cmdline_user_args(): for i: int in [0, 1]: await _trajet(i)
	await _piscine(); await _choc(); await _tete(); print("rate : ", rate); get_tree().quit()
func _vers(v: Vehicule, but: Vector3, vmax: float, rayon := 5., d := 40.) -> bool:   # un conducteur ordinaire : il regarde ou il va et freine s'il va trop vite
	var t := 0.
	while t < d:
		await get_tree().physics_frame; t += 1. / 60.; var l := v.global_transform.affine_inverse() * but; if Vector2(l.x, l.z).length() < rayon: return true
		var a := atan2(l.x, l.z); var va := v.linear_velocity.dot(v.global_basis.z); pilote = Vector2(clampf(a * 2.4, -1., 1.), clampf((vmax * (1. - .6 * minf(absf(a), 1.)) - va) * .6, -1., 1.)); haut = maxf(haut, va); penche = minf(penche, v.global_basis.y.y); _presser()
		if "trace" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 20 == 0: print("      ", v.global_position.snapped(Vector3.ONE * .1), " va ", snappedf(va, .1), " a ", snappedf(a, .01), " pil ", pilote.snapped(Vector2.ONE * .1), " br ", snappedf(v._braq_v, .01), " wy ", snappedf(v.angular_velocity.y, .01))
	print("    n'arrive pas : ", v.global_position, " vers ", but); return false
var pilote := Vector2.ZERO; var haut := 0.; var penche := 1.; var dalle: StaticBody3D = null
func _presser() -> void: for x: Array in [["gauche", pilote.x], ["droite", -pilote.x], ["avancer", pilote.y], ["reculer", -pilote.y]]: (Input.action_press(x[0], x[1]) if x[1] > .02 else Input.action_release(x[0]))
func _lacher() -> void: pilote = Vector2.ZERO; _presser()
func _trajet(i: int) -> void:
	var v := J.garage.engins[i]; J.garage.teleporte(i, J.garage._depart); J.garage.demander("monter", i, 0); await att(.5); ok(J.joueur.monture == v and J.joueur.collision_layer == 0, v.genre + " : au volant"); haut = 0.; penche = 1.; var t0 := Time.get_ticks_msec(); var img := Engine.get_physics_frames(); var bien := true
	for q: Array in [[Vector3(44, 0, 58.5), 15.], [Vector3(57, 0, 54), 9.], [Vector3(62, 0, 44), 9.], [Vector3(61, 0, 27), 9.], [Vector3(52, 0, 19), 9.], [Vector3(24, 0, 18.5), 14.], [Vector3(16.5, 0, 17.8), 6.], [Vector3(14., 0, 11), 5.], [Vector3(13.9, 0, -2), 5.]]: bien = bien and await _vers(v, q[0], q[1], 4.)
	pilote = Vector2(0, -1); while v.linear_velocity.dot(v.global_basis.z) > .3: _presser(); await get_tree().physics_frame
	_lacher(); print("    arret ", v.linear_velocity, v.vitesse, v.global_basis.y.y); ok(bien, "%s : rue du fond -> villa en %.1f s, pointe %.1f m/s, inclinaison %.2f" % [v.genre, (Engine.get_physics_frames() - img) / 60., haut, penche]); ok(penche > (.75 if v.genre == "voiture" else .55), "ne se retourne pas"); await att(.3); J.garage.demander("descendre", i); await att(.5); ok(J.joueur.monture == null and J.joueur.collision_layer == 2 and J.joueur.p.chute == null, "descendu en %s, monture %s couche %d chute %s" % [J.joueur.global_position.snapped(Vector3.ONE * .1), J.joueur.monture, J.joueur.collision_layer, J.joueur.p.chute]); ok(J.joueur.global_position.y > -.2 and J.joueur.global_position.distance_to(v.global_position) < 3.2, "a cote de l'engin")
	J.garage.demander("depanneuse", i); await att(.4)
func _virage(g: String) -> void:   # a fond sur la grande ligne puis braque a fond : jusqu'ou ca glisse, est-ce que ca verse
	var v := J.garage.engins[0]; J.garage.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-40, .1, 18.6))); J.garage.demander("monter", 0, 0); await att(.4); pilote = Vector2(0, 1); var h := 0.; var t := 0.; var t10 := -1.
	while t < 4.5: _presser(); await get_tree().physics_frame; t += 1. / 60.; h = maxf(h, v.linear_velocity.length()); if t10 < 0. and h > 10.: t10 = t
	pilote = Vector2(.55, 1); var gl := 0.; var pe := 1.; t = 0.; var c0 := v.global_rotation.y; var de := 0.
	while t < 1.1: _presser(); await get_tree().physics_frame; t += 1. / 60.; pe = minf(pe, v.global_basis.y.y); var l := v.global_basis.inverse() * v.linear_velocity; gl = maxf(gl, rad_to_deg(absf(atan2(l.x, maxf(absf(l.z), .5))))); de = v.derape
	if true:   # le frein a main, puis on contrebraque en gardant les gaz, sur une dalle en l'air
		if dalle == null: dalle = StaticBody3D.new(); var fo := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(200, 1, 200); fo.shape = bx; dalle.add_child(fo); add_child(dalle); dalle.position = Vector3(0, 59.5, 0); await att(.2)
		_lacher(); while J.joueur.p.chute != null: await att(.2)
		await att(1.4); J.garage.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-60, 60.1, 0))); J.garage.demander("monter", 0, 0); await att(.3); pilote = Vector2(0, 1); t = 0.; while v.linear_velocity.length() < 9.5 and t < 5.: _presser(); await get_tree().physics_frame; t += 1. / 60.
		Input.action_press("sauter"); pilote = Vector2(.8, 1); t = 0.; var amax := 0.; var dur := 0.
		while t < 4.:
			_presser(); await get_tree().physics_frame; t += 1. / 60.; var im := roundi(t * 60.); if im % 15 == 0 and "trace" in " ".join(OS.get_cmdline_user_args()): print("      km/h t %.2f v %.1f angle %.0f tient %.2f braq %.2f wy %.2f" % [t, v.linear_velocity.length() * 3.6, v.angle, v.tient, v.braque, v.angular_velocity.y])
			amax = maxf(amax, absf(v.angle)); dur += 1. / 60. if absf(v.angle) > 12. and v.linear_velocity.length() > 4. else 0.; if t > .5: Input.action_release("sauter"); pilote.x = clampf((v.angle + 30. * signf(-v.angle)) * .05, -1., 1.)
		print("    %s : au frein a main derive %.0f degres pendant %.1f s, reste %.0f km/h, debout %.2f" % [g, amax, dur, v.linear_velocity.length() * 3.6, v.global_basis.y.y])
		if v.deux:
			J.garage.teleporte(0, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-60, 60.1, 0))); J.garage.demander("monter", 0, 0); await att(.2); pilote = Vector2(0, 1); t = 0.; while t < 1.2: _presser(); await get_tree().physics_frame; t += 1. / 60.
			Input.action_press("courir"); t = 0.; var pm := 0.; while t < 5. and J.joueur.p.chute == null: _presser(); await get_tree().physics_frame; t += 1. / 60.; pm = maxf(pm, asin(v.global_basis.z.y))
			Input.action_release("courir"); print("    %s : roue arriere %.0f degres, tombe apres %.1f s (%s)" % [g, rad_to_deg(pm), t, J.joueur.p.chute != null])
	_lacher(); print("    %s : 0-36 km/h en %.1f s, %.0f km/h en 4,5 s, virage %.0f degres, derive %.0f degres, penche %.0f degres" % [g, t10, h * 3.6, rad_to_deg(absf(angle_difference(c0, v.global_rotation.y))), gl, rad_to_deg(acos(clampf(pe, -1., 1.)))]); await att(.4); J.garage.demander("descendre", 0); await att(.6)
func _piscine() -> void:
	var v := J.garage.engins[0]; J.garage.teleporte(0, Transform3D(Basis(Vector3.UP, PI), Vector3(14.4, .1, 6))); J.garage.demander("monter", 0, 0); await att(.4); var bien := await _vers(v, Vector3(13.6, 0, -6.5), 6., 2.) and await _vers(v, Vector3(6.5, 0, -11.4), 8., 2.); pilote = Vector2(0, 1); var t := 0.
	while not v.noyee and t < 6.: _presser(); await get_tree().physics_frame; t += 1. / 60.
	_lacher(); ok(bien and v.noyee, "garee dans la piscine %s" % v.global_position); await att(2.5); ok(J.offres.any(func(o: Array) -> bool: return str(o[1]).contains("panneuse")), "la depanneuse est proposee"); J.garage.demander("descendre", 0); await att(1.); print("    a la nage : ", J.joueur.global_position, " dans l'eau ", J.joueur.dans_eau); J.garage.demander("depanneuse", 0); await att(1.2); ok(v.global_position.y > -.2 and not v.noyee, "sortie de l'eau %s" % v.global_position)
func _choc() -> void:   # a fond dans une facade : ejecte
	var v := J.garage.engins[1]; J.garage.teleporte(1, Transform3D(Basis(Vector3.UP, PI), Vector3(-5, .1, 24))); J.garage.demander("monter", 1, 0); await att(.4); pilote = Vector2(0, 1); var tombe := false; var t := 0.
	while t < 5. and not tombe: _presser(); await get_tree().physics_frame; t += 1. / 60.; tombe = J.joueur.p.chute != null
	_lacher(); ok(tombe and J.joueur.monture == null, "choc a la facade : ejecte apres %.1f s" % t); await att(4.); ok(J.joueur.p.chute == null and J.joueur.global_position.y > -.3, "il se releve en %s" % J.joueur.global_position)
func _tete() -> void:   # renverser quelqu'un, et tomber hors du monde
	var v := J.garage.engins[2]; J.garage.teleporte(2, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(20, .1, 58.5))); var g: Marcheur = J.potes.filter(func(x: Marcheur) -> bool: return x.siege == null)[0]
	if g != null: J.garage.demander("monter", 2, 0); await att(.3); g.global_position = Vector3(32, 0, 58.5); pilote = Vector2(0, 1); var t := 0.; while t < 4. and g.p.chute == null: g.global_position = Vector3(32, .0, 58.5) if g.p.chute == null else g.global_position; _presser(); await get_tree().physics_frame; t += 1. / 60.
	_lacher(); ok(g == null or g.p.chute != null, "un habitue renverse vole"); J.garage.demander("descendre", 2); await att(1.)
