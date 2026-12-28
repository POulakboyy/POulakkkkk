extends Node3D
## Joue des scenes sans clavier et prend des photos : -- --plan=nom --sortie=dossier (avec --fixed-fps 60)
var j: Jeu; var o := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.substr(2, i - 2)] = a.substr(i + 1)
	if not o.has("beau"): get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	RenderingServer.render_loop_enabled = false; var t0 := Time.get_ticks_msec(); Jeu.touches(); j = Jeu.new(); add_child(j); j.monter(); j.peupler(o.get("qui", "lapin")); print("charge ", Time.get_ticks_msec() - t0); await call(o.get("plan", "tour")); get_tree().quit()
func attendre(s: float) -> void:
	for i in int(s * 60): await get_tree().process_frame
func photo(n: String, de := Vector3.INF, vers := Vector3.ZERO, f := 45.) -> void:
	var c: Camera3D = j.joueur.cam
	if de != Vector3.INF: c = Camera3D.new(); add_child(c); c.fov = f; c.look_at_from_position(de, vers); c.make_current()
	RenderingServer.render_loop_enabled = true
	for k in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/e_%s.jpg" % [o.sortie, n], .93); RenderingServer.render_loop_enabled = false
	if de != Vector3.INF: c.queue_free(); j.joueur.cam.make_current()
func touche(n: String, s: float) -> void: Input.action_press(n); await attendre(s); Input.action_release(n)
func suite(n: String, k: int, pas_s: float, de: Callable, f := 40.) -> void:
	for i in k:
		var v: Array = de.call(); await photo("%s_%02d" % [n, i], v[0], v[1], f); await attendre(pas_s)
func suivi(d: Vector3, h := .7) -> Callable: return func() -> Array: var q: Vector3 = j.joueur.p.chute.centre() - Vector3(0, .4, 0) if j.joueur.p.chute != null else j.joueur.global_position; return [q + d, q + Vector3(0, h, 0)]
func aller(v: Vector2, cours := false) -> void:   # simule les touches, camera plein nord
	j.joueur.lacet = 0.; j.joueur.tangage = -.1
	for a: Array in [["droite", v.x > 0], ["gauche", v.x < 0], ["reculer", v.y > 0], ["avancer", v.y < 0], ["courir", cours]]:
		if a[1]: Input.action_press(a[0])
		else: Input.action_release(a[0])
func ici(x: float, z: float, cap := PI / 2) -> void: j.joueur.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z)))
func mesurer(s: float, n: String) -> void:   # vitesse, hauteur et glissement des pieds poses
	var l := []; var pire := 0.; var ap := {}
	for i in int(s * 60):
		await get_tree().process_frame; var g := j.joueur
		for c: String in ["G", "D"]:
			var q: Vector3 = g.p.monde(g.p.P[g.p.N["orteil" + c]]) if g.p.N.has("orteil" + c) else Vector3.ZERO
			if ap.has(c) and g.p.pieds[c].pose and g.p.au_sol: pire = maxf(pire, Vector2(q.x - ap[c].x, q.z - ap[c].z).length() * 60.)
			if g.p.pieds[c].pose: ap[c] = q
			else: ap.erase(c)
		if i % 6 == 0: l.append("%.1f/%.2f" % [Vector2(g.velocity.x, g.velocity.z).length(), g.global_position.y])
	print(n, " v/h: ", " ".join(l), "  pied max cm/s ", snappedf(pire * 100, .1))
func course() -> void:
	ici(-6.5, -7.); await attendre(.5); aller(Vector2(1, 0)); await mesurer(.8, "marche"); await suite("c1", 4, .12, suivi(Vector3(0, .9, 3.6))); aller(Vector2(1, 0), true); await mesurer(.7, "course"); await suite("c2", 4, .08, suivi(Vector3(0, .9, 3.6))); aller(Vector2(-1, 0), true); await suite("c3", 4, .1, suivi(Vector3(0, .9, 3.6))); await mesurer(.5, "demi-tour"); aller(Vector2.ZERO); await mesurer(.7, "arret")
