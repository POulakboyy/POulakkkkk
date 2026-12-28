class_name Menu extends Node3D
## Le menu est un lieu : la facade, le soir, face au parlophone. Rien ne flotte devant l'image.
signal entrer
signal quitter
const LAMPE := Vector3(-9.2, 2.05, -5.45)
const COULEURS := {"vert mousse": "56663a", "bordeaux": "7a2330", "pétrole": "1f5f6b", "ocre": "d9952f", "brique": "b03a30", "marine": "22335a", "crème": "e4d9bf", "anthracite": "33343a", "lilas": "84729c"}
const ANIMAUX := {"ours": "ours", "chat": "chat", "lapin": "lapin", "cochon": "cochon", "canard": "canard"}
const HAUTS := {"sweat": "h_hoodie", "teddy": "h_veste", "chemise": "h_chemise", "t-shirt": "h_tshirt"}
const BAS := {"jean": "b_jean", "short": "b_short"}
const TETES := {"rien": "", "casquette": "c_casquette", "feutre": "c_feutre", "bonnet": "c_bonnet"}
const VISAGES := {"rien": "", "rondes": "l_rondes", "soleil": "l_soleil", "moustache": "m_guidon"}
const VUES := {"porte": [Vector3(-9.02, 1.52, -6.72), Vector3(-7.92, 1.46, -5.1), 43.], "reglages": [Vector3(-9.55, 1.44, -6.50), Vector3(-9.78, 1.435, -5.1), 37.], "vestiaire": [Vector3(-6.35, 1.02, -10.3), Vector3(-6.10, .86, -5.6), 31.]}
var jeu: Jeu; var cam := Camera3D.new(); var porte: Platine; var regl: Platine; var vest: Platine; var titre: Node3D; var vue := ""; var _p := Vector3.ZERO; var _v := Vector3.ZERO; var _f := 34.0; var _t := 0.0; var ouvert := false; var modele: Marcheur = null; var _tourne := .35; var en_partie := false; var _clavier := false; var _vise := -1

func _init(j: Jeu) -> void:
	jeu = j; add_child(cam); cam.near = .04; cam.far = 900.; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	porte = Platine.new([{"texte": "Entrer", "main": "pinceau"}, {"texte": "Vestiaire", "main": "plume", "encre": Color("2b2f6b")}, {"texte": "Réglages", "main": "stylo", "encre": Color("16161a")}, {"texte": "Partir", "main": "feutre", "encre": Color("7a1c1c")}], LAMPE); _mur(porte, -8.50, 1.36)
	titre = Platine.relief("titre", Vector2(.36, .1646), .005, LAMPE, .42, 0.); _mur(titre, -8.50, 1.36 + (porte.haut * .5 + .105) * 1.5); titre.rotation.z = -.012
	var d := Reglages.d; var dix: Array = range(11).map(func(i: int) -> String: return "coupé" if i == 0 else str(i))
	regl = Platine.new([{"nom": "Image", "valeurs": Reglages.QUALITES, "i": d.qualite}, {"nom": "Son", "valeurs": dix, "i": d.son}, {"nom": "Musique", "valeurs": dix, "i": d.musique}, {"nom": "Souris", "valeurs": range(1, 11).map(func(i: int) -> String: return str(i)), "i": d.souris - 1}, {"nom": "Écran", "valeurs": ["fenêtre", "plein écran"], "i": d.plein}, {"texte": "C'est bon", "main": "pinceau"}], LAMPE); _mur(regl, -9.86, 1.435)
	var couls := COULEURS.keys(); vest = Platine.new([{"nom": "Animal", "valeurs": ANIMAUX.keys(), "i": 0}, {"nom": "Haut", "valeurs": HAUTS.keys(), "i": 0}, {"nom": "Teinte", "valeurs": couls, "i": 0}, {"nom": "Bas", "valeurs": BAS.keys(), "i": 0}, {"nom": "Tête", "valeurs": TETES.keys(), "i": 0}, {"nom": "Visage", "valeurs": VISAGES.keys(), "i": 0}, {"texte": "Adjugé !", "main": "pinceau"}], Vector3(6.9, 1.9, -9.6), 1.15); add_child(vest); vest.get_child(0).get_node("ombre").visible = false; vest.visible = false; vest.ambiance(.28)
	porte.choisi.connect(_porte); regl.choisi.connect(_regl); vest.choisi.connect(_vest); _relire()

