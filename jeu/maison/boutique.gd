class_name Boutique extends Stand
## Le comptoir du night shop : l'article tourne sur le comptoir, le vendeur attend. Vingt pour cent moins cher qu'a la maison, et c'est le seul endroit ou l'on equipe son engin.
const OU := Vector3(-22.6, 1.065, 41.4); const REMISE := .8; const ONGLETS := ["Objets", "Pour l'engin", "Engins", "Au frais"]
var onglet := 0; var ligne := 0; var vendeur: Marcheur; var _article: Node3D = null; var _mat: ShaderMaterial = null; var _t := 0.; var _entree := 0.; var _son := AudioStreamPlayer3D.new(); var _fin := 0.; var _halo: MeshInstance3D
func _init(j: Jeu) -> void: super(j, "Boutique")
func places_max() -> int: return 0
func ou() -> Vector3: return OU
func _ready() -> void: _son.bus = "Dehors"; _son.unit_size = 4.; _son.position = OU; add_child(_son)
func offres(q: Vector3) -> Array:
	var d := Vector2(q.x + 23.4, (q.z - OU.z) * .55).length(); return [d * .5, OU + Vector3(-.1, .25, 0), [["utiliser", "Voir les articles", ouvrir]]] if d < 1.1 and q.x < -22.9 else []
func ouvrir() -> void:
	onglet = 0; ligne = 0; prendre(); var j := jeu.joueur; j.aller(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-23.42, OU.y - 1.06, OU.z + .95))); j.cap = PI / 2; j.lacet = -PI / 2; j.p.vitesse = Vector3.ZERO; _montrer(); if vendeur != null: vendeur.p.gesticuler(1); Son.bruit("clochette", OU, .6)
func quitter() -> void:
	super(); _son.stop(); if _article != null: _article.queue_free(); _article = null
func patienter() -> void: pass
func articles() -> Array: return Catalogue.OBJETS.keys() if onglet == 0 else Catalogue.PRESSE if onglet == 3 else (Catalogue.ENGINS if onglet == 1 else Catalogue.MODELES.keys())
func prix() -> int: return articles()[ligne][3] if onglet == 3 else roundi((Catalogue.OBJETS[articles()[ligne]][1] if onglet == 0 else articles()[ligne][3] if onglet == 1 else Catalogue.MODELES[articles()[ligne]][0]) * REMISE)
func _montrer() -> void:
	if _article != null: _article.queue_free()
	_article = Node3D.new(); add_child(_article); _article.position = OU; _entree = 0.; _son.stop(); _mat = null; _halo = null
	if onglet == 0:
		var k: String = articles()[ligne]; var d: Array = Catalogue.OBJETS[k]; var m := Catalogue.modele(k); var h: float = minf(.62 / float(d[4]), .30 / float(d[3])); m.scale = Vector3.ONE * minf(h, 1.); if d[2] == "mur": m.position.y = .22
		_article.add_child(m); return
	if onglet == 3:
		var g: String = articles()[ligne][0]; var n: int = articles()[ligne][2]; var pas := .088 if g == "oeufs" else .118
		for i in n: var o := Oeufs.modele(g); o.scale *= 1.25; o.position = Vector3((i % (n / 2) - (n / 2 - 1) * .5) * pas, .062, (i / (n / 2) - .5) * pas * 1.05); o.rotation = Vector3(.12 * sin(i * 2.), i * 1.3, .10 * cos(i * 3.)); _article.add_child(o)
		for q: Array in [[Vector3(0, .006, 0), Vector3(n / 2 * pas + .03, .012, pas * 2.1 + .03)], [Vector3(0, .024, pas * 1.05 + .012), Vector3(n / 2 * pas + .03, .048, .006)], [Vector3(0, .024, -pas * 1.05 - .012), Vector3(n / 2 * pas + .03, .048, .006)], [Vector3(n / 2 * pas * .5 + .012, .024, 0), Vector3(.006, .048, pas * 2.1 + .03)], [Vector3(-n / 2 * pas * .5 - .012, .024, 0), Vector3(.006, .048, pas * 2.1 + .03)]]:   # la barquette
			var bx := BoxMesh.new(); bx.size = q[1]; var m := Objets.piece(bx, Objets.matiere("vivant", {"teinte": Color("8a7a66"), "rug": .95})); m.position = q[0]; _article.add_child(m)
		return
	var x: Array = articles()[ligne] if onglet == 1 else ["peinture", 0]; var gg: String = jeu.garage.engins[0].genre if onglet == 1 else articles()[ligne]; var c: Dictionary = Vehicule.maille(gg); _mat = Objets.matiere("vehicule", {}).duplicate(); var m := Node3D.new(); m.scale = Vector3.ONE * clampf(.30 / (Vehicule.TYPES[gg].demi as Vector3).z, .10, .30); _article.add_child(m)
	m.add_child(Objets.piece(c.m.caisse, _mat)); if c.m.has("vitre"): m.add_child(Objets.piece(c.m.vitre, Objets.matiere("vitre")))
	for q: Array in c.roues: var w := Objets.piece(c.m[str(q[4]) if q.size() > 4 else "roue"], _mat); w.position = Vector3(q[0], q[1], q[2]); m.add_child(w)
	if c.m.has("fourche"): var f := Objets.piece(c.m.fourche, _mat); f.position = Vehicule.V(c.fourche); m.add_child(f)
	if c.m.has("volant"): var f := Objets.piece(c.m.volant, _mat); f.position = Vehicule.V(c.volant); f.rotation.x = c.get("incl", .42); m.add_child(f)
	Vehicule.peindre(_mat, int(x[1]) if onglet == 1 and x[0] == "peinture" else ligne % 8 if onglet == 2 else jeu.garage.engins[0].peinture); _mat.set_shader_parameter("feux", .8)
	if x[0] == "neon": _halo = Vehicule.halo_neon(); m.add_child(_halo); _halo.position.y = .02; (_halo.material_override as ShaderMaterial).set_shader_parameter("teinte", Color(x[1]))
	if x[0] == "klaxon": _son.stream = Son.flux("klaxon_" + str(x[1])); _son.play(); _fin = minf(_son.stream.get_length() * 1.0, 2.2) if _son.stream != null else 0.
