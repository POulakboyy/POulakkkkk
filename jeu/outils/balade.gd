extends Node
## Essai de la grande carte sans ecran : on part du quartier par la route jusqu'a une maison, on y entre, puis on revient. -- --maison=6 --genre=voiture
var P: Node3D; var J: Jeu; var rate := 0; var o := {}
func ok(b: bool, t: String) -> void: print("  ok   " if b else "  RATE ", t); rate += 0 if b else 1
func att(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.auto = 0; P._entrer(); await att(.6); J.trafic._ia.clear(); for v in J.garage.engins: if v.pilote() < 0: v.occupants[0] = 0; v.placer(Transform3D(Basis(), Vector3(v.n * 5. - 50., .1, 66.)))
	var m := int(o.get("maison", "6")); var g: String = o.get("genre", "voiture"); J.garage._refaire(0, g); var v := J.garage.engins[0]; await att(.1)
	var but: Vector3 = J.voyage.maisons[m][1] + Vector3(4, 0, 18.5); var aller := J.decor.monde.chemin(Vector3(0, 0, 20.), but); var d0 := aller[2] - aller[1]; v.placer(Transform3D(Basis(Vector3.UP, atan2(d0.x, d0.z)), aller[1] + Vector3(0, .1, 0))); await att(.3); J.garage.demander("monter", 0, 0); await att(.3)
	await _suivre(v, aller, "aller vers " + J.voyage.nom(m)); ok(Voyage.k == m, "la villa est la : repere %d" % Voyage.k); await _garer(v, Vector3(14, 0, 4)); ok(v.global_position.distance_to(Vector3(14, 0, 4)) < 7. and absf(v.global_position.y) < .4, "garee dans l'allee %s" % v.global_position.snapped(Vector3.ONE * .1))
	J.garage.demander("descendre", 0); await att(.6); J.joueur.aller(Transform3D(Basis(), Vector3(-1.1, .02, 9.))); J.joueur.lacet = 0.; Input.action_press("avancer"); await att(5.); Input.action_release("avancer"); ok(J.joueur.global_position.z < 4. and J.joueur.global_position.y > -.1, "entre a pied %s, plaque %s" % [J.joueur.global_position.snapped(Vector3.ONE * .1), J.quartier.plaque.text])
	J.garage.demander("monter", 0, 0); await att(.4); var re := 0.; while v.global_position.z < 17.5 and re < 9.: _presser(0., -.8); await get_tree().physics_frame; re += 1. / 60.
	ok(v.global_position.z > 15., "ressort en marche arriere %s" % v.global_position.snapped(Vector3.ONE * .1)); var rl := J.decor.monde.chemin(Voyage.carte(v.global_position), Monde.PORTAIL); var d1 := rl[3] - rl[2]; v.placer(Transform3D(Basis(Vector3.UP, atan2(d1.x, d1.z)), Voyage.ici(rl[2]) + Vector3(0, .15, 0))); await att(.3); await _suivre(v, rl, "retour"); ok(Voyage.k == 0 and v.global_position.distance_to(Monde.PORTAIL) < 30., "revenu %s repere %d" % [v.global_position.snapped(Vector3.ONE), Voyage.k]); ok(J.quartier.rue.visible and J.trafic.process_mode == Node.PROCESS_MODE_INHERIT, "la rue est revenue"); print("rate : ", rate); get_tree().quit()
func _presser(x: float, y: float) -> void: for a: Array in [["gauche", x], ["droite", -x], ["avancer", y], ["reculer", -y]]: (Input.action_press(a[0], a[1]) if a[1] > .02 else Input.action_release(a[0]))
func _vers(v: Vehicule, c: Vector3, vm: float) -> float:
	var l := v.global_transform.affine_inverse() * c; var a := atan2(l.x, l.z); var va := v.linear_velocity.dot(v.global_basis.z); _presser(clampf(a * 2.6, -1., 1.), clampf((vm - va) * .6, -1., 1.)); return va
func _autour(v: Vehicule) -> Array:   # ce qui est colle a la voiture
	var b := BoxShape3D.new(); b.size = Vector3(2.4, 1.1, 5.); var q := PhysicsShapeQueryParameters3D.new(); q.shape = b; q.transform = v.global_transform.translated(Vector3(0, .95, 0)); q.exclude = [v.get_rid()]; var r := []
	for h: Dictionary in v.get_world_3d().direct_space_state.intersect_shape(q, 8): var n: CollisionObject3D = h.collider; var f: Node3D = n.shape_owner_get_owner(n.shape_find_owner(h.shape)); r.append([n.name, (f as CollisionShape3D).shape.get_class(), v.global_transform.affine_inverse() * f.global_position if f != null else null])
	return r
func _garer(v: Vehicule, c: Vector3) -> void:
	var t := 0.; while t < 14. and Vector2(v.global_position.x - c.x, v.global_position.z - c.z).length() > 2.6: _vers(v, c, 4.); await get_tree().physics_frame; t += 1. / 60.
	_presser(0., 0.); while v.linear_velocity.length() > .3 and t < 20.: _presser(0., -1. if v.linear_velocity.dot(v.global_basis.z) > .2 else 0.); await get_tree().physics_frame; t += 1. / 60.
	_presser(0., 0.)
func _suivre(v: Vehicule, l: PackedVector3Array, nom: String) -> void:
	var i := 0; var t := 0.; var haut := 0.; var saut := 0.; var der := Voyage.carte(v.global_position); var bloque := 0.; var pen := 1.; var hors := 0.; var air := 0.; var ph := Engine.get_physics_frames(); var t0 := Time.get_ticks_msec(); var recul := 0
	for q in mini(l.size(), 6): if l[q].distance_to(der) < l[i].distance_to(der): i = q
	i += 1; var av := v.global_basis.z; if (l[mini(i + 1, l.size() - 1)] - l[i]).normalized().dot(av) < -.3: print("    part a l'envers")
	while i < l.size() - 2 and t < 420.:
		await get_tree().physics_frame; t += 1. / 60.; var p := Voyage.carte(v.global_position); saut = maxf(saut, p.distance_to(der) - v.linear_velocity.length() / 60.); der = p
		while i < l.size() - 1 and Vector2(l[i].x - p.x, l[i].z - p.z).length() < 6. + v.linear_velocity.length() * .35: i += 1
		var vm := 40.; var d := 0.; for k in range(i, mini(i + 34, l.size() - 2)):   # il lit la route : jamais plus vite que le prochain virage
			var a := l[k] - l[maxi(k - 2, 0)]; var b := l[mini(k + 2, l.size() - 1)] - l[k]; a.y = 0; b.y = 0; var cb := absf(a.signed_angle_to(b, Vector3.UP)) / maxf(b.length(), 1.); vm = minf(vm, sqrt(pow(sqrt(6.5 / maxf(cb, .003)), 2.) + 2. * 5. * d)); d += l[k].distance_to(l[k + 1])
		var dr := (l[mini(i + 1, l.size() - 1)] - l[i]).normalized(); var va := _vers(v, Voyage.ici(l[i] - dr.cross(Vector3.UP) * -1.5), vm); haut = maxf(haut, va); pen = minf(pen, v.global_basis.y.y); air = maxf(air, v.en_air); if J.voyage.zone(v.global_position) == "herbe": hors += 1. / 60.
		if bloque > 1. and recul < 4:   # coince : une marche arriere, comme tout le monde
			recul += 1; bloque = 0.; var cote := signf((v.global_transform.affine_inverse() * Voyage.ici(l[i])).x); for x in 110: _presser(-cote, -1.); t += 1. / 60.; await get_tree().physics_frame
			_presser(0., 0.); der = Voyage.carte(v.global_position); continue
		bloque = bloque + 1. / 60. if v.linear_velocity.length() < .6 else 0.; if bloque > 5.: print("    bloque a ", p.snapped(Vector3.ONE), " point ", i, "/", l.size(), " ", l[i], " repere ", Voyage.k, " touche ", _autour(v)); break
		if OS.get_cmdline_user_args().has("--trace") and int(t * 60.) % 600 == 0: print("    %.0f s : %s point %d/%d %s vitesse %.1f %s" % [t, p.snapped(Vector3.ONE), i, l.size(), l[i].snapped(Vector3.ONE), v.linear_velocity.length(), _autour(v)])
	ok(i >= l.size() - 2, "%s : %.1f km en %.0f s, pointe %.0f km/h, plus gros saut %.2f m, penche %.2f, hors route %.1f s, en l'air %.1f s (%.0f images/s)" % [nom, Monde.longueur(l) / 1000., t, haut * 3.6, saut, pen, hors, air, (Engine.get_physics_frames() - ph) * 1000. / maxf(Time.get_ticks_msec() - t0, 1)])