func saut() -> void:
	ici(-6., -7.); await attendre(.5); aller(Vector2(1, 0), true); await attendre(.7); Input.action_press("sauter"); j.joueur.veut_sauter = .13; await suite("s", 8, .09, suivi(Vector3(0, .9, 4.2))); Input.action_release("sauter"); await mesurer(.8, "apres saut"); aller(Vector2.ZERO); await attendre(.3); j.joueur.veut_sauter = .13; await mesurer(1., "saut bref sur place")
func chute() -> void:
	ici(-3., -7.); var o2: Pote = j.potes[0]; o2.chemin.clear(); o2.aller(Transform3D(Basis(Vector3.UP, 0), Vector3(-2.05, .02, -7.))); await attendre(.5); j.pousser(); var c := func() -> Array: var q: Vector3 = o2.p.chute.centre() if o2.p.chute != null else o2.global_position + Vector3(0, .6, 0); return [q + Vector3(.8, .9, 3.4), q]
	await suite("k", 12, .28, c)
func nage() -> void:
	ici(0., -6.6, PI); await attendre(.4); aller(Vector2(0, -1), true); await attendre(.35); j.joueur.veut_sauter = .13; await suite("n", 6, .2, suivi(Vector3(3.2, 1.3, 1.2), .3)); aller(Vector2(0, -1)); await attendre(.6); aller(Vector2(1, 0)); await suite("n2", 4, .3, suivi(Vector3(1.8, 1.1, 2.4), .2)); await mesurer(1.5, "nage"); aller(Vector2(0, 1)); await attendre(1.); j.joueur.veut_sauter = .13; await mesurer(1.6, "sortie du bassin")
func releve() -> void:
	ici(-3., -7.); await attendre(.3); var b := j.joueur; b.p.tomber(Vector3(1.5, 1.5, 0), Vector3(0, 0, -2)); var t := 0.
	while b.p.chute != null and t < 6.: await attendre(.05); t += .05
	print("au sol ", t, " s"); await suite("r", 8, .16, suivi(Vector3(1., .9, 3.)))
func bassin() -> void:
	ici(0., -10.2, 0.); await attendre(1.); await photo("e0", Vector3(2.4, .9, -8.2), j.joueur.global_position + Vector3(0, .5, 0)); aller(Vector2(0, 1)); await mesurer(2.2, "sortie du bassin"); aller(Vector2.ZERO)
func billard() -> void:
	ici(-3.1, -2.4); await attendre(.5); j._au_billard(); await attendre(.8); await photo("b0"); await photo("b1", Vector3(-1.2, 1.5, -.6), Vector3(-2.3, .85, -2.4)); Input.action_press("agir"); await attendre(1.1); await photo("b2", Vector3(-1.2, 1.5, -.6), Vector3(-2.3, .85, -2.4)); Input.action_release("agir"); await attendre(.35); await photo("b3"); await attendre(1.5); await photo("b4", Vector3(-1., 2.2, -1.2), Vector3(-.9, .8, -2.35), 55.)
	var t := 0.; while j.billard.bouge and t < 20.: await attendre(.1); t += .1
	print("billard calme apres ", t, " s ; empochees ", j.billard.dedans.count(false))
