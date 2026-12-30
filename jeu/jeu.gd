class_name Jeu extends Node3D
## La soiree : assemble la villa, l'eau, les potes, les objets, et ce qu'on peut y faire.
const POTES := {"ours": {"role": "bar", "ou": Vector3(-6.55, 0, .9), "cap": PI / 2}, "cochon": {"role": "canape", "siege": 8, "fume": "cigare"}, "chat": {"role": "poker", "siege": 1, "fume": "cigarette", "verre": true}, "lapin": {"role": "balade", "ou": Vector3(-1.6, 0, 1.2), "cap": 2.4, "chemin": [Vector3(-2.3, 0, 3.7), Vector3(-1.2, 0, 3.6), Vector3(2.6, 0, -4.4), Vector3(3.2, 0, -.6), Vector3(-2.6, 0, .4)]}, "canard": {"role": "nage", "ou": Vector3(2.4, -.4, -11.2), "cap": 0., "chemin": [Vector3(3.6, 0, -10.2), Vector3(3.4, 0, -12.6), Vector3(-1., 0, -12.8), Vector3(-3.4, 0, -11.6), Vector3(-.6, 0, -10.1)]}}
var decor: Decor; var eau: Eau; var fumee: Fumee; var billard: Billard; var joueur: Joueur; var mains: Mains; var boule: Boule; var potes: Array[Pote] = []; var gens: Array[Marcheur] = []; var sieges: Array[Transform3D] = []; var ballons: Array[RigidBody3D] = []; var queue: Node3D
var quartier: Quartier; var garage: Garage; var trafic: Trafic; var course: Course; var canards: Canards; var friterie: Friterie; var artifice: Artifice; var voyage: Voyage; var guide: Guide; var invites := {}; var tables: Array[Table] = []; var stands: Array[Stand] = []; var radios: Array[Radio] = []; var mode: Stand = null; var maison: Maison; var a_table: Table = null; var souris := Vector2.ZERO; var porte := 0; var armes: Armes; var defis: Defis; var souvenirs: Souvenirs; var triche: Triche; var figures: Figures; var acrobaties: Acrobaties; var livraison: Livraison; var oeufs: Oeufs; var rallye: Rallye; var tele: Tele
var invite := ""; var invite_ou := Vector3.INF; var tir := 0.0; var au_billard := false; var angle := 0.0; var recharge := 0.0; var son: Node = null; var ligne: MeshInstance3D; var _sillage := 0.0; var ombre_max := 24

