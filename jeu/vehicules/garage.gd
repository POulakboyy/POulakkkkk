class_name Garage extends Node3D
## Les engins de la rue : qui est assis ou, qui conduit, les chocs, le plongeon, l'arrivee des amis. L'hote attribue les places.
const LIBRES := 4   # les quatre places de la villa : on y change d'engin
const PARC := [["voiture", 0, Vector3(15.9, 0., -9.6), PI], ["moto", 6, Vector3(12., 0., -1.6), PI * .80], ["bulle", 5, Vector3(15.9, 0., -3.6), PI], ["scooter", 4, Vector3(12., 0., .4), PI * .80], ["jeep", 7, Vector3(-19., 0., 28.6), PI / 2], ["chopper", 2, Vector3(-24.5, 0., 36.2), .3], ["combi", 1, Vector3(-61.45, 0., 9.1), 0.], ["muscle", 3, Vector3(46.2, 0., 9.1), 0.], ["sportive", 1, Vector3(65.7, 0., 8.3), 0.], ["coin", 0, Vector3(48.2, 0., 33.05), PI], ["voiture", 1, Vector3(-25.3, 0., 8.3), 0.], ["sidecar", 3, Vector3(12.4, 0., 5.2), PI * .86]]; const VOISINS := [9, 10]; const RESERVE := 12; const ALLEE := Vector3(14., .08, 3.)   # apres les douze du quartier, une voiture par maison d'ami
var jeu: Jeu; var engins: Array[Vehicule] = []; var _t := 0.; var _depart := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, .1, 58.5)); var _heurte := 0.; var trajet := 0
const PLEIN := 40
func _init(j: Jeu) -> void:
	jeu = j; name = "Garage"
	for i in PARC.size(): var d: Array = PARC[i]; var v := Vehicule.new(j, d[0], i, d[1]); add_child(v)
	for i in Voyage.ORDRE.size(): add_child(Vehicule.new(j, "voiture", PARC.size() + i, i % 8))
	for v: Node in get_children(): engins.append(v)
func _ready() -> void:
	_mes_couleurs(); for i in RESERVE: engins[i].placer(_place(i))
	for i in range(RESERVE, engins.size()): engins[i].servir(false)
func _mes_couleurs() -> void: for v in engins: v.peinture = clampi(int(Carnet.d.peintures.get(v.n, v.peinture)), 0, Vehicule.PEINTURES.size() - 1); Vehicule.peindre(v.mat, v.peinture)
func _place(i: int) -> Transform3D:   # sur la carte
	if i >= RESERVE: return Transform3D(Basis(), (jeu.voyage.maisons[i - RESERVE + 1][1] as Vector3) + ALLEE)
	var d: Array = PARC[i]; var o: Vector3 = d[2]; return Transform3D(Basis(Vector3.UP, d[3]), Vector3(o.x, .06, o.z))

# ------------------------------------------------------------------ etat partage
func etat() -> Array: return engins.map(func(v: Vehicule) -> Array: return [v.occupants.duplicate(), v.peinture, Voyage.carte_t(v.global_transform), v.genre, v.actif])
func recevoir_etat(l: Array) -> void:
	for i in mini(l.size(), engins.size()):
		if l[i] is Array and l[i].size() >= 3 and l[i][2] is Transform3D and (l[i][2] as Transform3D).is_finite():
			if l[i].size() > 3: _refaire(i, str(l[i][3]))
			if l[i].size() > 4 and bool(l[i][4]) != engins[i].actif: engins[i].servir(bool(l[i][4]))
			if engins[i].actif: engins[i].placer(Voyage.ici_t(l[i][2]))
			_places(i, l[i][0], int(l[i][1]))