func canape() -> void: await attendre(3.2); await photo("ca1", Vector3(4.2, 1.35, -1.6), Vector3(7., .75, -2.4)); await photo("ca2", Vector3(5.2, 1.2, -2.5), Vector3(6.7, .95, -2.85), 34.); await photo("ca3", Vector3(.2, 1.5, .1), Vector3(1.3, .95, 1.6), 34.); await photo("ca4", Vector3(-4.3, 1.55, .1), Vector3(-6.6, 1.35, .9), 30.)
func tour() -> void: await attendre(3.2); await photo("poker", Vector3(.3, 1.45, -.6), Vector3(2.4, .95, 1.7)); await photo("canape", Vector3(4.6, 1.3, -2.6), Vector3(7., .8, -3.)); await photo("bar", Vector3(-3.7, 1.5, -.2), Vector3(-6.6, 1.2, 1.1)); await photo("joueur")
func chrono() -> void:
	await attendre(.2); var a := Time.get_ticks_msec(); await attendre(1.); var b := Time.get_ticks_msec(); print("60 images de logique ", b - a)
	for i in 3: a = Time.get_ticks_msec(); await photo("t"); print("photo ", Time.get_ticks_msec() - a)
	for x: String in ["p", "eau", "fumee", "mains", "tout"]:
		for g in j.gens:
			if x == "p": g.set_process(false)
			elif x == "mains" and "mains" in g: g.mains.set_process(false)
		if x == "eau": j.eau.actif = false
		if x == "fumee": j.fumee.set_process(false)
		if x == "tout": j.set_process(false)
		a = Time.get_ticks_msec(); await attendre(1.); print("sans ", x, " ", Time.get_ticks_msec() - a)
func dessin() -> void:   # cout de chaque partie de l'image
	await attendre(.3); var ici_ := get_viewport().get_camera_3d(); print("cam ", ici_.global_position)
	for x: String in ["complet", "complet", "sans poils", "sans corps", "sans eau", "sans decor", "vide"]:
		for g in j.gens:
			if x == "sans poils": for m: Node in g.p.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).visible = not ((m as MeshInstance3D).material_override == g.p.mp or (m as MeshInstance3D).get_surface_override_material(0) == g.p.mp)
			if x == "sans corps": g.p.visible = false; g.p.set_process(false); g.set_process(false)
		if x == "sans eau": j.eau.visible = false; j.eau.actif = false
		if x == "sans decor": j.decor.visible = false
		RenderingServer.render_loop_enabled = true; await get_tree().process_frame; var a := Time.get_ticks_msec()
		for k in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image(); print(x, " : ", (Time.get_ticks_msec() - a) / 3, " ms/image, triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), ", appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); RenderingServer.render_loop_enabled = false
func pote(e: String) -> Pote:
	for g in j.potes: if g.p.espece == e: return g
	return null
func exporter(n: String, de: Vector3, vers: Vector3, focale: float, net: Vector3, ouvre := 2.) -> void:   # focale en mm, net : point de mise au point
	await photo("x_" + n, de, vers, rad_to_deg(2. * atan(20.25 / 2. / focale))); await get_tree().process_frame; ExportScene.ecrire(j, "%s/scene_%s.bin" % [o.sortie, n], [de.x, de.y, de.z, vers.x, vers.y, vers.z, focale, net.x, net.y, net.z, ouvre])
func fixer(g: Marcheur, tr: Transform3D, siege := false) -> void:
	if g is Pote: (g as Pote).chemin.clear(); (g as Pote).set_process(true); (g as Pote).mains.auto = false
	if g.siege != null: g.lever_du_siege()
	g.aller(tr); g.remove_meta("cache") if g.has_meta("cache") else null
	if siege: g.asseoir(tr); g.p._ass = 1.