func _mur(n: Node3D, x: float, y: float) -> void: n.position = Vector3(x, y, -5.152); n.rotation.y = PI; n.scale = Vector3.ONE * 1.5; add_child(n)
func ouvrir(v: String, saut := false) -> void:
	ouvert = true; vue = v; porte.survol = -1; regl.survol = -1; vest.survol = -1; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if saut: _p = VUES[v][0]; _v = VUES[v][1]; _f = VUES[v][2]
	else: var c := get_viewport().get_camera_3d(); if c != cam and c != null: _p = c.global_position; _v = _p - c.global_basis.z * 2.; _f = c.fov
	cam.make_current(); vest.visible = v == "vestiaire"
	if v == "vestiaire": _modele()
	elif modele != null: modele.queue_free(); modele = null
func fermer() -> void: ouvert = false; vest.visible = false; if modele != null: modele.queue_free(); modele = null

func _porte(i: int, _s: int) -> void:
	_bruit("sonnette" if i == 0 else "bouton")
	match i:
		0: await get_tree().create_timer(.45).timeout; entrer.emit()
		1: ouvrir("vestiaire")
		2: ouvrir("reglages")
		3: await get_tree().create_timer(.35).timeout; quitter.emit()
func _regl(i: int, _s: int) -> void:
	var d := Reglages.d; _bruit("bouton" if i == 5 else "cran")
	match i:
		0: d.qualite = regl.lignes[0].i; d.auto = 0
		1: d.son = regl.lignes[1].i
		2: d.musique = regl.lignes[2].i
		3: d.souris = regl.lignes[3].i + 1
		4: d.plein = regl.lignes[4].i
		5: ouvrir("porte")
	Reglages.appliquer(get_viewport(), jeu); Reglages.ecrire()
	if jeu.joueur != null: jeu.joueur.sensible = .0024 * d.souris / 5.
func _bruit(n: String) -> void: if jeu.son != null: jeu.son.jouer(n, cam.global_position - cam.global_basis.z * .6, .8)

# ------------------------------------------------------------------ vestiaire
func _cle(t: Dictionary, v: String) -> int: return maxi(t.values().find(v), 0)
func _relire() -> void:   # remet les molettes sur la tenue de l'animal choisi
	var e: String = Reglages.d.animal; var t: Array = Reglages.d.tenue.get(e, Perso.TENUES[e]); var pieces: Array = t[0]; vest.lignes[0].i = ANIMAUX.keys().find(e)
	for x: Array in [[1, HAUTS], [3, BAS], [4, TETES], [5, VISAGES]]:
		vest.lignes[x[0]].i = 0
		for p: String in pieces: if x[1].values().has(p): vest.lignes[x[0]].i = _cle(x[1], p)
	vest.lignes[2].i = _cle(COULEURS, t[1].get("haut", ""))
	for i in 6: vest._ecrire(i)
func tenue() -> Array:
	var l := vest.lignes; var e: String = l[0].valeurs[l[0].i]; var h: String = HAUTS.values()[l[1].i]; var b: String = BAS.values()[l[3].i]; var p: Array = [h, b]
	if h in ["h_chemise", "h_tshirt"]: p.append("avantbras")
	if b == "b_short": p.append("mollets")
	p.append("pieds" if e == "canard" else "chaussures")
	for x: String in [TETES.values()[l[4].i], VISAGES.values()[l[5].i]]: if x != "": p.append(x)
	if e == "ours": p.append("a_chaine")
	var c := {"haut": COULEURS.values()[l[2].i]}; for k: String in Perso.TENUES[e][1]: if k != "haut": c[k] = Perso.TENUES[e][1][k]
	return [p, c]