@rpc("authority", "call_local", "reliable") func places(i: int, l: Array, peint: int) -> void: _places(i, l, peint)
func _places(i: int, l: Array, peint: int) -> void:
	if i < 0 or i >= engins.size(): return
	var v := engins[i]; var avant := v.occupants.duplicate(); var pil := v.pilote(); for k in v.occupants.size(): v.occupants[k] = int(l[k]) if k < l.size() else 0
	for k in avant.size():
		var g := jeu.qui(int(avant[k])) if avant[k] != 0 else null; if g != null and not int(avant[k]) in v.occupants and g.monture == v: g.demonter()
	if i in VOISINS and pil == 0 and v.pilote() > 0: v.alarme = 9.
	if v.pilote() != pil: v._e.clear(); v._base = INF; v.gaz = 0.; v.klaxon = false; _equiper(v); if v.pilote() != 0: Son.bruit("demarre_moto" if v.T.moteur == "moteur_moto" else "demarre_voiture", v.vue.origin, .8)
	if peint != v.peinture and peint >= 0 and peint < Vehicule.PEINTURES.size(): v.peinture = peint; Vehicule.peindre(v.mat, peint); Son.bruit("souffle", v.vue.origin, .8); for q in 22: jeu.fumee.souffler(v.vue * Vector3(randf_range(-.9, .9), randf_range(.3, 1.), randf_range(-1.7, 1.7)), Vector3(randf() - .5, .5, randf() - .5), .16, 1.1, .35)
func m_equiper() -> void: equipe.rpc(str(Carnet.d.klaxon), str(Carnet.d.neon))
@rpc("any_peer", "call_local", "reliable") func equipe(k: String, c: String) -> void:
	var id := multiplayer.get_remote_sender_id(); id = Reseau.moi() if id == 0 else id; if Reseau.ici.membres.has(id): Reseau.ici.membres[id].merge(Reseau.accessoires({"klaxon": k, "neon": c}), true)
	for v in engins: if v.pilote() == id: _equiper(v)
func _equiper(v: Vehicule) -> void: var id := v.pilote(); var d: Dictionary = {} if id == 0 else Reseau.ici.membres[id] if Reseau.ici.membres.has(id) else {"klaxon": Carnet.d.klaxon, "neon": Carnet.d.neon} if id == Reseau.moi() else {}; v.equiper(str(d.get("klaxon", "")), str(d.get("neon", "")))
func suivante(p: int) -> int:   # la prochaine couleur de mon nuancier
	for i in Vehicule.PEINTURES.size(): p = (p + 1) % Vehicule.PEINTURES.size(); if p < 8 or Catalogue.possede("peinture:%d" % p): return p
	return 0
func suivant(g: String) -> String:   # le prochain engin de mon garage
	var l := Catalogue.MODELES.keys(); var i := l.find(g); for k in l.size(): i = (i + 1) % l.size(); if Catalogue.a_moi(l[i]): return l[i]
	return g
@rpc("authority", "call_local", "reliable") func modele(i: int, g: String) -> void:
	if i < 0 or i >= engins.size(): return
	var o := engins[i].vue.origin; for q in 26: jeu.fumee.souffler(o + Vector3(randf_range(-1., 1.), randf_range(.1, 1.2), randf_range(-1.6, 1.6)), Vector3(randf() - .5, .6, randf() - .5), .2, 1.1, .4)
	Son.bruit("treuil", o, .7); _refaire(i, g)
func _refaire(i: int, g: String) -> void:   # une place garde son numero et sa couleur ; seul l'engin change
	var v := engins[i]; if v.genre == g or not Vehicule.TYPES.has(g) or not v.vide(): return
	var t := v.global_transform; var b := Basis(Vector3.UP, atan2(t.basis.z.x, t.basis.z.z)); var w := Vehicule.new(jeu, g, i, v.peinture); engins[i] = w; v.name = "ancien"; v.queue_free(); remove_child(v); add_child(w); w.placer(Transform3D(b, t.origin + Vector3(0, .08, 0))); if not v.actif: w.servir(false)
	Chauffe.portee(w)
