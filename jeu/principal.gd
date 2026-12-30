extends Node3D
## La soiree complete : chargement, facade, entree, pause. Options d'essai : -- --qui=ours --direct --sans-auto
var jeu: Jeu; var menu: Menu; var hud: Hud; var reseau: Reseau; var voix: Voix; var _compte := false; var o := {}; var en_jeu := false; var _tenue := ""; var _fondu := -1.0; var _de: Transform3D; var _fov := 34.0; var nettete: Nettete; var pret := false; var _echo := 0.0
signal charge
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.substr(2, i - 2) if i > 0 else a.substr(2)] = a.substr(i + 1) if i > 0 else "1"
	get_tree().node_added.connect(func(n: Node) -> void: if n is Label3D: n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)   # les enseignes ne crenelent plus de loin
	Textures.prevoir(); Reglages.lire(); Carnet.lire(); Jeu.touches(); var c := Chargement.new(o.get("ecran", "")); add_child(c); Reglages.appliquer(get_viewport(), null)
	for i in 3: await get_tree().process_frame
	while Textures.pret() < 1.: c.part = .3 * Textures.pret(); await get_tree().process_frame   # l'ecran reste anime pendant que les autres coeurs lisent
	jeu = Jeu.new(); reseau = Reseau.new(jeu); add_child(jeu); add_child(reseau); voix = Voix.new(jeu); add_child(voix); jeu.son = Son.new(); jeu.add_child(jeu.son); c.part = .32; await get_tree().process_frame; await jeu.monter_doucement(func(p: float) -> void: c.part = .32 + .33 * p); _peupler(); c.part = .7; await get_tree().process_frame
	menu = Menu.new(jeu); add_child(menu); hud = Hud.new(jeu); add_child(hud); menu.hud = hud; menu.entrer.connect(_entrer); _relier(); menu.quitter.connect(func() -> void: get_tree().quit()); Reglages.appliquer(get_viewport(), jeu)
	var v := Camera3D.new(); v.fov = 80.; add_child(v); v.make_current(); jeu.joueur.p.visible = true   # chaque matiere est vue une fois derriere l'image : plus aucun accroc ensuite
	v.look_at_from_position(Vector3(-3, 1.8, 4.6), Vector3(1.6, 1, -3))
	var ch := Chauffe.new(self); add_child(ch); var tot := maxi(ch.reste(), 1); jeu.visible = false   # rien d'autre a dessiner pendant ce temps
	while ch.reste() > 0: ch.suite(v, 6); await get_tree().process_frame; c.part = .7 + .26 * (1. - ch.reste() / float(tot))
	ch.queue_free(); jeu.visible = true; await get_tree().process_frame; await get_tree().process_frame; for n in jeu.get_children(): if n != jeu.decor and not n is Marcheur: Chauffe.portee(n)
	nettete = Nettete.new(get_viewport(), jeu); nettete.actif = not o.has("sans-auto"); add_child(nettete); menu.ouvrir("porte", true); v.queue_free(); jeu.son.lancer(); c.part = 1.; c.fin = true; pret = true; charge.emit()
	if o.has("heberge"): _inviter()
	elif o.has("rejoint"): reseau.rejoindre(o.rejoint)
	elif o.has("direct"): _entrer()
func _relier() -> void:
	menu.inviter.connect(_inviter); menu.rejoindre.connect(func(c: String) -> void: _habiller(); hud.dire("J'appelle…"); reseau.rejoindre(c)); menu.lacher.connect(func() -> void: await _au_revoir(); reseau.quitter(); menu.en_partie = false; menu.ouvrir("porte"))
	reseau.dit.connect(hud.dire); reseau.code_pret.connect(menu.etat_porte); reseau.entre.connect(_entrer); reseau.arrivee.connect(_ami); reseau.arrivee.connect(func(id: int) -> void: for r in jeu.radios: r.nouveau(id)); reseau.coupe.connect(_coupe)
func _ami(_i: int) -> void:
	if _compte: return
	_compte = true; Carnet.d.soirees += 1; Carnet.ecrire(); for x: String in Coffre.verifier(): hud.dire("Débloqué au vestiaire : %s." % x)
func _coupe(r: String) -> void:
	hud.dire(r); if en_jeu: _pause()
	menu.en_partie = false; menu.etat_porte()
