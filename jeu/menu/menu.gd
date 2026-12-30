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
const PAGES := {   # [reglage, nom, valeurs] ; une valeur se tourne, un texte se clique, une saisie s'ecrit
	"image": [["qualite", "Qualité", Reglages.QUALITES], ["plein", "Écran", ["fenêtre", "plein écran"]], ["vsync", "Synchro", ["libre", "écran"]], ["limite", "Images/s", ["sans limite", "30", "60", "90", "120", "144", "165", "240"]], ["champ", "Champ", ["50°", "54°", "58°", "62°", "66°", "70°", "75°", "80°", "90°"]], ["auto", "Auto", ["non", "oui"]], ["ips", "Mesures", ["cachées", "à l'écran"]]],
	"sons": [["son", "Tout", []], ["musique", "Musique", []], ["effets", "Effets", []], ["ambiance", "Dehors", []], ["voix", "Voix", []], ["micro", "Micro", ["coupé", "ouvert", "sur touche"]]],
	"commandes": [["souris", "Souris", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]], ["inverse", "Regard", ["normal", "inversé"]], ["courir_b", "Courir", ["maintenir", "basculer"]], ["accroupi_b", "Baisser", ["maintenir", "basculer"]], ["epaule", "Épaule", ["droite", "gauche"]]],
	"soiree": [["engin", "J'arrive en", ["cabriolet", "routière", "pot de yaourt", "scooter", "side-car", "combi", "tout-terrain", "chopper", "américaine", "sportive", "bolide"]], ["adresse", "Chez les autres, j'habite", ["où il y a de la place", "à la plage", "sur la falaise", "au port", "à l'aérodrome", "au lac", "dans les pins", "dans les sapins"]], ["defis", "Défis", ["jamais", "parfois", "souvent"]], ["tabac", "Tabac", ["non", "oui"]], ["tele", "Écran du salon", ["éteint chez moi", "je regarde"]], ["direct", "En direct", ["non", "oui"]]],
	"confort": [["textes", "Textes", ["petits", "normaux", "grands", "très grands"]], ["noms", "Prénoms", ["cachés", "visibles"]], ["secousse", "Caméra", ["calme", "vivante"]], ["coups", "Coups", ["je reste debout", "je tombe"]], ["ralenti", "Ralenti", ["non", "oui"]], ["eclats", "Lumières", ["calmes", "dansantes"]]],
	"manette": [["stick", "Stick", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]], ["vibre", "Vibre", ["non", "oui"]], ["signes", "Signes", ["auto", "Xbox", "PlayStation", "Nintendo", "neutres"]]]}
const ACTIONS := {"avancer": "avancer", "reculer": "reculer", "à gauche": "gauche", "à droite": "droite", "courir": "courir", "sauter": "sauter", "baisser": "accroupir", "utiliser": "utiliser", "cigarette": "fumer", "cigare": "cigare", "se lever": "tomber", "parler": "parler", "choix 2": "choix2", "choix 3": "choix3", "réactions": "roue", "danser": "danser", "gifler": "gifler", "frapper": "agir", "bousculer": "pousser", "poser l'arme": "ranger", "tricher": "tricher", "accuser": "accuser", "épaule": "epaule", "carte": "carte", "le mot": "aide"}
signal inviter
signal rejoindre(code: String)
signal lacher
var jeu: Jeu; var cam := Camera3D.new(); var porte: Platine; var vest: Platine; var plaques := {}; var titre: Node3D; var vue := ""; var _p := Vector3.ZERO; var _v := Vector3.ZERO; var _f := 34.0; var _t := 0.0; var ouvert := false; var modele: Marcheur = null; var _tourne := .35; var en_partie := false; var _clavier := false; var _vise := -1; var hud: Hud = null
var _saisie := -1; var _ecoute := false; var _bascule := 1.0; var _d_ou: Platine = null