func demander(a: String, i: int, x := 0) -> void: demande.rpc_id(1, a, i, x)
@rpc("any_peer", "call_local", "reliable") func demande(a: String, i: int, x: int) -> void:
	if not Reseau.maitre() or i < 0 or i >= engins.size(): return
	var id := multiplayer.get_remote_sender_id(); id = Reseau.moi() if id == 0 else id; var v := engins[i]; var l := v.occupants.duplicate()
	match a:
		"monter":
			if x < 0 or x >= v.occupants.size() or v.occupants[x] != 0: return
			_sortir(id); l = v.occupants.duplicate(); l[x] = id
		"virer":   # le conducteur vole d'un cote, on s'installe de l'autre
			if v.occupants[0] >= 0 or jeu.qui(id) == null or jeu.qui(id).global_position.distance_to(v.global_position) > 4.5: return
			ejecte.rpc(i, v.occupants[0], id); _sortir(id); l = v.occupants.duplicate(); l[0] = id
		"descendre": l = l.map(func(q: int) -> int: return 0 if q == id else q)
		"peindre": if not v.vide() and not id in l: return
		"modele":
			if v.vide() and i < LIBRES and x >= 0 and x < Catalogue.MODELES.size(): modele.rpc(i, Catalogue.MODELES.keys()[x])
			return
		"remettre": _redresser(v); return
		"depanneuse": rapatrier(i); return
		"plein":
			if id in l: turbo.rpc(i, 25.)
			return
		_: return
	if a == "peindre": Carnet.d.peintures[i] = posmod(x, Vehicule.PEINTURES.size()); Carnet.ecrire()
	places.rpc(i, l, v.peinture if a != "peindre" else posmod(x, Vehicule.PEINTURES.size()))
func _sortir(id: int) -> void:
	for v in engins: if id in v.occupants: places.rpc(v.n, v.occupants.map(func(q: int) -> int: return 0 if q == id else q), v.peinture)
@rpc("authority", "call_local", "reliable") func ejecte(i: int, qui: int, par: int) -> void:
	var g := jeu.trafic.qui(qui); var v := engins[i]; if g == null: return
	var c := (v.vue.basis.x * (1. if (v.T.places[0] as Vector3).x >= 0. else -1.)); g.fache = 0.; if g.monture == v: g.demonter(true)
	g.p.tomber(c * 3.4 + v.vitesse * .6 + Vector3(0, 4.2, 0), v.vue.basis.z * -4.); Son.bruit("voix_" + g.p.espece, g.p.levres(), 1.); Son.bruit("portiere", v.vue.origin, 1.); Reseau.ici.dit.emit("%s a pris la voiture de %s." % [Reseau.nom(par), Trafic.nom(qui)] if par != Reseau.moi() else "%s va se souvenir de toi." % Trafic.nom(qui)); jeu.emotion("rire", v.vue.origin)
func parti(id: int) -> void: if Reseau.maitre(): _sortir(id)
@rpc("authority", "call_local", "reliable") func turbo(i: int, d: float) -> void: if i >= 0 and i < engins.size(): engins[i].turbo = d; Son.bruit("bulles", engins[i].vue.origin, .7)
func _redresser(v: Vehicule) -> void: var b := Basis(Vector3.UP, atan2(v.global_basis.z.x, v.global_basis.z.z)); teleporte.rpc(v.n, Voyage.carte_t(Transform3D(b, v.global_position + Vector3(0, .5, 0))))
func rapatrier(i: int) -> void:   # la depanneuse la ramene devant la maison ; il y a toujours une place libre
	var v := engins[i]; var w := Voyage.carte(v.global_position); var o := _place(i)
	if Vector2(w.x, w.z - 30.).length() > 150. and w.y > -500.: o = jeu.voyage.monde.sur_route(w); o.origin.y += .3   # au loin, la depanneuse la remet au bord de la route
	else:
		for k in RESERVE: var c := _place((i + k) % RESERVE); if engins.all(func(x: Vehicule) -> bool: return x.n == i or Voyage.carte(x.global_position).distance_to(c.origin) > 2.6): o = c; break
	teleporte.rpc(i, o)