func _inviter() -> void:
	_habiller(); if reseau.heberger(): DisplayServer.clipboard_set(Reseau.joli(reseau.code)); hud.dire("Ton code est copié, envoie-le à tes amis." if Reglages.d.direct else "Ton code : %s. Il est copié, envoie-le à tes amis." % Reseau.joli(reseau.code))
var _nom := ""
func _habiller() -> void:
	var n := str(Reglages.d.prenom); var neuf := _signature() != _tenue
	if neuf: _peupler(); Reglages.appliquer(get_viewport(), jeu)
	if neuf or n != _nom: _nom = n; reseau.me_presenter()
func _signature() -> String: return str([Reglages.d.animal, Reglages.d.tenue.get(Reglages.d.animal)])
func _peupler() -> void:
	var e: String = o.get("qui", Reglages.d.animal); var t: Variant = Reglages.d.tenue.get(e); _tenue = _signature(); jeu.peupler(e, t[0] if t != null else null, t[1] if t != null else {}); jeu.joueur.sensible = .0024 * Reglages.d.souris / 5.; jeu.joueur.actif = false
	if menu != null and menu.ouvert: menu.cam.make_current()   # le nouveau personnage arrive avec sa camera : le menu garde la sienne
func _entrer() -> void:
	if en_jeu: return
	_habiller(); if Reglages.d.airplay and Airplay.ici != null: Airplay.ici.montrer(jeu.radios[0])   # deja servi une fois : l'enceinte est tout de suite dans la liste de l'iPhone
	_de = menu.cam.global_transform; _fov = menu.cam.fov; menu.fermer(); menu.en_partie = true; _fondu = 0.; en_jeu = true; hud.actif = true; jeu.joueur.actif = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _pause() -> void:
	_fondu = -1.
	if jeu.mode != null: jeu.mode.quitter()
	en_jeu = false; hud.actif = false; jeu.joueur.actif = false; jeu.invite = ""; jeu.offres = []; menu.ouvrir("porte")
var _carte_t := -9999
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F3: Reglages.d.ips = 0 if Reglages.d.ips else 1; Reglages.ecrire()
	Manette.vu(e); if e is InputEventJoypadButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and en_jeu: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if en_jeu and hud.carte.ouverte: return
	if en_jeu and e.is_action("carte") and jeu.mode == null:   # a la manette, appui bref : la carte ; garde : le mot
		var t := Time.get_ticks_msec(); var manette := e is InputEventJoypadButton
		if e.is_pressed() and not e.is_echo(): _carte_t = t
		if manette and not e.is_pressed() and t - _carte_t < 300 or not manette and e.is_pressed() and not e.is_echo(): _carte_t = -9999; hud.carte.basculer(); get_viewport().set_input_as_handled(); return
	if en_jeu and e.is_action_pressed("pause"): _pause(); get_viewport().set_input_as_handled()
	elif en_jeu and e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and en_jeu and Time.get_ticks_msec() - Navigateur.lance < 7000: get_window().grab_focus.call_deferred(); return   # le navigateur de l'ecran du salon vient de s'ouvrir : on reste dans le jeu
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and en_jeu and not o.has("sans-auto"): _pause()
func _process(dt: float) -> void:
	if _fondu >= 0.:   # la camera quitte la porte et rejoint le personnage, sans coupure
		_fondu += dt / 1.35; var c := jeu.joueur.cam; var k := _fondu * _fondu * (3. - 2. * _fondu)
		if _fondu >= 1.: _fondu = -1.; c.make_current()
		else: menu.cam.global_transform = Transform3D(_de.basis.orthonormalized().slerp(c.global_basis.orthonormalized(), k), _de.origin.lerp(c.global_position, k)); menu.cam.fov = lerpf(_fov, c.fov, k)
func _au_revoir() -> void:   # l'hote ferme : le palmares part chez tout le monde avant que la ligne ne tombe
	if not reseau.heberge or Reseau.seul(): return
	for t in jeu.tables: t.rendre()
	jeu.defis.rembourser(); var l := jeu.defis.palmares()
	if not l.is_empty(): jeu.souvenirs.resultat.rpc(l); await get_tree().create_timer(.6).timeout