func _init(j: Jeu) -> void:
	jeu = j; add_child(cam); cam.near = .04; cam.far = 2600.; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var bleu := Color("2b2f6b")
	porte = Platine.new([{"texte": "Inviter des amis", "main": "pinceau"}, {"texte": "Rejoindre", "main": "stylo", "encre": Color("16161a")}, {"texte": "Vestiaire", "main": "plume", "encre": bleu}, {"texte": "Réglages", "main": "stylo", "encre": Color("16161a")}, {"texte": "Partir", "main": "feutre", "encre": Color("7a1c1c")}], LAMPE); _mur(porte, -8.50, 1.36)
	titre = Platine.relief("titre", Vector2(.36, .1646), .005, LAMPE, .42, 0.); _mur(titre, -8.50, 1.36 + (porte.haut * .5 + .105) * 1.5); titre.rotation.z = -.012
	var bon := {"texte": "C'est bon", "main": "pinceau"}; var ret := {"texte": "Retour", "main": "feutre", "encre": Color("7a1c1c")}; var prenom := {"nom": "Prénom", "saisie": Reglages.d.prenom, "vide": "ton prénom", "main": "stylo"}
	_plaque("reglages", [{"texte": "Image", "main": "feutre"}, {"texte": "Sons", "main": "stylo", "encre": bleu}, {"texte": "Commandes", "main": "plume", "encre": Color("16161a")}, {"texte": "Manette", "main": "pinceau"}, {"texte": "Confort", "main": "stylo", "encre": Color("7a1c1c")}, {"texte": "Soirée", "main": "feutre", "encre": bleu}, bon.duplicate()])
	for n: String in PAGES:
		var l := []
		for x: Array in PAGES[n]: l.append({"nom": x[1], "valeurs": x[2] if not x[2].is_empty() else range(11).map(func(i: int) -> String: return "coupé" if i == 0 else str(i)), "i": 0})
		if n in ["commandes", "manette"]: l.append({"texte": "Changer les touches" if n == "commandes" else "Changer les boutons", "main": "stylo"})
		if n == "confort": l.push_front(prenom.duplicate())
		l.append(bon.duplicate()); _plaque(n, l)
	_plaque("touches", [{"nom": "Action", "valeurs": ACTIONS.keys(), "i": 0}, {"nom": "Touche", "saisie": "", "vide": "?", "main": "feutre"}, {"texte": "Tout remettre", "main": "stylo"}, bon.duplicate()])
	_plaque("inviter", [prenom.duplicate(), {"nom": "Micro", "valeurs": ["coupé", "ouvert", "sur touche"], "i": 0}, {"texte": "Ouvrir ma porte", "main": "pinceau"}, ret.duplicate()])
	_plaque("rejoindre", [prenom.duplicate(), {"nom": "Code", "saisie": Reglages.d.code, "vide": "huit lettres", "main": "machine"}, {"texte": "Entrer chez lui", "main": "pinceau"}, ret.duplicate()])
	(plaques.rejoindre as Platine).texte(2, "Sonner")
	var couls := COULEURS.keys(); vest = Platine.new([{"nom": "Animal", "valeurs": ANIMAUX.keys(), "i": 0}, {"nom": "Haut", "valeurs": HAUTS.keys(), "i": 0}, {"nom": "Teinte", "valeurs": couls, "i": 0}, {"nom": "Bas", "valeurs": BAS.keys(), "i": 0}, {"nom": "Tête", "valeurs": _tetes().keys(), "i": 0}, {"nom": "Visage", "valeurs": VISAGES.keys(), "i": 0}, {"texte": "Adjugé !", "main": "pinceau"}], Vector3(6.9, 1.9, -9.6), 1.15); add_child(vest); vest.get_child(0).get_node("ombre").visible = false; vest.visible = false; vest.ambiance(.28)
	porte.choisi.connect(_porte); vest.choisi.connect(_vest); _relire(); relire_reglages()
func _plaque(n: String, l: Array) -> void: var p := Platine.new(l, LAMPE); _mur(p, -9.86, 1.435); p.visible = false; plaques[n] = p; p.choisi.connect(_plaque_choisie.bind(n))
static func _tetes() -> Dictionary:
	var t := TETES.duplicate(); for k: String in Coffre.LISTE: t[Coffre.LISTE[k][0]] = k
	return t
func relire_reglages() -> void:
	for n: String in PAGES: for i in PAGES[n].size(): var c: String = PAGES[n][i][0]; plaques[n].mettre(i + int(n == "confort"), Reglages.d[c] - int(c in ["souris", "stick"]))
	plaques.inviter.mettre(1, Reglages.d.micro); _nom_touche()
	for x: Array in [["confort", 0], ["inviter", 0], ["rejoindre", 0]]: plaques[x[0]].saisir(x[1], Reglages.d.prenom, false)