@rpc("any_peer", "call_local", "reliable") func teleporte(i: int, t: Transform3D) -> void:
	if i < 0 or i >= engins.size() or not t.is_finite() or t.origin.length() > Voyage.BORD: return
	t = Voyage.ici_t(t); var de := multiplayer.get_remote_sender_id(); if de > 1 and engins[i].pilote() != de: return
	for q in 16: jeu.fumee.souffler(engins[i].vue * Vector3(randf_range(-.8, .8), randf(), randf_range(-1.5, 1.5)), Vector3(randf() - .5, .6, randf() - .5), .2, 1.2, .35)
	engins[i].placer(Transform3D(t.basis.orthonormalized(), t.origin)); Son.bruit("treuil", t.origin, .7)
@rpc("any_peer", "call_remote", "unreliable_ordered", 5) func roule(i: int, b: PackedByteArray) -> void:
	if i < 0 or i >= engins.size(): return
	var de := multiplayer.get_remote_sender_id(); var p := engins[i].pilote(); if de == p or p <= 0 and de == 1: engins[i].recevoir(b)
@rpc("any_peer", "call_local", "reliable") func choque(i: int, v: Vector3, f: float) -> void:
	if i < 0 or i >= engins.size() or not v.is_finite() or not is_finite(f): return
	var e := engins[i]; Son.bruit("tole", e.vue.origin, clampf(f, .2, 1.)); jeu.choc(e.vue.origin, clampf(f, 0., 1.)); jeu.emotion("peur", e.vue.origin)
	if jeu.joueur.monture == e and f > .3: jeu.figures.rate()
	jeu.livraison.secousse(e, f)
	if v.length() > 1. and jeu.joueur.monture == e: var k := v.limit_length(18.); demander("descendre", i); jeu.joueur.demonter(true); jeu.joueur.p.tomber(k * .75 + Vector3(0, 3.4, 0), k.cross(Vector3.UP) * -.5)
@rpc("any_peer", "call_local", "reliable") func plonge(i: int, f: float) -> void:
	if i < 0 or i >= engins.size() or not is_finite(f): return
	var e := engins[i]; var o := e.vue.origin; f = clampf(f, .3, 2.); for k in 7: jeu.eau.eclabousser(Vector3(clampf(o.x + randf_range(-1., 1.), -4.8, 4.8), Eau.Y, clampf(o.z + randf_range(-1.2, 1.2), -13.6, -9.2)), f)
	Son.bruit("plouf", o, 1.2); Son.bruit("plouf", o + Vector3(1, 0, 0), 1.); Son.bruit("bulles", o, 1.); jeu.choc(o, .7); jeu.emotion("rire", o); var p := e.pilote(); if p > 0: jeu.defis.compte(p, "creneaux"); Reseau.ici.dit.emit("%s s'est garé dans la piscine." % Reseau.nom(p)); if p == Reseau.moi(): Carnet.d.piscine = int(Carnet.d.get("piscine", 0)) + 1; Carnet.ecrire()

func vider() -> void:   # soiree en ligne finie : chacun retrouve son quartier
	for v in engins: v.occupants = v.occupants.map(func(q: int) -> int: return 0); v._e.clear()
	if jeu.joueur != null: jeu.joueur.demonter()
	for v in engins.slice(RESERVE): v.servir(false)
	trajet = 0; _mes_couleurs(); for i in RESERVE: engins[i].placer(Voyage.ici_t(_place(i)))
	if jeu.trafic != null: jeu.trafic.installer()

# ------------------------------------------------------------------ arriver chez l'autre
func faire_venir(id: int, veut: String) -> bool:   # chez l'hote : l'ami se reveille chez lui, quelque part sur la carte, sa voiture devant la porte
	var m: int = Reseau.ici.membres[id].site; if m <= 0: return false
	var i := RESERVE + m - 1; reserver.rpc(i, veut, int(Reseau.ici.membres[id].get("peinture", 0))); demarrer.rpc_id(id, i, m); return true