func cacher(l: Array) -> void: for g in j.gens: if g.p.espece in l: g.set_meta("cache", 1); g.p.visible = false
func regarder(g: Marcheur, q: Vector3) -> void: g.set_meta("regard", q)
func affiches() -> void:   # met en scene les images de chargement
	j.joueur.actif = false; var L := j.joueur; var O := pote("ours"); var C := pote("chat"); var K := pote("cochon"); var D := pote("canard"); var q: String = o.get("scene", "comptoir")
	var tr := func(x: float, y: float, z: float, cap: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, cap), Vector3(x, y, z))
	if q == "comptoir":
		fixer(O, tr.call(-6.5, 0, .35, 1.25)); fixer(L, tr.call(-4.62, .77, .1, -PI / 2), true); L.p.regard = null; O.mains.servir(); j.mains.servir(); cacher(["chat", "cochon", "canard"]); await attendre(1.5); for i in 30: O.p.regard = L.p.levres(); L.p.regard = O.p.levres(); await attendre(.05)
		await exporter(q, Vector3(-4.75, 1.50, -2.35), Vector3(-5.55, 1.18, .4), 34., O.p.levres(), 2.)
	if q == "poker":
		var s := func(i: int) -> Transform3D: return j.sieges[i]
		fixer(C, s.call(3), true); fixer(D, s.call(2), true); fixer(K, s.call(4), true); C.mains.allumer(false) if C.mains.fume == null else null; C.mains.poser(); K.mains.allumer(true) if K.mains.fume == null else null; cacher(["ours", "lapin"]); await attendre(3.4); C.mains.tirer(); for i in 22: C.p.regard = D.p.levres(); K.p.regard = C.p.levres(); D.p.regard = Vector3(1., .8, 1.7); await attendre(.05)
		await exporter(q, Vector3(.10, 1.13, .10), Vector3(1.28, 1.20, 2.2), 27., C.p.levres(), 2.)
	if q == "plongeon":
		fixer(L, tr.call(-1.3, .02, -6.9, PI)); fixer(D, tr.call(1.7, -.45, -11.2, .5)); cacher(["ours", "chat", "cochon"]); await attendre(1.2); j.joueur.set_process(true); L.envie = Vector3(0, 0, -1); L.velocity = Vector3(0, 5.6, -4.6); L.p.tomber(Vector3(.3, 5.3, -4.4), Vector3(-1.6, .3, .4)); D.p.regard = L.p.levres(); await attendre(.52); D.p.regard = L.p.chute.centre(); await attendre(.12)
		await exporter(q, Vector3(3.6, .30, -12.9), Vector3(-.6, .85, -8.2), 30., L.p.chute.centre(), 4.)
	if q == "canape":
		fixer(K, j.sieges[7], true); fixer(L, j.sieges[8], true); K.mains.allumer(true) if K.mains.fume == null or not K.mains.cigare else null; j.mains.servir(); cacher(["ours", "chat", "canard"]); await attendre(2.); for i in 20: L.p.regard = K.p.levres(); K.p.regard = Vector3(3., 1.2, -1.6); await attendre(.05)
		await exporter(q, Vector3(4.5, 1.12, -2.05), Vector3(6.85, .86, -2.42), 26., K.p.levres(), 2.)
	if q == "bousculade":
		fixer(O, tr.call(-2.0, .02, -6.6, .4)); fixer(L, tr.call(-3., .02, -6.6, PI / 2)); cacher(["chat", "cochon", "canard"]); await attendre(.8); L.p.buts.D = {"pos": L.p.levres() + Vector3(.62, -.25, .16), "doigts": Vector3(.4, .9, 0), "pouce": Vector3(0, .3, 1), "w": 1., "serre": 0.}; L.p.buts.G = {"pos": L.p.levres() + Vector3(.62, -.25, -.16), "doigts": Vector3(.4, .9, 0), "pouce": Vector3(0, .3, -1), "w": 1., "serre": 0.}; await attendre(.25); O.p.tomber(Vector3(3.2, 1.4, -.4), Vector3(0, .5, -2.4)); O.p.humeur = 0.; await attendre(.36); await exporter(q, Vector3(-1.7, .62, -3.3), Vector3(-1.75, .85, -6.6), 32., L.p.levres(), 2.8)
	if q.begins_with("portrait_"):
		var e := q.substr(9); var g: Marcheur = L if e == L.p.espece else pote(e); fixer(g, tr.call(0, 0, -6.5, 0)); cacher(["ours", "chat", "lapin", "cochon", "canard"].filter(func(x: String) -> bool: return x != e)); await attendre(1.); var h := g.p.levres(); for i in 20: g.p.regard = h + Vector3(.5, .12, 2.); await attendre(.05)
		h = g.p.levres(); await exporter(q, h + Vector3(.22, .03, 1.75), h + Vector3(0, -.04, 0), 46., h, 4.)