func jouer(dt: float) -> void:
	_t += dt; _entree = minf(_entree + dt * 3.2, 1.); _fin -= dt; if _fin < 0. and _son.playing: _son.stop()
	var c := jeu.joueur.cam; var u := 1. - exp(-dt * 7.); c.global_position = c.global_position.lerp(OU + Vector3(-1.62, .56, -.30), u); c.global_basis = c.global_basis.slerp(Basis.looking_at(Vector3(1., -.20, .06)), u).orthonormalized(); c.fov = lerpf(c.fov, 50., u)
	if _article != null: _article.rotation.y = -PI / 2 + _t * .7; _article.scale = Vector3.ONE * (1. + pow(1. - _entree, 2.) * -.6); _article.position.y = OU.y + sin(_entree * PI) * .05
	var ch := int(Input.is_action_just_pressed("reculer") or Input.is_action_just_pressed("zoom_moins")) - int(Input.is_action_just_pressed("avancer") or Input.is_action_just_pressed("zoom_plus")); var co := int(Input.is_action_just_pressed("droite")) - int(Input.is_action_just_pressed("gauche"))
	if co != 0: onglet = posmod(onglet + co, 4); ligne = 0; Son.bruit("carte_glisse", OU, .5); _montrer()
	elif ch != 0: ligne = posmod(ligne + ch, articles().size()); Son.bruit("carte", OU, .4); _montrer()
	if Input.is_action_just_pressed("utiliser"): acheter()
	elif Input.is_action_just_pressed("tomber"): quitter()