@rpc("authority", "call_local", "reliable") func reserver(i: int, g: String, peint: int) -> void:
	if i < RESERVE or i >= engins.size(): return
	var v := engins[i]; for x: Marcheur in jeu.gens: if x.monture == v: x.demonter()
	v.occupants = v.occupants.map(func(_q: int) -> int: return 0); _refaire(i, g); v = engins[i]; v.servir(true); v.placer(Voyage.ici_t(_place(i))); v.peinture = clampi(peint, 0, Vehicule.PEINTURES.size() - 1); Vehicule.peindre(v.mat, v.peinture)
func ranger(m: int) -> void:   # il est reparti : sa voiture aussi, sauf si quelqu'un est dedans
	if m > 0 and engins[RESERVE + m - 1].vide(): engins[RESERVE + m - 1].servir(false)
var _parti := false
@rpc("authority", "call_local", "reliable") func demarrer(i: int, m: int) -> void:
	trajet = i + 1; _parti = false; jeu.voyage.aller(m); var j := jeu.joueur; j.aller(Transform3D(Basis(), Vector3(-1.1, .02, 1.6))); j.lacet = PI; j.tangage = -.10; j._c = Vector3.INF
	Reseau.ici.dit.emit("Tu es chez toi, %s. %s est dehors, à droite." % [["", "à la plage", "sur la falaise", "au port", "à l'aérodrome", "au lac", "dans les pins", "dans les sapins"][m], "Ta moto" if engins[i].deux else "Ta voiture"])
func _arrive(v: Vehicule) -> bool: var o := v.global_position; return Voyage.k == 0 and o.x > 9.5 and o.x < 19. and o.z < 14. and o.z > -15.
@rpc("any_peer", "call_local", "reliable") func arrive() -> void: var id := multiplayer.get_remote_sender_id(); Son.bruit("sonnette", Vector3(-1.1, 1.8, 4.6), 1.); if id != Reseau.moi(): Reseau.ici.dit.emit("%s est là." % Reseau.nom(id))
func sauter_trajet() -> void:
	var v := jeu.joueur.monture; if v == null: return
	for x: float in [5., 9., 1., -2.5, -6.5]: var c := Vector3(14., .1, x); if engins.all(func(w: Vehicule) -> bool: return w == v or Voyage.carte(w.global_position).distance_to(c) > 3.): teleporte.rpc(v.n, Transform3D(Basis(Vector3.UP, PI), c)); break
	jeu.joueur.lacet = 0.

