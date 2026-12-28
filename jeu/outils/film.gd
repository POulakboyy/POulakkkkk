extends Node3D
## Le film de presentation : la vraie partie, jouee par des touches simulees et enregistree par le moteur avec le son.
## godot --write-movie film.avi --fixed-fps 30 outils/film.tscn -- --sans-auto --de=0 --a=9
var P: Node3D; var J: Jeu; var L: Joueur; var o := {}; const FPS := 30.
var noir := ColorRect.new()
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	seed(5); var plans := [ecran, porte, vestiaire, terrasse, plongeon, bousculade, comptoir, billard, canape, fin]; var de := int(o.get("de", "0")); var fin_ := int(o.get("a", str(plans.size() - 1))); RenderingServer.render_loop_enabled = de == 0
	if de == 0: await ecran()
	P = load("res://principal.tscn").instantiate(); add_child(P); RenderingServer.render_loop_enabled = false; var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl); noir.color = Color.BLACK; noir.set_anchors_preset(Control.PRESET_FULL_RECT); noir.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(noir)
	if not P.pret: await P.charge
	Reglages.d.qualite = 2; Reglages.d.auto = 0; Reglages.appliquer(get_viewport(), P.jeu); get_viewport().msaa_3d = Viewport.MSAA_DISABLED; get_viewport().scaling_3d_scale = 1. if o.has("essai") else .85; AudioServer.set_bus_volume_linear(0, .9); J = P.jeu; L = J.joueur; P.hud._duree = 0.; await att(1.); print("DEBUT ", Engine.get_frames_drawn(), " ", Engine.get_process_frames())
	if de >= 3: P._entrer(); await att(1.8)
	for i in range(maxi(de, 1), fin_ + 1): L = J.joueur; await plans[i].call(); couper()
	print("FINI ", Engine.get_process_frames()); get_tree().quit()
var _n := 0; var _vu := false   # --essai=1 : pas de film, une photo toutes les 0,8 s
func att(s: float) -> void: for i in int(s * FPS): await pas_()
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