var _sur := 0.
func _nom_touche() -> void: plaques.touches.lignes[1].nom = "Bouton" if Manette.active else "Touche"; plaques.touches.saisir(1, Manette.mot(Jeu.touche(ACTIONS.values()[plaques.touches.lignes[0].i])), false)
func etat_porte() -> void:   # ce que disent les etiquettes depend de la soiree en cours
	var r := Reseau.ici; porte.texte(0, "Reprendre" if en_partie else "Inviter des amis")
	porte.texte(1, ("Copier le code" if Reglages.d.direct else "Code  " + Reseau.joli(r.code)) if r.en_ligne and r.heberge else "Rejoindre" if not r.en_ligne else "Chez " + Reseau.nom(1)); porte.texte(4, "Partir" if not r.en_ligne else "Fermer la soirée" if r.heberge else "Rentrer chez moi")
	if en_partie and not r.en_ligne: porte.texte(1, "Inviter des amis")

func _mur(n: Node3D, x: float, y: float) -> void: n.position = Vector3(x, y, -5.152); n.rotation.y = PI; n.scale = Vector3.ONE * 1.5; add_child(n)
func ouvrir(v: String, saut := false) -> void:
	_finir_saisie(); _ecoute = false; var avant := active(); ouvert = true; vue = v; var a := active(); a.survol = -1; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; if v == "porte": etat_porte()
	var c2: Array = VUES.get(v, VUES.reglages)
	if saut: _p = c2[0]; _v = c2[1]; _f = c2[2]
	else: var c := get_viewport().get_camera_3d(); if c != cam and c != null: _p = c.global_position; _v = _p - c.global_basis.z * 2.; _f = c.fov
	cam.make_current(); vest.visible = v == "vestiaire"
	if plaques.has(v):   # une plaque se retourne sur l'autre ; en venant de la porte elle est deja la
		if avant != a and avant != null and avant in plaques.values(): _d_ou = avant; _bascule = 0.
		else: for n: String in plaques: plaques[n].visible = n == v; plaques[n].rotation.y = PI
	if v == "vestiaire": vest.lignes[4].valeurs = _tetes().keys(); _modele()
	elif modele != null: modele.queue_free(); modele = null
func fermer() -> void: _finir_saisie(); ouvert = false; vest.visible = false; if modele != null: modele.queue_free(); modele = null

func _porte(i: int, _s: int) -> void:
	var r := Reseau.ici; _bruit("bouton")
	match i:
		0:
			if en_partie: entrer.emit()
			else: ouvrir("inviter")
		1:
			if r.en_ligne and r.heberge: DisplayServer.clipboard_set(Reseau.joli(r.code)); hud.dire("Code copié : colle-le à tes amis.")
			elif not r.en_ligne: ouvrir("inviter" if en_partie else "rejoindre")
			elif r.code != "": DisplayServer.clipboard_set(Reseau.joli(r.code)); hud.dire("Code de la soirée copié : tu peux inviter quelqu'un d'autre.")
		2: ouvrir("vestiaire")
		3: ouvrir("reglages")
		4:
			if (r.en_ligne or en_partie) and _sur <= 0.: _sur = 3.5; porte.texte(4, "Sûr ? Oui, partir" if not r.en_ligne else "Sûr ? Tout le monde sort" if r.heberge else "Sûr ? Oui, rentrer"); return
			await get_tree().create_timer(.35).timeout; if r.en_ligne: lacher.emit()
			else: quitter.emit()
func _plaque_choisie(i: int, _s: int, n: String) -> void:
	var a: Platine = plaques[n]; var fin := i == a.lignes.size() - 1; var d := Reglages.d; _finir_saisie(); _bruit("cran" if a.lignes[i].has("valeurs") else "bouton")
	if a.lignes[i].has("saisie") and n != "touches": _saisie = i; a.saisir(i, a.lignes[i].saisie, true); return
	match n:
		"reglages":
			ouvrir("porte" if fin else ["image", "sons", "commandes", "manette", "confort", "soiree"][i]); return
		"touches":
			if i == 0: _nom_touche()
			elif i == 1: _ecoute = true; a.saisir(1, "appuie…", false)
			elif i == 2: d["boutons" if Manette.active else "touches"] = {}; Jeu.touches(); _nom_touche(); Reglages.ecrire()
			else: ouvrir("manette" if Manette.active else "commandes")
			return
		"inviter":
			if i == 1: d.micro = a.lignes[1].i; relire_reglages(); Reglages.ecrire()
			elif i == 2: _bruit("porte"); inviter.emit()
			else: ouvrir("porte")
			return
		"rejoindre":
			if i == 2: _bruit("sonnette"); rejoindre.emit(str(d.code))
			else: ouvrir("porte")
			return
	if fin: ouvrir("reglages"); return
	if n == "commandes" and i == 5 or n == "manette" and i == 3: ouvrir("touches"); return
	var c: String = PAGES[n][i - int(n == "confort")][0]; d[c] = a.lignes[i].i + int(c in ["souris", "stick"]); if c == "qualite": Reglages.allege = 0; d.auto = 0; plaques.image.mettre(5, 0)
	Reglages.appliquer(get_viewport(), jeu); Reglages.ecrire(); plaques.inviter.mettre(1, d.micro)