# ------------------------------------------------------------------ a chaque image
func _physics_process(dt: float) -> void:
	var j := jeu.joueur; if j == null: return
	_heurte -= dt; var victimes: Array[Marcheur] = [j]; victimes.append_array(jeu.potes); if jeu.trafic != null: victimes.append_array(jeu.trafic.gens)
	for v in engins:   # etre renverse se decide chez celui qui prend le choc
		var s := v.vitesse.length(); if s < 2.6: continue
		for g in victimes:
			if g.monture != null or g.p.chute != null or g.siege != null: continue
			var q := v.global_transform.affine_inverse() * (g.global_position + Vector3(0, .4, 0)); var d: Vector3 = v.T.demi
			if absf(q.x) < d.x + .22 and absf(q.z) < d.z + .30 and q.y > 0. and q.y < 1.2 and (g.global_position - v.global_position).dot(v.vitesse) > 0.: g.p.tomber(v.vitesse * .9 + Vector3(0, 2.2 + s * .22, 0), v.vitesse.cross(Vector3.UP) * -.8); Son.bruit("bousculade", g.global_position, 1.); Son.bruit("tole", g.global_position, .35); jeu.choc(g.global_position, .6)
	_t -= dt
	if _t < 0. and not Reseau.seul(): _t = .04; for v in engins: if v.a_moi() and (v.pilote() != 0 or v.linear_velocity.length() > .05 or Engine.get_physics_frames() % 60 < 3): roule.rpc(v.n, v.ecrire())
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var l := engins.filter(func(v: Vehicule) -> bool: return v.phares and v.pilote() != 0 and not v.noyee); l.sort_custom(func(a: Vehicule, b: Vehicule) -> bool: return a.vue.origin.distance_squared_to(cam.global_position) < b.vue.origin.distance_squared_to(cam.global_position))
	for i in 4:
		var a := Vector4.ZERO; var d := Vector4(0, 0, 1, 0)
		if i < l.size(): var v: Vehicule = l[i]; var o := v.vue * Vehicule.V(v.infos.get("phares", [0, .68, .8] if v.deux else [0, .68, 1.75])); var z := (v.vue.basis.z - v.vue.basis.y * .13).normalized(); a = Vector4(o.x, o.y, o.z, 11. if v.deux else 16.); d = Vector4(z.x, z.y, z.z, 0)
		RenderingServer.global_shader_parameter_set("ph%d" % i, a); RenderingServer.global_shader_parameter_set("pd%d" % i, d)
	var j := jeu.joueur; if j == null: return
	if trajet > 0 and _parti and not engins[trajet - 1].pilote() in [0, Reseau.moi()]: trajet = 0   # descendre en route n'annule rien
	elif trajet > 0 and j.monture != null and _arrive(j.monture): trajet = 0; arrive.rpc()
	if trajet > 0 and not _parti and engins[trajet - 1].pilote() == Reseau.moi(): _parti = true; jeu.guide.vers(Monde.PORTAIL, "Chez %s" % Reseau.nom(1)); Reseau.ici.dit.emit("%s habite à %s de route. Suis les pancartes." % [Reseau.nom(1), jeu.voyage.monde.distance_dite(Voyage.carte(j.global_position))])
	if j.monture != null and j.p.chute != null: demander("descendre", j.monture.n)

func offres(q: Vector3) -> Array:
	var m := 1e9; var r := []
	for v in engins:
		var o := v.vue.origin; if not v.actif or o.distance_to(q) > 4.2: continue
		var h := o + Vector3(0, 1.25, 0)
		if v.renversee > 1.: if o.distance_to(q) < 2.6: return [.4, h, [["utiliser", "Remettre sur ses roues", demander.bind("remettre", v.n)]]]
		if v.noyee: return [.6, h, [["utiliser", "Appeler la dépanneuse", demander.bind("depanneuse", v.n)]]]
		for k in v.occupants.size():
			if v.occupants[k] != 0: continue
			var c := v.siege(k).origin; var d := Vector2(c.x - q.x, c.z - q.z).length(); if d > 1.55 or d >= m or absf(c.y - q.y) > 1.6: continue
			m = d; r = [d * .8, c + Vector3(0, .5, 0), [["utiliser", ("Conduire" if k == 0 else "Monter") if v.vitesse.length() < 1. else "Sauter à bord", demander.bind("monter", v.n, k)], ["choix2", "Changer la peinture", demander.bind("peindre", v.n, suivante(v.peinture))]] + ([["choix3", "Changer d'engin", demander.bind("modele", v.n, Catalogue.MODELES.keys().find(suivant(v.genre)))]] if v.n < LIBRES else []) if v.vide() else [["utiliser", "Conduire" if k == 0 else "Monter", demander.bind("monter", v.n, k)]]]
	return r