func _modele() -> void:
	if modele != null: modele.queue_free()
	var e: String = Reglages.d.animal; var t: Array = Reglages.d.tenue.get(e, Perso.TENUES[e]); modele = Marcheur.new(e, t[0], t[1]); modele.set_physics_process(false); add_child(modele); modele.collision_layer = 0; modele.aller(Transform3D(Basis(Vector3.UP, PI + _tourne), Vector3(-5.80, .01, -6.35))); modele.p.qualite(3)
	for m: ShaderMaterial in [modele.p.mc, modele.p.mp]: m.set_shader_parameter("projecteur", Vector3(.62, .40, .24)); m.set_shader_parameter("projecteur_dir", Vector3(.75, .55, -.75))
func _vest(i: int, _s: int) -> void:
	_bruit("bouton" if i == 6 else "cran")
	if i == 6: ouvrir("porte"); return
	if i == 0: Reglages.d.animal = vest.lignes[0].valeurs[vest.lignes[0].i]; _relire()
	else: Reglages.d.tenue[Reglages.d.animal] = tenue()
	Reglages.ecrire(); _modele(); modele.p.tasse.v += 1.6

# ------------------------------------------------------------------ entrees et camera
func active() -> Platine: return {"porte": porte, "reglages": regl, "vestiaire": vest}.get(vue)
func _unhandled_input(e: InputEvent) -> void:
	if not ouvert: return
	var a := active(); var n := a.lignes.size()
	if e is InputEventMouseMotion:
		_clavier = false; a.survol = a.sous(cam, e.position)
		if modele != null and e.button_mask & MOUSE_BUTTON_MASK_LEFT and a.survol < 0: _tourne += e.relative.x * .011
	elif e is InputEventMouseButton and e.pressed and a.survol >= 0:
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP]: a.activer(a.survol, 1)
		elif e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN] and a.lignes[a.survol].has("valeurs"): a.activer(a.survol, -1)
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"): _clavier = true; a.survol = posmod(a.survol + (1 if e.is_action_pressed("ui_down") else -1), n); _bruit("cran")
	elif e.is_action_pressed("ui_accept"): a.activer(a.survol, 1)
	elif (e.is_action_pressed("ui_right") or e.is_action_pressed("ui_left")) and a.survol >= 0 and a.lignes[a.survol].has("valeurs"): a.activer(a.survol, 1 if e.is_action_pressed("ui_right") else -1)
	elif e.is_action_pressed("ui_cancel"):
		if vue != "porte": ouvrir("porte")
		elif en_partie: entrer.emit()
	else: return
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not ouvert: return
	_t += dt; var a := active(); if jeu.joueur != null: jeu.joueur.p.visible = en_partie and vue != "vestiaire"
	if a.survol != _vise: _vise = a.survol; if _vise >= 0 and not _clavier: _bruit("effleure")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if a.survol >= 0 else Input.CURSOR_ARROW)
	var c: Array = VUES[vue]; var k := 1. - exp(-dt * 4.2); _p = _p.lerp(c[0], k); _v = _v.lerp(c[1], k); var gros := 1. if vue == "vestiaire" and modele != null and modele.p.espece == "ours" else 0.; _f = lerpf(_f, c[2] + 5.5 * gros, k); _v.y = lerpf(_v.y, c[1].y + .10 * gros, k); var t := get_viewport().get_visible_rect().size; var s := (get_viewport().get_mouse_position() / t - Vector2(.5, .5)).clamp(Vector2(-.5, -.5), Vector2(.5, .5))
	var b := Basis.looking_at(_v - _p); cam.global_transform = Transform3D(b, _p + b * Vector3(s.x * .045 + sin(_t * .31) * .006, -s.y * .03 + sin(_t * .43) * .004, 0)); cam.look_at(_v); cam.fov = _f
	if vue == "vestiaire": vest.global_transform = cam.global_transform * Transform3D(Basis(Vector3.UP, .26) , Vector3(-.50, .0, -1.32)); vest.eclairer(cam.global_transform * Vector3(.35, .75, -.35))
	if modele != null: modele.cap = PI + _tourne; modele.p.regard = cam.global_position + Vector3(s.x * 1.2, -s.y * .6, 0)