func _finir_saisie() -> void:
	if _saisie < 0: return
	var a := active(); var l: Dictionary = a.lignes[_saisie]; if l.nom == "Prénom": Reglages.d.prenom = Reseau.propre(l.saisie) if l.saisie.strip_edges() != "" else ""
	else: Reglages.d.code = l.saisie
	a.saisir(_saisie, l.saisie, false); _saisie = -1; Reglages.ecrire(); relire_reglages()
func _taper(e: InputEventKey) -> void:
	var a := active(); var l: Dictionary = a.lignes[_saisie]; var t: String = l.saisie; var code: bool = l.nom == "Code"
	if e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB]: _finir_saisie(); return
	if e.keycode == KEY_BACKSPACE: t = t.left(-1)
	elif e.keycode == KEY_V and e.is_command_or_control_pressed(): t = DisplayServer.clipboard_get() if code else t + DisplayServer.clipboard_get()
	elif e.unicode >= 32: t += char(e.unicode)
	else: return
	if code:
		var x := ""; for c in t.to_upper(): if c in Reseau.LETTRES and x.length() < 8: x += c
		t = Reseau.joli(x) if x.length() == 8 else x
	a.saisir(_saisie, t.left(14)); _bruit("effleure")
func _bruit(n: String) -> void: if jeu.son != null: jeu.son.jouer(n, cam.global_position - cam.global_basis.z * .6, .8)

# ------------------------------------------------------------------ vestiaire
func _cle(t: Dictionary, v: String) -> int: return maxi(t.values().find(v), 0)
func _relire() -> void:   # remet les molettes sur la tenue de l'animal choisi
	var e: String = Reglages.d.animal; var t: Array = Reglages.d.tenue.get(e, Perso.TENUES[e]); var pieces: Array = t[0]; vest.lignes[0].i = ANIMAUX.keys().find(e)
	for x: Array in [[1, HAUTS], [3, BAS], [4, _tetes()], [5, VISAGES]]:
		vest.lignes[x[0]].i = 0
		for p: String in pieces: if x[1].values().has(p): vest.lignes[x[0]].i = _cle(x[1], p)
	vest.lignes[2].i = _cle(COULEURS, t[1].get("haut", ""))
	for i in 6: vest._ecrire(i)
func tenue(voir := false) -> Array:
	var l := vest.lignes; var e: String = l[0].valeurs[l[0].i]; var h: String = HAUTS.values()[l[1].i]; var b: String = BAS.values()[l[3].i]; var p: Array = [h, b]
	if h in ["h_chemise", "h_tshirt"]: p.append("avantbras")
	if b == "b_short": p.append("mollets")
	p.append("pieds" if e == "canard" else "chaussures")
	for x: String in [_tetes().values()[l[4].i], VISAGES.values()[l[5].i]]: if x != "" and (voir or not Coffre.LISTE.has(x) or Coffre.a_moi(x)): p.append(x)
	if e == "ours": p.append("a_chaine")
	var c := {"haut": COULEURS.values()[l[2].i]}; for k: String in Perso.TENUES[e][1]: if k != "haut": c[k] = Perso.TENUES[e][1][k]
	return [p, c]
func _modele(essaye := false) -> void:
	if modele != null: modele.queue_free()
	var e: String = Reglages.d.animal; var t: Array = Reglages.d.tenue.get(e, Perso.TENUES[e]) if not essaye else tenue(true); modele = Marcheur.new(e, t[0], t[1]); modele.set_physics_process(false); add_child(modele); modele.collision_layer = 0; modele.aller(Transform3D(Basis(Vector3.UP, PI + _tourne), Vector3(-5.80, .01, -6.35))); modele.p.qualite(3)
	for m: ShaderMaterial in [modele.p.mc, modele.p.mp]: m.set_shader_parameter("projecteur", Vector3(.62, .40, .24)); m.set_shader_parameter("projecteur_dir", Vector3(.75, .55, -.75))