var _colle := 0.   # depuis combien de temps on accelere sans avancer
func conduire(j: Joueur) -> Array:   # au volant ou passager : ce qu'on peut faire
	var v := j.monture; if v == null: return []
	var l := [["utiliser", "Descendre" if v.vitesse.length() < 2. else "Sauter en marche", demander.bind("descendre", v.n)]]
	if j.place == 0:
		var s := Input.get_vector("gauche", "droite", "avancer", "reculer") if j.actif and not (Roue.ici != null and Roue.ici.ouverte) else Vector2.ZERO; var g := -s.y; if Manette.active: var t := Input.get_action_strength("agir") - Input.get_action_strength("pousser"); g = t if absf(t) > .05 else g
		v.gaz = clampf(g, -1., 1.) if not jeu.course.bloque() else 0.; v.braque = move_toward(v.braque, -s.x, get_process_delta_time() * (3.4 if s.x != 0. else 5.)); v.frein_main = j.actif and Input.is_action_pressed("sauter") or jeu.course.bloque() or jeu.rallye.bloque() and v.vitesse.length() < 3. or v.tire > 0.; v.klaxon = j.actif and Input.is_action_pressed("danser"); v.cabre = v.deux and j.actif and Input.is_action_pressed("courir")
		l.append(["danser", "Klaxonner", func() -> void: pass]); l.append(["choix2", "Éteindre les phares" if v.phares else "Allumer les phares", func() -> void: v.phares = not v.phares; Son.bruit("bouton", v.vue.origin, .6)])
		_colle = _colle + get_process_delta_time() if absf(v.gaz) > .3 and v.vitesse.length() < .7 else maxf(_colle - get_process_delta_time() * .4, 0.)
		if v.noyee: l.append(["choix3", "Appeler la dépanneuse", demander.bind("depanneuse", v.n)])
		elif _colle > 2.: l.append(["choix3", "Remettre sur la route", func() -> void: _colle = 0.; demander("depanneuse", v.n)])
		elif v.renversee > 1.: l.append(["choix3", "Remettre sur ses roues", demander.bind("remettre", v.n)])
		elif (jeu.course.e.ph == "" or jeu.course.e.fini) and v.vitesse.length() < 2.5 and jeu.course.sur_la_ligne(v): l.append(["choix3", "Lancer une course, deux tours", jeu.course.demander.bind("lancer")])
		elif jeu.course.inscrit() and not jeu.course.e.fini: l.append(["choix3", "Abandonner la course", jeu.course.demander.bind("abandon")])
		elif trajet > 0: l.append(["choix3", "Arriver tout de suite", sauter_trajet])
		elif v.turbo <= 0. and v.vitesse.length() < 1.5 and minf(Vector2(v.vue.origin.x + 31.1, v.vue.origin.z - 31.).length(), Vector2(v.vue.origin.x + 24.9, v.vue.origin.z - 31.).length()) < 4.2: l.append(["choix3", "Super plein, %d jetons" % PLEIN, func() -> void: if Catalogue.payer(PLEIN): demander("plein", v.n)])
	elif v.pilote() != 0:
		if j.place == 1 and not v.deux and v.vitesse.length() > 5.: l.append(["choix3", "Tirer le frein à main", func() -> void: if Time.get_ticks_msec() > _tire: _tire = Time.get_ticks_msec() + 5000; tire.rpc(v.n)])
	if jeu.livraison.a_bord() and float(jeu.livraison.e.reste) > 0. and j.place > 0: l.append(["choix2", "Piquer une frite", jeu.livraison.demander.bind("piquer")])
	l.append(["carte", "La carte", func() -> void: pass]); return l
var _tire := 0
@rpc("any_peer", "call_local", "reliable") func tire(i: int) -> void:   # le passager tire le frein a main ; le conducteur decouvre
	if i < 0 or i >= engins.size(): return
	var id := multiplayer.get_remote_sender_id(); id = Reseau.moi() if id == 0 else id; var v := engins[i]; if not id in v.occupants or v.pilote() == id or v.tire > -3.: return
	v.tire = .85; Son.bruit("accroche", v.vue.origin, 1.); jeu.emotion("rire", v.vue.origin); if v.pilote() == Reseau.moi(): Reseau.ici.dit.emit("%s a tiré le frein à main." % Reseau.nom(id)); Manette.vibre(.6, 1., .3)