func acheter() -> void:
	if onglet == 0: if Catalogue.payer(prix()): Catalogue.ajouter(articles()[ligne], 1); _merci(); Reseau.ici.dit.emit("Emballé. Tu le poseras depuis le tableau, à côté de la porte.")
	if onglet == 0: return
	if onglet == 3:
		var f: Array = articles()[ligne]; if Catalogue.payer(prix()): Oeufs.ajouter(f[0], f[2]); _merci(); Reseau.ici.dit.emit("%s pour les sortir ou les ranger, %s pour les lancer." % [Jeu.touche("ranger"), Jeu.touche("agir")])
		return
	if onglet == 2:
		var g: String = articles()[ligne]; if Catalogue.a_moi(g) or not Catalogue.payer(prix()): return
		Carnet.d.achats.append("modele:" + g); Carnet.ecrire(); _merci(); Reseau.ici.dit.emit("Livré. Près d'un engin garé devant chez toi : « Changer d'engin »."); return
	var x: Array = articles()[ligne]; var k := Catalogue.cle(x)
	if not Catalogue.possede(k):
		if not Catalogue.payer(prix()): return
		Carnet.d.achats.append(k); _merci()
	if x[0] == "peinture": Carnet.ecrire(); Reseau.ici.dit.emit("Approche-toi d'un engin vide et choisis « Changer la peinture »."); return
	Carnet.d[x[0]] = "" if Carnet.d[x[0]] == str(x[1]) else str(x[1]); Carnet.ecrire(); jeu.garage.m_equiper(); Son.bruit("bouton", OU, .7)
func _merci() -> void: if vendeur != null: vendeur.p.gesticuler([10, 2, 1].pick_random()); Son.bruit("voix_canard", vendeur.global_position + Vector3.UP, .5)
func panneau() -> Dictionary:
	if not actif: return {}
	var l := []; for i in articles().size():
		if onglet == 0: var k: String = articles()[i]; var n := Catalogue.stock(k); l.append([Catalogue.OBJETS[k][0], Hud._nombre(roundi(Catalogue.OBJETS[k][1] * REMISE)) + (" (tu en as %d)" % n if n > 0 else ""), i == ligne])
		elif onglet == 3: var f: Array = articles()[i]; var n := Oeufs.stock(f[0]); l.append([f[1], str(f[3]) + (" (tu en as %d)" % n if n > 0 else ""), i == ligne])
		elif onglet == 2: var g: String = articles()[i]; l.append([Vehicule.TYPES[g].nom, "à toi" if Catalogue.a_moi(g) else Hud._nombre(roundi(Catalogue.MODELES[g][0] * REMISE)), i == ligne])
		else: var x: Array = articles()[i]; var a := Catalogue.possede(Catalogue.cle(x)); l.append([x[2], ("monté" if str(Carnet.d.get(x[0], "")) == str(x[1]) else "à toi") if a else Hud._nombre(roundi(x[3] * REMISE)), i == ligne])
	var v := "Acheter"; if onglet == 1: var x: Array = articles()[ligne]; if Catalogue.possede(Catalogue.cle(x)): v = "À toi" if x[0] == "peinture" else "Démonter" if str(Carnet.d.get(x[0], "")) == str(x[1]) else "Monter"
	if onglet == 2 and Catalogue.a_moi(articles()[ligne]): v = "À toi"
	return {"titre": ONGLETS[onglet], "lignes": l, "txt": "", "bas": Catalogue.OBJETS[articles()[ligne]][5] if onglet == 0 else articles()[ligne][4] if onglet in [1, 3] else Catalogue.MODELES[articles()[ligne]][1], "touches": [[Jeu.paire("avancer", "reculer"), "Choisir"], [Jeu.paire("gauche", "droite"), ONGLETS[(onglet + 1) % 4]], [Jeu.touche("utiliser"), v]], "bourse": true, "sortir": "Bonne soirée"}
func _process(_dt: float) -> void:   # le vendeur n'existe que quand on est dans le coin
	var c := get_viewport().get_camera_3d(); if c == null: return
	var pres := c.global_position.distance_to(OU) < 26.
	if vendeur == null:   # cree pendant le chargement, puis seulement montre ou cache
		vendeur = Marcheur.new("canard", ["h_hoodie", "b_jean", "pieds", "x_visiere"], {}); add_child(vendeur); vendeur.collision_layer = 0; vendeur.remove_from_group("gens"); vendeur.aller(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-21.55, .02, OU.z + .28)))
	if vendeur.visible != pres: vendeur.visible = pres; vendeur.process_mode = Node.PROCESS_MODE_INHERIT if pres else Node.PROCESS_MODE_DISABLED
	if pres: var j := jeu.joueur; vendeur.p.regard = j.p.levres() if j != null and j.global_position.distance_to(OU) < 7. else vendeur.global_position + Vector3(-3., 1. + .3 * sin(Time.get_ticks_msec() * .0004), 2. * sin(Time.get_ticks_msec() * .0003))