func _vest(i: int, _s: int) -> void:
	_bruit("bouton" if i == 6 else "cran")
	if i == 6: ouvrir("porte"); return
	if i == 0: Reglages.d.animal = vest.lignes[0].valeurs[vest.lignes[0].i]; _relire()
	else: Reglages.d.tenue[Reglages.d.animal] = tenue()
	var x: String = _tetes().values()[vest.lignes[4].i]; var ferme := i == 4 and Coffre.LISTE.has(x) and not Coffre.a_moi(x)
	if ferme: var c: Array = Coffre.LISTE[x]; hud.dire("%s : à gagner avec %s (%d sur %d)" % [(c[0] as String).capitalize() if not "-" in c[0] else "Haut-de-forme", c[1], mini(Coffre.avance(x), c[3]), c[3]])
	Reglages.ecrire(); _modele(ferme); modele.p.tasse.v += 1.6

# ------------------------------------------------------------------ entrees et camera
func _reculer() -> void:
	if vue != "porte": ouvrir({"touches": "manette" if Manette.active else "commandes", "image": "reglages", "sons": "reglages", "commandes": "reglages", "manette": "reglages", "confort": "reglages", "soiree": "reglages"}.get(vue, "porte"))
	elif en_partie: entrer.emit()
func _pas(h: int, v: int) -> void:   # un cran de croix ou de stick
	var a := active(); _clavier = true
	if v != 0 or a.survol < 0: a.survol = posmod(a.survol + (v if v != 0 else 1), a.lignes.size()); _bruit("cran")
	elif a.lignes[a.survol].has("valeurs"): a.activer(a.survol, h)
	elif modele != null: _tourne += h * .3
var _rep := 0.0; var _choix := 0
func _stick(dt: float) -> void:   # le stick se repete comme une touche qu'on garde
	var v := Input.get_vector("gauche", "droite", "avancer", "reculer") if Manette.active else Vector2.ZERO; _rep -= dt
	if modele != null and absf(Input.get_axis("vue_gauche", "vue_droite")) > .2: _tourne += Input.get_axis("vue_gauche", "vue_droite") * dt * 3.
	if v.length() < .5: _rep = 0.; return
	if _rep > 0.: return
	_rep = .20; if _saisie >= 0: _taper_manette(JOY_BUTTON_DPAD_RIGHT if v.x > .6 else JOY_BUTTON_DPAD_LEFT if v.x < -.6 else JOY_BUTTON_DPAD_UP if v.y < 0. else JOY_BUTTON_DPAD_DOWN); _rep = .16
	elif absf(v.x) > absf(v.y): _pas(int(signf(v.x)), 0)
	else: _pas(0, int(signf(v.y)))
func _taper_manette(b: int) -> void:   # ecrire sans clavier : haut et bas changent la lettre, droite en ajoute une, gauche efface
	var a := active(); var l: Dictionary = a.lignes[_saisie]; var t: String = l.saisie; var code: bool = l.nom == "Code"; var L := Reseau.LETTRES if code else "ABCDEFGHIJKLMNOPQRSTUVWXYZÉÈ -"; t = t.replace("-", "").replace(" ", "") if code else t
	match b:
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
			if t == "": t = L[0]
			else: var i := L.find(t[-1].to_upper()); t = t.left(-1) + L[posmod(i + (1 if b == JOY_BUTTON_DPAD_UP else -1), L.length())]
		JOY_BUTTON_DPAD_RIGHT: if t.length() < (8 if code else 14): t += L[0]
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_X: t = t.left(-1)
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START: l.saisie = Reseau.joli(t) if code and t.length() == 8 else t; _finir_saisie(); return
		_: return
	a.saisir(_saisie, Reseau.joli(t) if code and t.length() == 8 else t if code else t.capitalize()); _bruit("effleure")
func active() -> Platine: return porte if vue == "porte" else vest if vue == "vestiaire" else plaques.get(vue)
func _changer(k: int) -> void:   # si la touche servait deja, les deux actions echangent
	var n: String = ACTIONS.values()[active().lignes[0].i]; var avant := Jeu.code(n); if k == avant: return
	if k >= KEY_0 and k <= KEY_9 or k == KEY_ENTER: hud.dire("Cette touche est déjà prise par les choix aux tables."); return
	for m: String in ACTIONS.values(): if m != n and Jeu.code(m) == k: Reglages.d.touches[m] = avant; hud.dire("Échangé avec « %s »." % ACTIONS.find_key(m)); break
	Reglages.d.touches[n] = k; Jeu.touches(); Reglages.ecrire()