static func touches() -> void:
	var T := {"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A, KEY_LEFT], "droite": [KEY_D, KEY_RIGHT], "courir": [KEY_SHIFT], "sauter": [KEY_SPACE], "accroupir": [KEY_CTRL], "utiliser": [KEY_E], "fumer": [KEY_F], "cigare": [KEY_G], "tomber": [KEY_X], "choix1": [KEY_E], "choix2": [KEY_R], "choix3": [KEY_T], "gifler": [KEY_C], "ranger": [KEY_B], "parler": [KEY_V], "roue": [KEY_Q], "danser": [KEY_H], "tricher": [KEY_Z], "accuser": [KEY_J], "epaule": [KEY_O], "g1": [KEY_1, KEY_KP_1], "g2": [KEY_2, KEY_KP_2], "g3": [KEY_3, KEY_KP_3], "g4": [KEY_4, KEY_KP_4], "g5": [KEY_5, KEY_KP_5], "n1": [KEY_1, KEY_KP_1], "n2": [KEY_2, KEY_KP_2], "n3": [KEY_3, KEY_KP_3], "n4": [KEY_4, KEY_KP_4], "n5": [KEY_5, KEY_KP_5], "carte": [KEY_M], "pause": [KEY_ESCAPE], "aide": [KEY_TAB]}; var S := {"agir": MOUSE_BUTTON_LEFT, "pousser": MOUSE_BUTTON_RIGHT, "zoom_plus": MOUSE_BUTTON_WHEEL_UP, "zoom_moins": MOUSE_BUTTON_WHEEL_DOWN}
	for n: String in T.keys() + Manette.AXES.keys() + S.keys():
		if not InputMap.has_action(n): InputMap.add_action(n, .2)
		InputMap.action_erase_events(n)
	for n: String in Reglages.d.touches: if T.has(n): T[n] = [int(Reglages.d.touches[n])] + (T[n].slice(1) if n in ["avancer", "reculer", "gauche", "droite"] else [])   # les fleches marchent toujours
	T.choix1 = T.utiliser
	for n: String in T:
		for k: int in T[n]: _lier(n, k)
	for n: String in S: _lier(n, int(Reglages.d.touches.get(n, -S[n])))
	Manette.brancher()

static func _lier(n: String, k: int) -> void:   # une touche du clavier ; en negatif, un bouton de la souris
	if k < 0: var m := InputEventMouseButton.new(); m.button_index = -k as MouseButton; InputMap.action_add_event(n, m)
	else: var e := InputEventKey.new(); e.physical_keycode = k as Key; InputMap.action_add_event(n, e)
static func code(n: String) -> int:   # ce qui est branche la, dans la meme ecriture
	for e in InputMap.action_get_events(n):
		if e is InputEventKey: return e.physical_keycode
		if e is InputEventMouseButton: return -e.button_index
	return 0
static func paire(a: String, b: String) -> String: return Manette.signe(a) if Manette.active else touche(a) + " " + touche(b)
static func touche(n: String) -> String:   # le nom de la touche telle qu'elle est ecrite sur ce clavier, ou le signe de la manette
	if Manette.active: return Manette.signe(n)
	for e in InputMap.action_get_events(n):
		if e is InputEventMouseButton: return {1: "clic", 2: "clic droit", 3: "molette"}.get(e.button_index, "souris %d" % e.button_index)
		if e is InputEventKey: var k: int = DisplayServer.keyboard_get_keycode_from_physical(e.physical_keycode) if DisplayServer.get_name() != "headless" else e.physical_keycode; var t := OS.get_keycode_string(k if k != 0 else e.physical_keycode); return {"Shift": "Maj", "Space": "Espace", "Escape": "Échap", "Up": "Haut", "Down": "Bas", "Left": "Gauche", "Right": "Droite", "Enter": "Entrée", "Ampersand": "1", "Eacute": "2", "QuoteDbl": "3", "Apostrophe": "4", "ParenLeft": "5", "Minus": "6", "Egrave": "7", "Underscore": "8", "Ccedilla": "9", "Agrave": "0", "ParenRight": ")", "Equal": "=", "Comma": ",", "Semicolon": ";", "Colon": ":", "Exclam": "!", "Asterisk": "*", "Dollar": "$", "Ugrave": "ù", "Less": "<", "Ctrl": "Ctrl", "Alt": "Alt", "BackSpace": "Retour", "Backspace": "Retour", "Delete": "Suppr", "Insert": "Inser", "Home": "Début", "End": "Fin", "PageUp": "Page haut", "PageDown": "Page bas", "CapsLock": "Verr. maj", "Kp 1": "Pavé 1", "Kp 2": "Pavé 2", "Kp 3": "Pavé 3"}.get(t, t)
	return "?"
func _siege(x: float, y: float, h: float, cap: float) -> void: sieges.append(Transform3D(Basis(Vector3.UP, cap), Vector3(x, h, -y)))

static var ici: Jeu = null
func _init() -> void: name = "Jeu"; ici = self
func monter_doucement(dire: Callable) -> void:   # la meme chose en laissant respirer l'ecran de chargement
	decor = Decor.new(); add_child(decor); dire.call(.6); await get_tree().process_frame; monter(); decor.monde._graphe(); dire.call(1.); await get_tree().process_frame
func monter() -> void:   # le lourd, une seule fois
	if decor == null: decor = Decor.new(); add_child(decor)
	_tableaux(); eau = Eau.new(decor); add_child(eau); fumee = Fumee.new(); add_child(fumee); billard = Billard.new(decor.infos.billard); add_child(billard)
	for s: Array in decor.infos.seats: _siege(s[0] + cos(s[2]) * .02, s[1] + sin(s[2]) * .02, .49, float(s[2]) + PI / 2)   # chaises de poker
	_siege(6.82, 2.85, .47, -PI / 2); _siege(6.82, 2.2, .47, -PI / 2); _siege(6.82, 1.55, .47, -PI / 2) 
	for y: float in [-3.3, -2.3, -1.2, -.1, .9]: _siege(-4.55, y, .77, -PI / 2)
	for q: Vector2 in [Vector2(6.70, 2.53), Vector2(6.03, 1.91), Vector2(4.57, 1.91), Vector2(3.90, 2.53)]: _siege(q.x, -q.y, .77, atan2(5.3 - q.x, 3.1 - q.y))   # tabourets du blackjack
	tables.append(Table.new(self, "Poker", Vector3(1., .764, 1.7), Vector2(.98, .56), [0, 1, 2, 3, 4, 5], ["Le Seau", "Dés menteurs", "Poker"])); tables.append(Table.new(self, "Blackjack", Vector3(5.3, .864, 3.1), Vector2(.96, .82), [14, 15, 16, 17], ["Blackjack"], true))
	for t in tables: add_child(t)
	stands.assign([Billard8.new(self, billard), Flechettes.new(self), Pong.new(self), Petard.new(self), Bar.new(self), Maison.new(self), Boutique.new(self), Course.new(self), Petanque.new(self), Tele.new(self)]); tele = stands[9]; maison = stands[5]; course = stands[7]; boule = Boule.new(self); add_child(boule); radios.assign([Radio.new(self, "Jukebox", Vector3(-7.6, 1.5, 3.2), false), Radio.new(self, "Enceinte", Vector3(-6.1, .0, -7.9), true)])
	add_child(Airplay.new())
	for s: Node in stands + radios: add_child(s)
	armes = Armes.new(self); add_child(armes); triche = Triche.new(self); add_child(triche); defis = Defis.new(self); add_child(defis); add_child(Personnel.new(self)); souvenirs = Souvenirs.new(self); add_child(souvenirs)
	queue = Objets.queue(); add_child(queue); queue.visible = false; ligne = Objets.piece(BoxMesh.new(), Objets.matiere("vivant", {"teinte": Color("fff6df"), "emission": .8})); ligne.visible = false; add_child(ligne)
	for d: Array in [[Vector3(-3.4, .3, -7.2), .21, .16, true], [Vector3(4.6, .3, -6.6), .125, .43, false], [Vector3(-1.5, .1, -11.6), .21, .16, true]]: var b := Objets.ballon(d[1], d[2], d[3]); b.position = d[0]; add_child(b); ballons.append(b); b.body_entered.connect(func(_x: Node) -> void: if son != null and b.linear_velocity.length() > 1.: son.jouer("ballon", b.global_position, clampf(b.linear_velocity.length() / 6., .1, 1.))); b.contact_monitor = true; b.max_contacts_reported = 2
	quartier = Quartier.new(self); add_child(quartier); garage = Garage.new(self); add_child(garage); canards = Canards.new(self); add_child(canards); friterie = Friterie.new(self); add_child(friterie); artifice = Artifice.new(self); add_child(artifice); trafic = Trafic.new(self); add_child(trafic); voyage = Voyage.new(self); add_child(voyage); guide = Guide.new(self); decor.monde.add_child(guide); figures = Figures.new(self); add_child(figures); acrobaties = Acrobaties.new(self); decor.monde.add_child(acrobaties); livraison = Livraison.new(self); add_child(livraison); oeufs = Oeufs.new(self); add_child(oeufs); rallye = Rallye.new(self); add_child(rallye)
	var ls := CylinderMesh.new(); ls.top_radius = 1.; ls.bottom_radius = 1.; ls.height = .006; ls.radial_segments = 96; var li := Objets.piece(ls, Objets.matiere("vivant", {"teinte": Color("2b160d"), "rug": .8})); li.position = Vector3(1., .7595, 1.7); li.scale = Vector3(1.365, 1., .745); add_child(li)   # sous le bourrelet du poker : un lisere continu, jamais de jour
	_ardoise(); eau.actif = true; billard.choc.connect(func(o: Vector3, f: float) -> void: if son != null and f > .02: son.jouer("bille", o, f))

func _tableaux() -> void:   # aux murs du salon : les habitues, et le plongeon de l'annee derniere
	for t: Array in [["portrait_ours", Vector3(7.980, 2.385, 1.35), Vector2(.522, .776), Vector4(.079, .02, .842, 1.)], ["portrait_chat", Vector3(7.980, 2.385, .55), Vector2(.522, .776), Vector4(.079, .02, .842, 1.)], ["plongeon", Vector3(7.970, 2.47, -2.2), Vector2(1.180, .692), Vector4(.0, .02, .96, .98)]]:
		if not ResourceLoader.exists("res://menu/ecrans/%s.jpg" % t[0]): continue
		var q := QuadMesh.new(); q.size = t[2]; var m := Objets.matiere("vivant", {}).duplicate() as ShaderMaterial; m.shader = load("res://decor/tableau.gdshader"); m.set_shader_parameter("image", load("res://menu/ecrans/%s.jpg" % t[0])); var c: Vector4 = t[3]; m.set_shader_parameter("cadre", Vector4(c.x, c.y * .5, c.z, minf(c.w, .98))); var o := Objets.piece(q, m); o.position = t[1]; o.rotation.y = -PI / 2; add_child(o)

func _ardoise() -> void:   # la carte, a la craie, sur le mur du bar
	var o := Vector3(-7.985, 1.80, -2.35); var bois := Objets.matiere("vivant", {"teinte": Color("5a3218"), "rug": .45})
	for x: Array in [[Vector3(.03, .05, 1.36), Vector3(0, .475, 0)], [Vector3(.03, .05, 1.36), Vector3(0, -.475, 0)], [Vector3(.03, .90, .05), Vector3(0, 0, .655)], [Vector3(.03, .90, .05), Vector3(0, 0, -.655)], [Vector3(.05, .012, .40), Vector3(.02, -.505, .3)]]: var b := BoxMesh.new(); b.size = x[0]; var f := Objets.piece(b, bois); f.position = o + x[1]; add_child(f)
	var t: Texture2D = await souvenirs._dessin(Vector2i(1260, 900), _craie); var q := QuadMesh.new(); q.size = Vector2(1.26, .90); var m := Objets.matiere("vivant", {}).duplicate() as ShaderMaterial; m.shader = load("res://decor/tableau.gdshader"); m.set_shader_parameter("image", t); m.set_shader_parameter("gain", 1.6); m.set_shader_parameter("mat", 1.); var e := Objets.piece(q, m); e.position = o + Vector3(.006, 0, 0); e.rotation.y = PI / 2; add_child(e)
static func _craie(z: Control) -> void:
	var h := RandomNumberGenerator.new(); h.seed = 4; var cr := Color(.93, .91, .84); var ja := Color(.96, .80, .42); var ro := Color(.95, .60, .56); z.draw_rect(Rect2(0, 0, 1260, 900), Color("23282a"))
	for k in 90: var a := Vector2(h.randf() * 1260., h.randf() * 900.); z.draw_line(a, a + Vector2(h.randf_range(120, 420), h.randf_range(-60, 60)), Color(1, 1, 1, .012), h.randf_range(20, 90))   # les coups de chiffon
	var g := Platine.police("main-feutre"); var s := Platine.police("main-stylo"); z.draw_string(Platine.police("main-pinceau"), Vector2(60, 130), "Ce soir au bar", HORIZONTAL_ALIGNMENT_LEFT, -1, 124, ja)
	for k in 60: z.draw_line(Vector2(60 + k * 11, 160 + sin(k * .5) * 3.), Vector2(71 + k * 11, 160 + sin(k * .5 + .5) * 3.), Color(cr, h.randf_range(.5, .9)), 5.)
	for r in Boisson.RECETTES.size(): var x := 70. + 610. * (r / 5); var y := 262. + 100. * (r % 5); z.draw_string(g, Vector2(x, y), Boisson.RECETTES[r][0], HORIZONTAL_ALIGNMENT_LEFT, 560, 66, cr if Boisson.alcoolisee(r) else Color(.66, .88, .72))
	z.draw_string(s, Vector2(70, 800), "En vert : sans alcool", HORIZONTAL_ALIGNMENT_LEFT, -1, 66, Color(.66, .88, .72)); z.draw_string(s, Vector2(690, 800), "Crédit : demain", HORIZONTAL_ALIGNMENT_LEFT, -1, 84, ro); z.draw_line(Vector2(690, 822), Vector2(1080, 816), ro, 6.)
	for k in 700: z.draw_circle(Vector2(h.randf() * 1260., h.randf() * 900.), h.randf_range(.6, 1.8), Color(.14, .16, .17, .8))   # la craie accroche mal
func peupler(espece: String, tenue: Variant = null, teintes := {}) -> void:
	if mode != null: mode.quitter()
	var ou := Transform3D(Basis(Vector3.UP, PI + .5), Vector3(3.1, .02, -4.2)); var place: Variant = null; var vue := Vector2(PI + 2.55, -.10)
	if joueur != null: ou = Transform3D(Basis(Vector3.UP, joueur.cap), joueur.global_position); place = joueur.siege; vue = Vector2(joueur.lacet, joueur.tangage); gens.erase(joueur); joueur.queue_free()
	joueur = Joueur.new(espece, tenue, teintes); add_child(joueur); joueur.aller(ou); joueur.lacet = vue.x; joueur.tangage = vue.y; gens.append(joueur); mains = Mains.new(joueur, fumee); joueur._mains = mains; joueur.add_child(mains); _brancher(joueur); joueur.touche.connect(_touche)
	if place != null: joueur.asseoir(place)
	if oeufs != null: oeufs._montrer()
	for b in potes: b.regarde = joueur
	if Reseau.seul(): renvoyer_les_habitues(); revenir()
func revenir() -> void:   # les habitues tiennent compagnie tant qu'aucun ami n'est la
	for e: String in POTES:
		if joueur == null or e == joueur.p.espece: continue
		var d: Dictionary = POTES[e]; var b := Pote.new(e); add_child(b); b.role = d.role; b.regarde = joueur; potes.append(b); gens.append(b); b.mains = Mains.new(b, fumee); b.add_child(b.mains); b.mains.auto = true
		if d.has("siege") and joueur.siege != sieges[d.siege]: b.aller(sieges[d.siege]); b.asseoir(sieges[d.siege]); b.p._ass = 1.
		else: b.aller(Transform3D(Basis(Vector3.UP, d.get("cap", 0.)), d.get("ou", Vector3(-2., 0, 3.8))))
		for c: Vector3 in d.get("chemin", []): b.chemin.append(c)
		if d.has("fume") and Reglages.d.tabac: b.mains.allumer(d.fume == "cigare")
		if d.has("verre"): b.mains.servir()
		b.p.qualite(Reglages.niveau()); _brancher(b)
		if Voyage.k > 0: b.global_position -= Voyage.r; b.p.decaler(-Voyage.r); b.reset_physics_interpolation(); b.process_mode = PROCESS_MODE_DISABLED; b.visible = false   # ils attendent a la villa pendant que je suis ailleurs
func renvoyer_les_habitues() -> void:
	for t in tables: if t.essai: t.arreter()
	for b in potes: gens.erase(b); b.queue_free()
	potes.clear()
	if Reseau.maitre():   # plus personne derriere ces numeros : les jeux ne les attendent pas
		for s in stands: s.sans_habitues()
func revenir_si_seul() -> void: if joueur != null and potes.is_empty() and invites.is_empty(): revenir()
func _brancher(g: Marcheur) -> void:
	g.plouf.connect(func(o: Vector3, f: float) -> void: eau.eclabousser(o, f); Son.bruit("plouf", o, clampf(f, .3, 1.)))
	g.heurt.connect(func(o: Vector3, f: float) -> void: Son.bruit("bousculade", o, f * .7))
	g.pas.connect(func(o: Vector3, f: float) -> void: Son.bruit(sol(o), o, f))
func sol(o: Vector3) -> String:   # sur quoi on marche
	if quartier != null and (o.z > 5.1 or absf(o.x) > 11.): return {"route": "pas_dehors", "gravier": "pas_gravier", "herbe": "pas_herbe"}[voyage.zone(o)]
	if o.z < -5.: return "pas_herbe" if absf(o.x) > 8. or o.z < -14.6 or absf(o.x) > 6.6 and o.z < -9. else "pas_dehors"
	return "pas_tapis" if o.x > 3. and o.z < -.2 and o.z > -4. else "pas"

# ------------------------------------------------------------------ a plusieurs
func qui(id: int) -> Marcheur: return joueur if id == Reseau.moi() else trafic.qui(id) if id <= -Trafic.N0 else potes[-id - 1] if id < 0 and -id - 1 < potes.size() else invites.get(id)
func accueillir(id: int, d: Dictionary) -> void:
	var g := Invite.new(id, d); add_child(g); g.mains = Mains.new(g, fumee); g.add_child(g.mains); invites[id] = g; gens.append(g); _brancher(g); g.p.qualite(Reglages.niveau()); g.aller(Transform3D(Basis(Vector3.UP, 0.), Vector3(-7.6, .02, -6.2)))
func partir(id: int, silencieux := false) -> void:
	var g: Invite = invites.get(id); if g == null: return
	invites.erase(id); gens.erase(g); if not silencieux: for i in 14: fumee.souffler(g.global_position + Vector3(0, randf() * 1.2, 0), Vector3(randf() - .5, randf() * .4, randf() - .5), .06, 1.4, .4)
	g.queue_free()
	if invites.is_empty() and not silencieux and joueur != null and potes.is_empty() and is_inside_tree(): revenir_si_seul.call_deferred()
func table_partie(id: int) -> void:
	for s in stands: s.sortie(id)
	for r in radios: r.lacher(id)
	tele.parti(id); armes.lacher(id); garage.parti(id); defis.parti(id)
	for i in _balle_a.size(): if _balle_a[i] == id: prend_balle.rpc(i)
func etat_complet() -> Dictionary:
	var m := {"balles": ballons.map(func(b: RigidBody3D) -> Vector3: return Voyage.carte(b.global_position))}
	for s in stands: m[s.name] = s.e.duplicate(true)
	for r in radios: m[r.name] = r.e.duplicate(true)
	m["Armes"] = armes.e.duplicate(true); m["Garage"] = garage.etat(); m["Defi"] = defis.d.duplicate(); m["balle_a"] = Array(_balle_a); m["Livraison"] = livraison.e.duplicate(); m["Sauts"] = acrobaties.sauts.duplicate(true)
	return m
func recevoir_etat(m: Dictionary) -> void:
	for s in stands: if m.get(str(s.name)) is Dictionary: s.etat(m[str(s.name)])
	for r in radios: if m.get(str(r.name)) is Dictionary: r.etat(m[str(r.name)])
	if m.get("Armes") is Dictionary: armes.etat(m["Armes"])
	if m.get("Defi") is Dictionary and not m["Defi"].is_empty(): defis.d = m["Defi"]
	if m.get("Garage") is Array: garage.recevoir_etat(m["Garage"])
	if m.get("Livraison") is Dictionary and m["Livraison"].has("fin"): livraison.etat(m["Livraison"], "")
	if m.get("Sauts") is Dictionary:
		acrobaties.sauts = m["Sauts"]
		for id: int in acrobaties.sauts: acrobaties._planter(id)
	if m.get("balle_a") is Array: for i in mini(_balle_a.size(), m.balle_a.size()): _balle_a[i] = int(m.balle_a[i])
	for i in mini(ballons.size(), (m.get("balles", []) as Array).size()): ballons[i].global_position = Voyage.ici(m.balles[i]); ballons[i].linear_velocity = Vector3.ZERO
func repris(id: int) -> void: Reseau.ici.dit.emit("%s t'a bousculé." % Reseau.nom(id))
func remettre() -> void:   # la soiree en ligne est finie : on repart de zero
	guide.oublier(); defis.oublier(); livraison.oublier(); rallye.oublier(); acrobaties.oublier(); var loin := joueur != null and (Voyage.k > 0 or joueur.global_position.length() > 120.)
	voyage.aller(0)
	if loin: joueur.aller(Transform3D(Basis(), Vector3(-1.1, .02, 2.4)))
	for t in tables: t.partie = null; t.montre({})
	for x: Dictionary in armes.e.l: x.port = 0
	for r in radios:
		r.e.port = 0
		if r.e.st in ["air", "tel"]: r.e.st = r.e.av if Radio.STATIONS.has(r.e.av) else "" if r.mobile else "Terrasse"; r.e.air = {}; r.e.tel = {}; r.e.t0 = Reseau.horloge(); r._seg = -1; r.lecteur.stop()
		r.etat(r.e)
	armes._poser_tout(); garage.vider()
	for s in stands: if s.actif: s.quitter()
	for s in stands: s.e.l = []; s.e.txt = ""; if s is Bar: s.e.c = []; s.e.s = []; s._maison = []
	for s in stands: s.neuf(); s.recu(s.e)
	for i in _balle_a.size(): _balle_a[i] = 1
func appeler_habitues(t: Table, pris: Array, n: int) -> Array:   # [numero, siege] : ils viennent s'asseoir
	var l := []; var libres := range(t.places.size()).filter(func(i: int) -> bool: return not i in pris)
	for k in potes.size():
		if l.size() >= n or libres.is_empty(): break
		if potes[k].role == "bar": continue
		var s := -1; for i: int in libres: if potes[k].siege != null and potes[k].siege == sieges[t.places[i]]: s = i
		if s < 0: s = libres[0]
		libres.erase(s); l.append([-k - 1, s]); potes[k].venir(sieges[t.places[s]])
	return l
func liberer_habitues() -> void: for b in potes: b.repartir()

# ballons : le dernier qui touche le ballon le simule, les autres le suivent
var _balle_a := [1, 1, 1]; var _tb := 0.0
func _touche(b: RigidBody3D) -> void: var i := ballons.find(b); if i >= 0 and _balle_a[i] != Reseau.moi(): prend_balle.rpc(i)
@rpc("any_peer", "call_local", "reliable") func prend_balle(i: int) -> void:
	if i >= 0 and i < ballons.size(): var q := multiplayer.get_remote_sender_id(); _balle_a[i] = q if q != 0 else Reseau.moi()
@rpc("any_peer", "call_remote", "unreliable_ordered", 4) func balle(i: int, o: Vector3, v: Vector3) -> void:
	if i < 0 or i >= ballons.size() or multiplayer.get_remote_sender_id() != _balle_a[i] or not o.is_finite() or not v.is_finite() or o.length() > Quartier.BORD: return
	o = Voyage.ici(o); if Voyage.k > 0: ballons[i].global_position = o; return
	var b := ballons[i]; var e := o - b.global_position; b.sleeping = false
	if e.length() > 1.4: b.global_position = o; b.linear_velocity = v
	else: b.linear_velocity = v + e * 7.
func _partager_balles(dt: float) -> void:
	_tb -= dt; if _tb > 0. or Reseau.seul(): return
	_tb = .066; for i in ballons.size(): if _balle_a[i] == Reseau.moi() and not ballons[i].sleeping and Voyage.k == 0: balle.rpc(i, ballons[i].global_position, ballons[i].linear_velocity)
var hud_touche: Callable
func choc(o: Vector3, f: float) -> void: if joueur != null: Manette.vibre(.4 * f / maxf(joueur.global_position.distance_to(o) * .5, 1.), f / maxf(joueur.global_position.distance_to(o) * .5, 1.), .18); joueur.secousse = maxf(joueur.secousse, f / maxf(joueur.global_position.distance_to(o) * .5, 1.))
signal gagne(n: int)
func emotion(genre: String, ou: Vector3, sauf: Marcheur = null) -> void: for g in potes: if g != sauf: (g as Pote).emouvoir(genre, ou)
func fete(n: int) -> void:   # un gain se fete ; une perte ne se souligne pas
	if n > 0: Carnet.d.gros_pot = maxi(int(Carnet.d.gros_pot), n); Son.bruit("jetons_gagnes", joueur.global_position + Vector3.UP, .9); Son.bruit("gagne", joueur.global_position + Vector3.UP, .5); joueur.p.gesticuler(2 if joueur.siege != null else 3)
	if n > 0: emotion("bravo", joueur.p.levres())
	gagne.emit(n); for x: String in Coffre.verifier(): Reseau.ici.dit.emit("Débloqué au vestiaire : %s." % x)

func _process(dt: float) -> void:
	if joueur == null: return
	if Engine.get_process_frames() - Perso.battu > 3: Perso.mesure = Reseau.horloge() / 1000. * Perso.cadence   # sans musique, l'horloge commune bat la mesure
	for s in stands: s.mener(dt)
	billard.avancer(dt); recharge -= dt; _sillage -= dt; var a := PackedVector4Array(); var b := PackedVector4Array(); var n := PackedInt32Array(); var cam := get_viewport().get_camera_3d().global_position; var l := gens.duplicate(); l.sort_custom(func(x: Marcheur, y: Marcheur) -> bool: return x.global_position.distance_squared_to(cam) < y.global_position.distance_squared_to(cam))
	for g: Marcheur in l:
		if a.size() + 3 <= ombre_max: var k := a.size(); g.p.capsules(a, b); n.append(a.size() - k)
	for o in ballons:
		if a.size() < ombre_max: var r: float = (o.get_child(0) as CollisionShape3D).shape.radius; a.append(Vector4(o.position.x, o.position.y, o.position.z, r)); b.append(Vector4(o.position.x, o.position.y + .001, o.position.z, 0)); n.append(1)
	decor.ombres(a, b, n)
	if _sillage < 0.:
		_sillage = .033
		for g in gens:
			if g.dans_eau: var v := g.p.vitesse; eau.fendre(g.p.monde(g.p.P[g.p.N.poitrine]), v, .20 + .3 * g.large); var c: String = "mainG" if randf() < .5 else "mainD"; if randf() < v.length() * .05: eau.eclabousser(g.p.monde(g.p.P[g.p.N[c]]), .14); if son != null and randf() < .3: son.jouer("nage", g.global_position, .35)
		for o in ballons:
			if _flotte(o): eau.fendre(o.global_position, o.linear_velocity, .17)
	_partager_balles(dt); _choisir(dt)

func _flotte(o: RigidBody3D) -> bool: return absf(o.position.x) < 5. and absf(o.position.z + 11.4) < 2.4 and o.position.y < 0.05
func _physics_process(dt: float) -> void:
	for o in ballons:
		if _flotte(o):
			var r: float = (o.get_child(0) as CollisionShape3D).shape.radius; var f := clampf((Eau.Y + .008 * sin(o.position.x * 2.1 + Time.get_ticks_msec() * .0013) - o.position.y + r) / (2. * r), 0., 1.)   # part immergee
			if f > 0.:   # Archimede sur le volume immerge, puis la trainee de l'eau
				var v := o.linear_velocity; if v.y < -1.2 and f < .5: eau.eclabousser(Vector3(o.position.x, Eau.Y, o.position.z), clampf(-v.y * .12, .1, .8)); if son != null: son.jouer("plouf", o.position, clampf(-v.y * .1, .15, .6))
				var vol := 4.19 * r * r * r * f * f * (3. - 2. * f); var a := minf(1000. * vol * 9.8 / o.mass, 42.); var k := exp(-dt * (1.6 + v.length() * .9) * f); o.linear_velocity = Vector3(v.x * k, (v.y + a * dt) * exp(-dt * 7. * f), v.z * k); o.angular_velocity *= exp(-dt * 1.4 * f)

# ------------------------------------------------------------------ ce qu'on peut faire ici
var offres: Array = []   # [[action, texte, geste], ...] pour l'objet vise
func _input(e: InputEvent) -> void: if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
	if Roue.ici != null and Roue.ici.ouverte: Roue.ici.bouger(e.relative)
	else: _souris += e.relative
var _souris := Vector2.ZERO
func _choisir(dt: float) -> void:
	invite = ""; invite_ou = Vector3.INF; offres = []; souris = _souris; _souris = Vector2.ZERO; var j := joueur
	if j.monture != null and j.place == 0 and (not j.actif or Roue.ici != null and Roue.ici.ouverte or triche.occupe()): garage.conduire(j)   # menu ouvert : on lache les pedales, la voiture ne continue pas toute seule
	if j.p.chute != null or not j.actif:
		if mode != null: mode.quitter()
		ligne.visible = false; return
	if Roue.ici != null and Roue.ici.ouverte: ligne.visible = false; return
	if triche.occupe(): return
	if j.monture != null:
		if mode != null: mode.quitter()
		offres = garage.conduire(j); invite = offres[0][1]; invite_ou = Vector3.INF
		for o: Array in offres: if Input.is_action_just_pressed(o[0]): (o[2] as Callable).call(); break
		_communes(true)
		if Input.is_action_just_pressed("ranger") and not pris("ranger"):
			if mains.verre != null: mains.poser()
			else: oeufs.sortir()
		if Input.is_action_just_pressed("agir") and (not Manette.active or j.place > 0):
			if oeufs.en_main(): oeufs.lancer()
			elif mains.verre != null and mains.niveau > .05: mains.boire()
			elif mains.fume != null: mains.tirer()
		if Input.is_action_just_pressed("tomber"): garage.demander("descendre", j.monture.n)
		return
	if mode != null:   # la touche qui ferme un jeu ne sert pas deux fois
		souris += Input.get_vector("vue_gauche", "vue_droite", "vue_haut", "vue_bas") * dt * 520.; var m0 := mode; mode.jouer(dt)
		if mode != null and m0 != maison and m0 != tele: _communes(true)
		return
	if a_table != null: _communes(false); return
	var q := j.global_position; var av := j.p.global_basis.orthonormalized().z; var l: Array = []
	if j.siege == null:
		var d := 1.25; var k := -1
		for i in sieges.size():
			var e := Vector2(sieges[i].origin.x - q.x, sieges[i].origin.z - q.z); if e.length() >= d: continue
			var pris := gens.any(func(g: Marcheur) -> bool: return g != j and g.siege != null and (g.siege as Transform3D).origin.distance_to(sieges[i].origin) < maxf((g.large + j.large) * .82, .1))
			if not pris: d = e.length(); k = i
		if k >= 0: var s := sieges[k]; l.append([d, s.origin + Vector3(0, .32, 0), [["utiliser", "S'asseoir", func() -> void: j.asseoir(s)]]])
		for s in stands: if s.pret(): s.veut = 0; s.prendre(); return
		if Voyage.k > 0:   # cette maison est celle d'un ami : les jeux sont chez l'hote
			for s in stands: var o := s.offres(q); if not o.is_empty() and s != maison and not (s is Course or s is Petanque or s is Boutique): l.append([o[0], o[1], [["utiliser", "Ce soir, on joue chez %s" % Reseau.nom(1), func() -> void: pass]]])
			for x: Array in [garage.offres(q), armes.offres(q)] + radios.map(func(r: Radio) -> Array: return r.offres(q)): if not x.is_empty(): l.append(x)
		else: _offres_ici(q, l, av)
	var ob := Bar.ici.service(q) if Voyage.k == 0 else []; if not ob.is_empty(): l.append(ob)
	if j.siege != null: var ot: Array = tele.offres(q); if not ot.is_empty(): l.append(ot)
	if l.is_empty() and j.siege != null: l.append([0., Vector3.INF, [["utiliser", "Se lever", j.lever_du_siege]]])
	if not l.is_empty():
		var m: Array = l[0]; for x: Array in l: if x[0] < m[0]: m = x
		offres = m[2].duplicate(); invite_ou = m[1]; invite = offres[0][1]
		if j.siege != null and invite != "Se lever": offres.append(["tomber", "Se lever", func() -> void: pass])
	for o: Array in offres:
		if Input.is_action_just_pressed(o[0]): (o[2] as Callable).call(); break
	_communes(false)
func _offres_ici(q: Vector3, l: Array, av: Vector3) -> void:
	var j := joueur
	for s in stands: var o := s.offres(q); if not o.is_empty(): l.append(o)
	for r in radios: var o := r.offres(q); if not o.is_empty(): l.append(o)
	var oa := armes.offres(q); if not oa.is_empty(): l.append(oa)
	var od := defis.offres(q); if not od.is_empty(): l.append(od)
	for x: Array in [garage.offres(q), trafic.offres(q), friterie.offres(q), artifice.offres(q), livraison.offres(q)]: if not x.is_empty(): l.append(x)
	for i in ballons.size(): var o := ballons[i]; var e := o.global_position.distance_to(q + Vector3(0, .2, 0)); if e < 1.0: l.append([e, o.global_position + Vector3(0, .45, 0), [["utiliser", "Lancer le ballon", func() -> void: _touche(o); j.p.gesticuler(6); o.linear_velocity = av * 5.2 + Vector3.UP * 4.4; o.angular_velocity = j.p.global_basis.x * 6.]]])
	if mains.verre != null and mains.niveau > .8: for id: int in invites: var g: Invite = invites[id]; if g.mains.verre == null and g.global_position.distance_to(q) < 1.3: l.append([.3, g.global_position + Vector3(0, g.taille * .7, 0), [["utiliser", "Donner ton verre à %s" % g.nom, func() -> void: donne.rpc_id(id, Boisson.coder(mains.bois)); mains.poser(); j.p.gesticuler(6)]]])
@rpc("any_peer", "reliable") func donne(c: PackedByteArray) -> void: if mains.verre == null: mains.servir(Boisson.lire(c)); joueur.p.gesticuler(7); Reseau.ici.dit.emit("%s te passe son verre." % Reseau.nom(multiplayer.get_remote_sender_id()))
func pris(n: String) -> bool:   # a la manette, un bouton sert a plusieurs choses : ce qui est affiche passe avant
	if not Manette.active: return false
	if mode != null or a_table != null and (a_table.vue.is_empty() or not a_table.vue.get("act", []).is_empty()): return true
	return offres.any(func(o: Array) -> bool: return Manette.bouton(o[0]) == Manette.bouton(n))
func _communes(occupe: bool) -> void:   # ce qu'on fait partout : fumer, boire, saluer
	var j := joueur; var av := j.p.global_basis.orthonormalized().z
	if Reglages.d.tabac and not (occupe and au_billard):
		for x: Array in [["fumer", false], ["cigare", true]]: if Input.is_action_just_pressed(x[0]) and not pris(x[0]) and (mains.fume == null or mains.cigare == x[1]): mains.allumer(x[1])
	if occupe or Roue.ici != null and Roue.ici.ouverte: return
	if Input.is_action_just_pressed("danser") and j.siege == null: j.p.gesticuler(3)
	if Input.is_action_just_pressed("epaule"): Reglages.d.epaule = 1 - int(Reglages.d.epaule); Reglages.ecrire()
	if Input.is_action_just_pressed("gifler") and a_table == null and not (Manette.active and triche.a_portee()): armes.frapper(true)
	if Input.is_action_just_pressed("ranger"):
		if mains.arme != null: armes.ranger()
		elif mains.verre != null: mains.poser()
		else: oeufs.sortir()
	if Input.is_action_just_pressed("agir"):
		if mains.arme != null: armes.frapper()
		elif oeufs.en_main() and a_table == null: oeufs.lancer()
		elif mains.verre != null and mains.niveau > .05: mains.boire()
		elif mains.fume != null: mains.tirer()
		elif a_table == null: armes.frapper(true)
	if a_table == null or not a_table.veut_chiffres():
		for i in 5: if Input.is_action_just_pressed("g%d" % (i + 1)): j.p.gesticuler([1, 2, 3, 4, 7][i])
	if a_table != null: return
	if Input.is_action_just_pressed("tomber"):
		if j.siege != null: j.lever_du_siege()
		else: j.p.tomber(av * 1.5 + Vector3(0, 1.5, 0), j.p.global_basis.x * 2.)
	if Input.is_action_just_pressed("pousser") and j.siege == null: pousser()

func servir_moi(cocktail: bool) -> void: armes.ranger(); mains.servir(cocktail)
func au_coup(de: int, a: int, g: String) -> void: triche.bruit = triche._t; defis.coup(de, a, g)   # chez l'hote : ce qu'un coup change pour la soiree
func pousser() -> void:
	var j := joueur; var av := j.p.global_basis.orthonormalized().z; j.p.gesticuler(6)
	for g in gens:
		if g != j and g.siege == null and g.monture == null and g.p.chute == null and (g.global_position - j.global_position).length() < 1.35 and (g.global_position - j.global_position).normalized().dot(av) > .4:
			var v: Vector3 = av * 3.4 * clampf(j.t.masse / g.t.masse, .5, 1.7) + Vector3(0, 1.6, 0); Son.bruit("bousculade", g.global_position, .9)
			if g is Invite: g.p.bousculer(v); Reseau.ici.bouscule.rpc_id(g.id, v, false, true)
			else: g.p.tomber(v, av.cross(Vector3.UP) * -3.)

# ------------------------------------------------------------------ billard : viser, tirer ; la meme pose sert aux amis
func jouer_billard(dt: float) -> void:
	var j := joueur; var pret := not billard.bouge; var b := Vector3(billard.p[0].x, 0, billard.p[0].y) + billard.position; var fin := .35 if Input.is_action_pressed("courir") else 1.; angle += souris.x * .0011 * fin * Reglages.d.souris / 5. + Input.get_axis("gauche", "droite") * dt * .8 * fin; var d := Vector3(cos(angle), 0, sin(angle))
	if pret:
		if Input.is_action_pressed("agir"): tir = minf(tir + dt * .75, 1.)
		elif tir > .03: for s in stands: if s is Billard8: s.demander("tirer", [angle, tir]); tir = -.35
	if tir < 0.: tir = minf(tir + dt * 1.2, 0.)
	j.global_position = poser_billard(j, queue, angle, tir, pret, dt); j.p.visible = false   # la tete d un ours boucherait la vue
	var v := billard.viser(Vector2(cos(angle), sin(angle))); ligne.visible = pret and tir >= 0.; var lg: float = v[0]; ligne.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled_local(Vector3(.0022, .0008, lg)), b + d * lg * .5 - Vector3(0, Billard.R - .001, 0))
	var cp := b - d * (.60 + .14 * maxf(tir, 0.)) + Vector3(0, .47, 0); j.cam.global_position = j.cam.global_position.lerp(cp, 1. - exp(-dt * 6.)); j.cam.global_basis = j.cam.global_basis.slerp(Basis.looking_at(b + d * .42 - j.cam.global_position), 1. - exp(-dt * 7.)).orthonormalized()