func facade() -> void:
	var k := 0; await attendre(1.)
	for v: Array in [[Vector3(-8.9, 1.5, -6.6), Vector3(-8.0, 1.45, -5.), 40.], [Vector3(-9.0, 1.5, -6.9), Vector3(-7.6, 1.4, -5.), 44.], [Vector3(-7.9, 1.5, -7.2), Vector3(-7.6, 1.4, -5.), 46.], [Vector3(8., 1.5, -7.4), Vector3(7.4, 1.4, -5.), 48.]]: await photo("fa%d" % k, v[0], v[1], v[2]); k += 1
func moustaches() -> void:
	for e: String in ["ours", "chat", "lapin", "cochon", "canard"]:
		var g := Marcheur.new(e, ["h_hoodie", "b_jean", "chaussures", "m_guidon"] if e != "canard" else ["h_hoodie", "b_jean", "pieds", "m_guidon"], {}); add_child(g); g.set_physics_process(false); g.aller(Transform3D(Basis(), Vector3(0, .02, -6.5))); await attendre(.6); g.p.regard = g.p.levres() + Vector3(.1, .1, 2); await attendre(.7); await photo("m_" + e, g.p.levres() + Vector3(.16, .03, .85), g.p.levres(), 34.); g.queue_free()
func tableaux() -> void: await attendre(.5); await photo("ta1", Vector3(5.2, 1.7, -2.2), Vector3(8., 1.9, -2.2), 50.); await photo("ta2", Vector3(5.6, 1.7, .95), Vector3(8., 1.9, .95), 45.); await photo("ta3", Vector3(-3.0, 1.45, .3), Vector3(-6.6, 1.25, .8), 45.)
func couture() -> void: await attendre(.3); await photo("co1", Vector3(1., 2., -8.), Vector3(9., 3.4, -8.), 65.); await photo("co2", Vector3(1., 2., -8.), Vector3(9., 3.4, -4.), 65.); await photo("co3", Vector3(1., 2., -8.), Vector3(5., 3.4, -16.), 65.); await photo("co4", Vector3(1., 2., -8.), Vector3(-7., 3.4, -14.), 65.)
func contacts() -> void:   # marcher droit sur un ami, le froler, lui sauter dessus, passer a trois dans un couloir : jamais l'un dans l'autre
	var O := pote(o.get("cible", "ours")); fixer(O, Transform3D(Basis(Vector3.UP, 0.), Vector3(0, .02, -7.))); var g := j.joueur; var creux := func() -> float: var d := O.global_position - g.global_position; d.y = 0.; return d.length() - g.rayon(d.normalized()) - O.rayon(-d.normalized())
	for q: Array in [["face", -1.8, 0., false], ["epaule", -1.8, .45, false], ["course", -3.2, .2, true]]:
		O.aller(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0, .02, -7.))); ici(q[1], -7. + q[2]); await attendre(.5); aller(Vector2(1, 0), q[3]); var pire := 9.
		for i in 8:
			for k in 11: await get_tree().process_frame; if O.p.chute == null and g.p.chute == null: pire = minf(pire, creux.call())
			if i % 2 == 1: await photo("co_%s%d" % [q[0], i / 2], O.p.global_position * .5 + g.p.global_position * .5 + Vector3(0, 1.1, 3.4), O.p.global_position * .5 + g.p.global_position * .5 + Vector3(0, .65, 0), 40.)
		print("contact %s : recouvrement max %.1f cm, ami deplace de %.2f m, tombe %s" % [q[0], -pire * 100., Vector2(O.global_position.x, O.global_position.z + 7.).length(), O.p.chute != null]); aller(Vector2.ZERO); await attendre(2.5)
	O.aller(Transform3D(Basis(), Vector3(0, .02, -7.))); g.aller(Transform3D(Basis(), Vector3(0, 2.2, -7.))); var h := 0.; await attendre(.35); for i in 40: await get_tree().process_frame; h = maxf(h, g.velocity.y)
	print("rebond sur la tete : ", snappedf(h, .1), " m/s")