func _unhandled_input(e: InputEvent) -> void:
	if not ouvert: return
	var a := active(); var n := a.lignes.size()
	if _ecoute and e is InputEventKey and e.pressed:
		if e.keycode != KEY_ESCAPE: _changer(e.physical_keycode)
		_ecoute = false; _nom_touche(); _bruit("bouton"); get_viewport().set_input_as_handled(); return
	if _ecoute and e is InputEventMouseButton:
		if not e.pressed: return
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]: _changer(-e.button_index); _ecoute = false; _nom_touche(); _bruit("bouton")
		get_viewport().set_input_as_handled(); return
	if _ecoute and (e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT and e.axis_value > .6):
		var ac: String = ACTIONS.values()[a.lignes[0].i]; var b: int = e.button_index if e is InputEventJoypadButton else 100 + e.axis; if ac in ["avancer", "reculer", "gauche", "droite"]: hud.dire("À la manette, on marche au stick gauche.")
		elif b != JOY_BUTTON_START: Manette.echanger(ac, b); Jeu.touches(); Reglages.ecrire()
		_ecoute = false; _nom_touche(); _bruit("bouton"); get_viewport().set_input_as_handled(); return
	if e is InputEventJoypadButton and e.pressed and _saisie >= 0: _taper_manette(e.button_index); get_viewport().set_input_as_handled(); return
	if e is InputEventJoypadMotion: return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A: if a.survol >= 0: a.activer(a.survol, 1)
			JOY_BUTTON_B, JOY_BUTTON_START: _reculer()
			JOY_BUTTON_DPAD_UP: _pas(0, -1)
			JOY_BUTTON_DPAD_DOWN: _pas(0, 1)
			JOY_BUTTON_DPAD_LEFT: _pas(-1, 0)
			JOY_BUTTON_DPAD_RIGHT: _pas(1, 0)
		get_viewport().set_input_as_handled(); return
	if _saisie >= 0 and e is InputEventKey:
		if e.pressed: _taper(e)
		get_viewport().set_input_as_handled(); return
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
		_reculer()
	else: return
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not ouvert: return
	_t += dt; if _sur > 0.: _sur -= dt; if _sur <= 0.: etat_porte()
	_stick(dt); if Manette.active and active().survol < 0: active().survol = 0; _clavier = true
	var a := active(); if jeu.joueur != null: jeu.joueur.p.visible = en_partie and vue != "vestiaire"
	if _bascule < 1.:   # l'ancienne plaque pivote, la nouvelle arrive par l'autre face
		_bascule = minf(_bascule + dt * 4.4, 1.); var k2 := smoothstep(0., 1., _bascule); var n2 := a if _bascule >= .5 else _d_ou
		for q: Platine in plaques.values(): q.visible = q == n2
		n2.rotation.y = PI + (k2 * PI * .5 / .5 if _bascule < .5 else (k2 - 1.) * PI)
	if a.survol != _vise: _vise = a.survol; if _vise >= 0 and not _clavier: _bruit("effleure")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if a.survol >= 0 else Input.CURSOR_ARROW)
	var c: Array = VUES.get(vue, VUES.reglages); var k := 1. - exp(-dt * 4.2); _p = _p.lerp(c[0], k); _v = _v.lerp(c[1], k); var gros := 1. if vue == "vestiaire" and modele != null and modele.p.espece == "ours" else 0.; _f = lerpf(_f, c[2] + 5.5 * gros, k); _v.y = lerpf(_v.y, c[1].y + .10 * gros, k); var t := get_viewport().get_visible_rect().size; var s := (get_viewport().get_mouse_position() / t - Vector2(.5, .5)).clamp(Vector2(-.5, -.5), Vector2(.5, .5))
	var b := Basis.looking_at(_v - _p); cam.global_transform = Transform3D(b, _p + b * Vector3(s.x * .045 + sin(_t * .31) * .006, -s.y * .03 + sin(_t * .43) * .004, 0)); cam.look_at(_v); cam.fov = _f
	if vue == "vestiaire": vest.global_transform = cam.global_transform * Transform3D(Basis(Vector3.UP, .26) , Vector3(-minf(.50, 1.32 * tan(deg_to_rad(cam.fov) * .5) * t.x / t.y - .15), .0, -1.32)); vest.eclairer(cam.global_transform * Vector3(.35, .75, -.35))
	if modele != null: modele.cap = PI + _tourne; modele.p.regard = cam.global_position + Vector3(s.x * 1.2, -s.y * .6, 0)