func poser_billard(j: Marcheur, canne: Node3D, a: float, t: float, pret: bool, dt: float) -> Vector3:
	var b := Vector3(billard.p[0].x, 0, billard.p[0].y) + billard.position; var d := Vector3(cos(a), 0, sin(a)); var g := d.cross(Vector3.UP) * -1.; var o := billard.p[0]; var k := 0.05; j.p.regard = b
	while absf(o.x - d.x * k) < billard.a + .36 and absf(o.y - d.z * k) < billard.b + .36: k += .02
	var pied := b - d * k; j.cap = atan2(d.x, d.z); j.p.accroupi = lerpf(j.p.accroupi, .95 if pret or t < 0. else .1, 1. - exp(-dt * 8.)); j.p.vitesse = Vector3.ZERO; j.p.au_sol = true
	var bout := b - d * (.045 + .20 * maxf(t, 0.) - (.10 if t < -.2 else 0.)); var haut := (d + Vector3(0, -.10, 0)).normalized(); canne.visible = pret or t < 0.; canne.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, haut)), bout)
	var chev := bout - haut * minf(.24, k * .45) + Vector3(0, -.012, 0); var tal := bout - haut * minf(k + .12, 1.2)
	if pret or t < 0.: j.p.buts.G = {"pos": chev - d * .06 + Vector3(0, .03, 0), "doigts": (d + Vector3(0, -.35, 0)).normalized(), "pouce": g * -1., "w": 1., "serre": .15}; j.p.buts.D = {"pos": tal + Vector3(0, .03, 0) + g * .02, "doigts": (Vector3(0, -1, 0) + g * .3).normalized(), "pouce": d, "w": 1., "serre": .95}
	else: j.p.buts = {"G": null, "D": null}   # le coup est parti : on se redresse et on regarde
	return Vector3(pied.x, 0.01, pied.z) + g * .10
