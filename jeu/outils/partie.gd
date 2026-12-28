extends Node3D
## Vraie partie jouee par des touches simulees : entree, bar, biere, cigarette, canape, billard, pause, changement d'animal. -- --sans-auto --sortie=dossier
var P: Node3D; var J: Jeu; var o := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	RenderingServer.render_loop_enabled = false; P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; Reglages.d.qualite = 0; get_viewport().msaa_3d = Viewport.MSAA_DISABLED; await att(1.); P.menu.porte.survol = 0; await touche(KEY_ENTER); await att(1.4); dire("page inviter", P.menu.vue == "inviter"); P.menu.plaques.inviter.activer(2); await att(2.8); dire("entre", P.en_jeu and get_viewport().get_camera_3d() == J.joueur.cam)
	await poser_a(-4.2, .3, -PI / 2); dire("invite bar : " + J.invite, J.invite != ""); await photo("p_bar"); await touche(KEY_E); await att(.5); dire("assis", J.joueur.siege != null)
	await touche(KEY_E); await att(.6); dire("la carte", J.mode != null); await photo("p_carte"); await touche(KEY_X); await att(.5); dire("carte rangee, toujours assis", J.mode == null and J.joueur.siege != null); await touche(KEY_R); await att(1.); dire("une biere", J.mains.verre != null and J.mains.niveau > .9); var n := J.mains.niveau; Input.action_press("agir"); await att(.1); Input.action_release("agir"); await att(3.); dire("a bu %.2f -> %.2f" % [n, J.mains.niveau], J.mains.niveau < n)
	await touche(KEY_F); await att(2.4); dire("cigarette", J.mains.fume != null); await photo("p_assis"); await touche(KEY_X); await att(1.5); dire("debout", J.joueur.siege == null)
	var q := J.joueur.global_position; Input.action_press("avancer"); await att(1.); Input.action_release("avancer"); dire("marche %.1f m" % q.distance_to(J.joueur.global_position), q.distance_to(J.joueur.global_position) > .5)
	await poser_a(-2.65, -2.35, PI / 2); dire("invite billard : " + J.invite, J.invite == "Jouer contre un habitué"); await photo("p_invite"); await touche(KEY_E); await att(1.2); dire("au billard", J.au_billard); Input.action_press("agir"); await att(.9); await photo("p_billard"); Input.action_release("agir"); await att(1.); dire("la blanche roule ou a roule", true); await touche(KEY_E); await att(.5); dire("quitte", not J.au_billard)
	for i: int in [9, 11, 6, 7, 1]: J.joueur.asseoir(J.sieges[i]); await att(.5); J.joueur.lever_du_siege(); await att(.3); var z := J.joueur.global_position; J.joueur.lacet = J.sieges[i].basis.get_euler().y + (0. if i > 8 or i < 6 else PI); Input.action_press("avancer"); await att(.8); Input.action_release("avancer"); dire("quitte le siege %d : %.1f m" % [i, z.distance_to(J.joueur.global_position)], z.distance_to(J.joueur.global_position) > .5)
	await touche(KEY_ESCAPE); await att(1.5); dire("pause", not P.en_jeu and P.menu.ouvert); P.menu.ouvrir("vestiaire"); await att(.5); P.menu.vest.activer(0, 1); P.menu.vest.activer(4, 1); await att(1.); dire("animal " + Reglages.d.animal, Reglages.d.animal != "lapin"); P.menu.vest.activer(6); await att(.5); P.menu.porte.activer(0); await att(2.5); dire("revient en " + J.joueur.p.espece, J.joueur.p.espece == Reglages.d.animal and P.en_jeu); await photo("p_retour")
	Reglages.d.animal = "lapin"; Reglages.d.tenue = {}; Reglages.d.qualite = 2; Reglages.ecrire(); print("FIN"); get_tree().quit()
func dire(t: String, ok: bool) -> void: print("ok   " if ok else "RATE ", t)
func att(s: float) -> void: for i in int(s * 60): await get_tree().process_frame
func touche(k: int) -> void:
	for b: bool in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = b; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func poser_a(x: float, z: float, cap: float) -> void: J.joueur.aller(Transform3D(Basis(Vector3.UP, cap), Vector3(x, .02, z))); J.joueur.lacet = cap + PI; await att(.8)
func photo(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [o.sortie, n], .93); RenderingServer.render_loop_enabled = false
