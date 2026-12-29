extends Node3D
## La partie jouee a la manette, par de faux evenements de bouton et de stick. -- --sans-auto --fenetre
var P: Node3D; var J: Jeu; var rate := 0
func _ready() -> void:
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	J = P.jeu; await att(.5); await b(JOY_BUTTON_DPAD_DOWN); dire("la manette est reconnue", Manette.active); await b(JOY_BUTTON_DPAD_UP); P._entrer(); await att(1.6)
	var j := J.joueur; j.aller(Transform3D(Basis(), Vector3(-1., .02, 4.6))); await att(.3); var o := j.global_position; axe(JOY_AXIS_LEFT_Y, -1.); await att(1.); axe(JOY_AXIS_LEFT_Y, 0.); dire("le stick fait marcher", j.global_position.distance_to(o) > .8)
	var l := j.lacet; axe(JOY_AXIS_RIGHT_X, 1.); await att(.4); axe(JOY_AXIS_RIGHT_X, 0.); dire("le stick droit tourne la vue", absf(wrapf(j.lacet - l, -PI, PI)) > .3); await att(.3)
	j.aller(Transform3D(Basis(), Vector3(-1., .02, 4.6))); await att(.4); var h := 0.; bouton(JOY_BUTTON_A, true); for i in 20: await att(.03); h = maxf(h, j.global_position.y)
	bouton(JOY_BUTTON_A, false); dire("A saute", h > .3); await att(.6)
	bouton(JOY_BUTTON_LEFT_SHOULDER, true); await att(.2); dire("LB ouvre la roue", Roue.ici.ouverte); axe(JOY_AXIS_RIGHT_Y, -1.); await att(.2); dire("on vise en haut", Roue.ici.vise == 0); bouton(JOY_BUTTON_LEFT_SHOULDER, false); await att(.1); axe(JOY_AXIS_RIGHT_Y, 0.); dire("on relache, il salue", j.p.geste == 1); await att(2.2)
	await b(JOY_BUTTON_RIGHT_SHOULDER); dire("RB gifle", j.p.geste == 19); await att(1.); await b(JOY_BUTTON_DPAD_UP); await att(.1); dire("croix haut danse", j.p.geste >= 24); await b(JOY_BUTTON_DPAD_UP); await att(.2)
	j.aller(Transform3D(Basis(), J.sieges[0].origin * Vector3(1, 0, 1) + Vector3(0, .02, -.6))); await att(.5); if j.siege == null: await b(JOY_BUTTON_X)
	await att(1.); dire("X assoit", j.siege != null); var t: Table = J.a_table; if t == null: finir(); return
	await b(JOY_BUTTON_DPAD_RIGHT); for i in 100: if t.vue.get("act", []).is_empty(): await att(.1)
	dire("croix droite lance le poker", t.vue.get("j", "") == "Poker"); await b(JOY_BUTTON_RIGHT_SHOULDER); await att(.5); dire("RB ouvre la triche", J.triche.ouvert); await b(JOY_BUTTON_X); await att(.3); dire("X la tente", j.p.geste == 23 and not J.triche.ouvert); await att(4.)
	for i in 80: if t.vue.get("act", []).is_empty(): await att(.1)
	var tour: bool = not t.vue.get("act", []).is_empty(); await b(JOY_BUTTON_X); await att(.15); dire("X suit", tour and (t.vue.act.is_empty() or t.vue.c.size() > 0)); await b(JOY_BUTTON_DPAD_DOWN); await att(.4); dire("croix bas leve", j.siege == null)
	await att(.3); await b(JOY_BUTTON_BACK); await att(.5); var ca: Carte = P.hud.carte; dire("Back ouvre la carte", ca.ouverte); await b(JOY_BUTTON_DPAD_UP); await att(.1); axe(JOY_AXIS_LEFT_Y, -1.); await att(.1); axe(JOY_AXIS_LEFT_Y, 0.); dire("on choisit un lieu", ca.vise >= 0); await b(JOY_BUTTON_X); await att(.5); dire("X trace la route", J.guide.actif() and not ca.ouverte and j.actif); J.guide.oublier()
	var av: Array = [Reglages.d.boutons.duplicate(), Reglages.d.touches.duplicate()]; Manette.echanger("agir", JOY_BUTTON_B); dire("les boutons s'echangent", Manette.bouton("agir") == JOY_BUTTON_B and Manette.bouton("choix2") == 105 and Manette.bouton("accroupir") == 105); Reglages.d.boutons = av[0]
	Reglages.d.touches = {"agir": KEY_P, "utiliser": -MOUSE_BUTTON_MIDDLE}; Jeu.touches(); Manette.active = false; dire("clavier et souris se changent", Jeu.code("agir") == KEY_P and Jeu.touche("utiliser") == "molette" and Jeu.touche("choix1") == "molette" and Jeu.touche("pousser") == "clic droit"); Reglages.d.touches = av[1]; Jeu.touches(); Manette.active = true
	await b(JOY_BUTTON_START); await att(.4); dire("Start met en pause", P.menu.ouvert); finir()
func finir() -> void: print("FIN ", rate, " rate"); get_tree().quit()
func dire(t: String, ok: bool) -> void: rate += int(not ok); print("ok   " if ok else "RATE ", t)
func att(s: float) -> void: await get_tree().create_timer(s).timeout
func bouton(n: int, p: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = n; e.pressed = p; e.pressure = float(p); Input.parse_input_event(e)
func axe(n: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = n; e.axis_value = v; Input.parse_input_event(e)
func b(n: int) -> void: bouton(n, true); await att(.08); bouton(n, false); await att(.08)
