class_name Bar extends Stand
## Derriere le comptoir : douze bouteilles, un verre, et des gens qui commandent. On verse soi-meme, puis le verre glisse sur le zinc jusqu'au client.
const Z := 1.9; const HAUT := 1.122; const OU := Vector3(-6.42, 0, Z); const XV := -5.70; const XB := -5.28; const PAS := .150; const XS := -5.13; const DEBIT := 4.6
static var ici: Bar
var bouteilles: Array[Node3D] = []; var verre: Node3D; var filet: MeshInstance3D; var servis := {}; var choix := 5.; var q := []; var glace := 0; var deco := 0; var melange := 0.; var ligne := 0; var penche := 0.; var verse := false; var _forme := ""; var _bruit := 0.; var _envoi := 0.; var _vu := {}; var _vu_t := 0.; var client := false; var _maison: Array = []; var _arrive := 5.; var _n := 0; var _remue := 0.; var _k := 5.; var _fini: Array = []
func _init(j: Jeu) -> void:
	super(j, "Bar"); ici = self; e.c = []; e.s = []; vider()
	for i in Boisson.INGR.size(): var b := Objets.bouteille(i); b.transform = Transform3D(_tourne(i), _rang(i)); add_child(b); bouteilles.append(b)
	filet = Objets.piece(Objets.tourner(Objets.V([[.0030, 0], [.0042, 1.]]), 10), Objets.matiere("vivant", {"teinte": Color.WHITE, "rug": .1, "emission": .25}).duplicate()); filet.visible = false; add_child(filet)
func _rang(i: int) -> Vector3: return Vector3(XB + .035 * absf(i - 5.5) / 5.5, HAUT, Z + (i - 5.5) * PAS)
func _tourne(i: int) -> Basis: return Basis(Vector3.UP, atan2(_rang(i).z - Z, 1.05) * -.9)   # l'etiquette face a celui qui sert
func ou() -> Vector3: return OU
func titre() -> String: return "Le bar"
func places_max() -> int: return 1
func vider() -> void: q = []; q.resize(Boisson.INGR.size()); q.fill(0.); glace = 0; deco = 0; melange = 0.; penche = 0.; verse = false
func sans_habitues() -> void:   # les habitues repartent avec leur commande
	_maison = _maison.filter(func(m: Array) -> bool: return m[0] > 0); e.c = e.c.filter(func(c: Dictionary) -> bool: return c.id > 0); envoyer()
func total() -> float: return q.reduce(func(a: float, b: float) -> float: return a + b, 0.)
func fiches() -> Array:   # ce qu'on peut preparer : les commandes d'abord, puis toute la carte, puis a son idee
	var l: Array = (e.c as Array).map(func(c: Dictionary) -> Array: return [c.r, c.id]); for r in Boisson.RECETTES.size(): l.append([r, 0])
	l.append([Boisson.RECETTES.size(), 0]); return l
func fiche() -> Array: var l := fiches(); return l[posmod(ligne, l.size())]
func boisson() -> Dictionary: var r: int = fiche()[0]; return Boisson.faire(q, Boisson.RECETTES[r][1] if r < Boisson.RECETTES.size() else 1, glace, deco, melange, r)
# ------------------------------------------------------------------ s'approcher
func service(p: Vector3) -> Array:
	var devant := absf(p.x + 4.5) < 1.0 and p.z > -1.6 and p.z < 4.2; var derriere := absf(p.x + 6.55) < .85 and p.z > -1.6 and p.z < 4.2; if not devant and not derriere: return []
	var m := jeu.mains; var libre_ := m.verre == null or m.niveau < .1; var k := -1; var d := 1.1
	if libre_: for i in e.s.size(): var x: Dictionary = e.s[i]; var n := absf(p.z - x.z) - (.5 if x.id == Reseau.moi() else 0.); if n < d and (x.id >= 0 or not Reseau.seul()): d = n; k = i
	if k >= 0: var x: Dictionary = e.s[k]; return [.05, Vector3(XS, HAUT + .30, x.z), [["utiliser", "Prendre %s" % _article(Boisson.lire(x.c)), comptoir.rpc_id.bind(1, "prend", x.n)]]]
	var biere := ["choix2", "Une bière", func() -> void: jeu.armes.ranger(); m.servir()]
	if derriere: return [.60, Vector3(-5.6, 1.45, p.z), [["utiliser", "Préparer un verre", demander.bind("entrer")]] + ([biere] if libre_ else [])] if e.l.is_empty() else []
	if not libre_: return []
	if e.c.any(func(c: Dictionary) -> bool: return c.id == Reseau.moi()): return [.62, Vector3(-5.35, 1.42, p.z), [["choix2", "Une bière en attendant", biere[2]]]]
	return [.62, Vector3(-5.35, 1.42, p.z), [["utiliser", "Commander", ouvrir_carte], biere]]
static func _article(d: Dictionary) -> String: var n := Boisson.nom(d); return n[0].to_lower() + n.substr(1) if n.begins_with("Un") else "le " + n[0].to_lower() + n.substr(1) if d.r != 6 and d.r != 3 else "le " + n
func ouvrir_carte() -> void: client = true; ligne = 0; super.prendre(); jeu.joueur.vise = false
# ------------------------------------------------------------------ prendre et rendre le comptoir
var _nc := 0   # commandes en cours : si l'une arrive ou s'en va pendant qu'on verse, on reste sur la meme fiche
func prendre() -> void:
	client = false; vider(); ligne = 0; _nc = e.c.size(); super(); var j := jeu.joueur; j.aller(Transform3D(Basis(Vector3.UP, PI / 2), OU)); j.p.visible = false; if jeu.mains.verre != null: jeu.mains.poser()
	for g in jeu.potes: if g.role == "bar": g.poste = Transform3D(Basis(Vector3.UP, PI / 2 - .5), Vector3(-6.5, 0, -.35))
func quitter() -> void:
	var c := client; super(); jeu.joueur.p.visible = true; client = false
	if not c: vider(); demander("sortir"); for g in jeu.potes: if g.role == "bar": g.poste = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-6.55, 0, .9))
func patienter() -> void: pass
func jouer(dt: float) -> void:
	var haut := int(Input.is_action_just_pressed("reculer")) - int(Input.is_action_just_pressed("avancer")); if client: _choisir_carte(haut); return
	if e.c.size() != _nc and ligne >= _nc and total() >= .1: ligne = maxi(ligne + e.c.size() - _nc, 0)
	_nc = e.c.size()
	var j := jeu.joueur; j.p.vitesse = Vector3.ZERO; j.p.au_sol = true; j.cam.global_position = j.cam.global_position.lerp(Vector3(-6.36, 1.66, Z), 1. - exp(-dt * 7.)); j.cam.global_basis = j.cam.global_basis.slerp(Basis.looking_at(Vector3(1., -.40, 0)), 1. - exp(-dt * 7.)).orthonormalized()
	if haut != 0 and total() < .1: ligne = posmod(ligne + haut, fiches().size()); glace = 0; deco = 0; Son.bruit("carte", verre_ou(), .4)
	if not verse:
		choix = clampf(choix + jeu.souris.x * .010 * Reglages.d.souris / 5. + (int(Input.is_action_just_pressed("droite")) - int(Input.is_action_just_pressed("gauche"))) + (int(Input.is_action_just_pressed("zoom_moins")) - int(Input.is_action_just_pressed("zoom_plus"))), -.4, 11.4)
		if roundi(choix) != roundi(_k): Son.bruit("verre_pose", _rang(roundi(choix)), .22)
	_k = choix; var c: float = Boisson.VERRES[_type()]; var i := roundi(choix); verse = Input.is_action_pressed("agir"); penche = move_toward(penche, 1. if verse else 0., dt * 4.2)
	if penche > .82 and verse and total() < c:
		q[i] = q[i] + minf(DEBIT * (.35 if i == Boisson.PIQUANT else 1.) * dt, c - total()); melange = maxf(melange - dt * .5, 0.); if _bruit < 0.: _bruit = .85; Son.bruit("verse", verre_ou(), .5)
	elif penche > .9 and verse and _bruit < 0.: _bruit = .35; Son.bruit("goutte", verre_ou(), .5)
	_bruit -= dt; _remue = maxf(_remue - dt * 4., 0.)
	if Input.is_action_just_pressed("choix1") and glace < 3: glace += 1; Son.bruit("glacon", verre_ou(), .7)
	elif Input.is_action_just_pressed("choix2"): deco = (deco + 1) % 4; Son.bruit("effleure", verre_ou(), .5)
	if Input.is_action_pressed("pousser") and total() > 1.: melange = minf(melange + dt * .9, 1.); _remue = 1.; if fmod(Time.get_ticks_msec() / 1000., .55) < dt: Son.bruit("melange", verre_ou(), .5)
	if Input.is_action_just_pressed("choix3") and total() > 1.: envoyer_verre()
	elif Input.is_action_just_pressed("ranger") and (total() > .1 or glace > 0): vider(); Son.bruit("verse", verre_ou(), .5)
	if Input.is_action_just_pressed("tomber"): quitter()
	_envoi -= dt; if _envoi < 0. and not Reseau.seul(): _envoi = .1; montrer.rpc([i, penche, Boisson.coder(boisson()), total() / c, _remue])
func _type() -> int: var r: int = fiche()[0]; return Boisson.RECETTES[r][1] if r < Boisson.RECETTES.size() else 1
func verre_ou() -> Vector3: return Vector3(XV, HAUT + .05, Z)
func envoyer_verre() -> void:
	var f := fiche(); var n := Boisson.note(q, glace, deco, melange, f[0]); comptoir.rpc_id(1, "sert", [Boisson.coder(boisson()), n, f[1]]); Son.bruit("carte_glisse", verre_ou(), .8); jeu.joueur.p.gesticuler(6); vider(); ligne = 0
func _choisir_carte(d: int) -> void:
	if d != 0: ligne = posmod(ligne + d, Boisson.RECETTES.size()); Son.bruit("carte", jeu.joueur.global_position + Vector3.UP, .4)
	if Input.is_action_just_pressed("utiliser") and actif: comptoir.rpc_id(1, "veut", ligne); jeu.joueur.p.gesticuler(5); quitter()
	elif Input.is_action_just_pressed("tomber"): quitter()
@rpc("any_peer", "unreliable_ordered") func montrer(v: Array) -> void:
	if e.l.is_empty() or multiplayer.get_remote_sender_id() != e.l[0] or v.size() != 5 or not (v[0] is int and v[1] is float and v[2] is PackedByteArray and v[3] is float and v[4] is float): return
	_vu = {"i": clampi(v[0], 0, 11), "p": clampf(v[1], 0., 1.), "d": Boisson.lire(v[2]), "n": clampf(v[3], 0., 1.), "r": v[4]}; _vu_t = .6
# ------------------------------------------------------------------ chez l'hote : commandes, verres poses, pourboires
@rpc("any_peer", "call_local", "reliable") func comptoir(a: String, v: Variant) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	match a:
		"veut": if v is int and v >= 0 and v < Boisson.RECETTES.size(): _commande(id, v)
		"sert": if id in e.l and v is Array and v.size() == 3 and v[0] is PackedByteArray and v[0].size() == 7 and (v[1] is float or v[1] is int) and v[2] is int: _poser(v[0], clampf(v[1], 0., 1.), v[2], id)
		"prend": for x: Dictionary in e.s: if x.n == v: e.s.erase(x); tiens.rpc_id(id, x.c, x.q, x.par); envoyer(); return
func _commande(id: int, r: int) -> void:
	if e.c.any(func(c: Dictionary) -> bool: return c.id == id): return
	e.c.append({"id": id, "r": r}); if e.l.is_empty(): _maison.append([id, r, 3.4]); for g in jeu.potes: if g.role == "bar": g.p.gesticuler(10)
	envoyer()
func _poser(c: PackedByteArray, n: float, pour: int, par: int) -> void:
	var k := -1; for i in e.c.size(): if e.c[i].id == pour: k = i
	var id: int = pour if k >= 0 else 0; var g := jeu.qui(id) if id != 0 else null; var z := clampf(g.global_position.z, -1.1, 3.5) if g != null else Z + randf_range(-.25, .25); if k >= 0: e.c.remove_at(k)
	while e.s.any(func(x: Dictionary) -> bool: return absf(x.z - z) < .12): z += .13
	_n += 1; e.s.append({"n": _n, "c": c, "z0": Z if par != 0 else .9, "z": z, "id": id, "q": n, "par": par}); if e.s.size() > 7: e.s.pop_front()
	envoyer()
	if par != 0 and id != 0 and id != par and n > .3: var t := roundi(10. + 40. * n) / (2 if id < 0 else 1); _payer(par, t); jeu.defis.compte(par, "servis")
	if id < 0: _fini.append([id, _n, 1.6])
func _payer(id: int, n: int) -> void:
	if Reseau.ici.membres.has(id): Reseau.ici.membres[id].jetons = int(Reseau.ici.membres[id].jetons) + n
	if id == Reseau.moi(): pourboire(n)
	else: pourboire.rpc_id(id, n)
@rpc("authority", "reliable") func pourboire(n: int) -> void: Carnet.gagner(n); Carnet.d.verres = int(Carnet.d.get("verres", 0)) + 1; Carnet.ecrire(); Son.bruit("jetons", verre_ou(), .7); Reseau.ici.dit.emit("Pourboire : %d jetons." % n)
@rpc("authority", "call_local", "reliable") func tiens(c: PackedByteArray, n: float, par: int) -> void:
	jeu.armes.ranger(); jeu.mains.servir(Boisson.lire(c)); jeu.joueur.p.gesticuler(7)
	if par != 0 and par != Reseau.moi(): Reseau.ici.dit.emit("%s par %s : %s." % [Boisson.nom(Boisson.lire(c)), Table.nom_de(par), avis(n)])
static func avis(n: float) -> String: return "parfait" if n > .88 else "très bon" if n > .7 else "buvable" if n > .45 else "imbuvable"
func traiter(_id: int, _a: String, _v: Variant) -> void: pass
func sortie(id: int) -> void:
	e.c = e.c.filter(func(c: Dictionary) -> bool: return c.id != id or jeu.invites.has(id) or id == Reseau.moi()); super(id)
	for c: Dictionary in e.c: if e.l.is_empty() and c.id > 0 and not _maison.any(func(m: Array) -> bool: return m[0] == c.id): _maison.append([c.id, c.r, 2.5])
func recu(_a: Dictionary) -> void:   # les verres poses sur le comptoir
	var la := {}; for x: Dictionary in e.s:
		la[x.n] = true; if servis.has(x.n): continue
		var n := Objets.cocktail(Boisson.lire(x.c)); Objets.remplir(n, 1.); n.position = Vector3(XS, HAUT + _pied(Boisson.lire(x.c).v), x.z0); add_child(n); servis[x.n] = [n, x.z0, x.z, 0.]; Son.bruit("carte_glisse", n.position, .7)
	for k: int in servis.keys(): if not la.has(k): servis[k][0].queue_free(); servis.erase(k)
static func _pied(v: int) -> float: return [.075, .080, .052, .085][v]
# ------------------------------------------------------------------ chaque image
func _process(dt: float) -> void:
	for k: int in servis:
		var x: Array = servis[k]; if x[3] >= 1.: continue
		x[3] = minf(x[3] + dt / (.55 + .22 * absf(x[2] - x[1])), 1.); var u := 1. - pow(1. - x[3], 3.); x[0].position.z = lerpf(x[1], x[2], u); x[0].position.x = lerpf(XV if x[3] < .25 else XS, XS, smoothstep(0., .3, x[3])); x[0].rotation.x = -signf(x[2] - x[1]) * .10 * (1. - u) * sin(minf(x[3] * 9., PI)); if x[3] >= 1.: Son.bruit("verre_pose", x[0].position, .6)
	_vu_t -= dt; var moi := actif and not client; var ami: bool = not moi and _vu_t > 0. and not e.l.is_empty(); var i := roundi(choix) if moi else int(_vu.get("i", -1)) if ami else -1; var pen := penche if moi else float(_vu.get("p", 0.)) if ami else 0.
	if moi or ami:
		var d: Dictionary = boisson() if moi else _vu.d; var n: float = total() / Boisson.VERRES[_type()] if moi else _vu.n; var f := str([d.v, d.g, d.d, d.r])
		if f != _forme or verre == null:
			_forme = f
			if verre != null: verre.queue_free()
			verre = Objets.cocktail(d); add_child(verre)
		if d.v != 0: Objets.teinter(verre, d)
		var s: float = _remue if moi else _vu.r; var t := Time.get_ticks_msec() / 1000.; verre.position = Vector3(XV + sin(t * 31.) * .010 * s, HAUT + _pied(d.v), Z + cos(t * 27.) * .010 * s); verre.rotation = Vector3(cos(t * 27.) * .10 * s, 0, sin(t * 31.) * .10 * s); Objets.remplir(verre, n)
		var b := bouteilles[i]; var h: float = b.get_meta("h"); var bord := Vector3(XV, HAUT + _pied(d.v) * 2. + .035, Z + .012); var a := lerpf(.25, 2.02, smoothstep(.35, 1., pen)); var haut := Vector3(0, cos(a), -sin(a)); var but := Transform3D(Basis(Vector3.RIGHT, -a), bord - haut * h); var rep := Transform3D(_tourne(i), _rang(i) + Vector3(-.03, .035, 0)); var u := smoothstep(0., .6, pen)
		var o := rep.origin.lerp(but.origin, u) + Vector3(0, sin(PI * u) * .06, 0); b.transform = b.transform.interpolate_with(Transform3D(rep.basis.slerp(but.basis, u), o), 1. - exp(-dt * 24.))
		filet.visible = pen > .82 and n < 1.
		if filet.visible: var y0 := HAUT + .018 + (_pied(d.v) * 2. - .03) * n; var y1 := bord.y - .004; filet.position = Vector3(XV, y0, bord.z); filet.scale = Vector3(1. + .15 * sin(t * 40.), maxf(y1 - y0, .005), 1.); (filet.material_override as ShaderMaterial).set_shader_parameter("teinte", Boisson.INGR[i][1])
	else: filet.visible = false; if verre != null: verre.queue_free(); verre = null
	for k in bouteilles.size(): if k != i: bouteilles[k].transform = bouteilles[k].transform.interpolate_with(Transform3D(_tourne(k), _rang(k)), 1. - exp(-dt * 12.))
	if Reseau.maitre(): _tenir_le_bar(dt)
func _tenir_le_bar(dt: float) -> void:
	for m: Array in _maison:
		m[2] -= dt; if m[2] < 0.: if e.l.is_empty(): _poser(Boisson.coder(Boisson.recette(m[1])), .9, m[0], 0)
	_maison = _maison.filter(func(m: Array) -> bool: return m[2] >= 0. and e.l.is_empty())
	for f: Array in _fini:
		f[2] -= dt; if f[2] > 0.: continue
		var g: Pote = jeu.qui(f[0]); for x: Dictionary in e.s: if x.n == f[1]:
			e.s.erase(x); envoyer(); if g != null: g.mains.servir(Boisson.lire(x.c)); g.mains.boire(); var n: float = x.q; get_tree().create_timer(2.6).timeout.connect(func() -> void: if is_instance_valid(g) and g.is_inside_tree(): g.p.gesticuler(10 if n > .7 else 2 if n > .45 else 12 if n > .25 else 9))
			get_tree().create_timer(4.6).timeout.connect(func() -> void: if is_instance_valid(g) and g.is_inside_tree(): g.poste = null; if g.has_meta("chaise"): g._vers = g.get_meta("chaise"); g._depuis = 0.)
			break
	_fini = _fini.filter(func(f: Array) -> bool: return f[2] > 0.)
	if not Reseau.seul(): return
	if e.l.is_empty():   # plus personne derriere : ceux qui attendaient repartent
		for c: Dictionary in (e.c as Array).duplicate(): if c.id < 0: e.c.erase(c); var g: Pote = jeu.qui(c.id); if g != null: g.poste = null; if g.has_meta("chaise"): g._vers = g.get_meta("chaise"); g._depuis = 0.
		return
	_arrive -= dt; if _arrive > 0. or e.c.size() >= 2: return
	_arrive = randf_range(9., 16.); var l: Array = range(jeu.potes.size()).filter(func(k: int) -> bool: var g: Pote = jeu.potes[k]; return g.role in ["balade", "canape", "poker"] and g.poste == null and not g._invite and g._vers == null and g.p.chute == null); if l.is_empty(): return
	var k: int = l.pick_random(); var g: Pote = jeu.potes[k]; if g.siege != null: g.set_meta("chaise", g.siege)
	var z := 2.75 if e.c.any(func(c: Dictionary) -> bool: return c.get("z", 0.) < 2.) else 1.72; if g.mains.verre != null: g.mains.poser()
	g.poste = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-4.66, 0, z)); e.c.append({"id": -k - 1, "r": randi() % Boisson.RECETTES.size(), "z": z}); envoyer(); Son.bruit("clochette", Vector3(-5.2, 1.2, z), .5)
# ------------------------------------------------------------------ la fiche
func panneau() -> Dictionary:
	if not actif: return {}
	if client: return {"titre": "La carte", "lignes": range(Boisson.RECETTES.size()).map(func(r: int) -> Array: return [Boisson.RECETTES[r][0], "" if Boisson.alcoolisee(r) else "sans alcool", r == ligne]), "txt": "", "bas": "", "touches": [[Jeu.paire("avancer", "reculer"), "choisir"], [Jeu.touche("utiliser"), "Commander"]], "sortir": "Rien, merci"}
	var f := fiche(); var r: int = f[0]; var l := []; var i := roundi(choix); var t := [[Jeu.touche("agir"), "Verser"]]; if glace < 3: t.append([Jeu.touche("choix1"), "Glaçon"])
	t.append([Jeu.touche("choix2"), "Décor"]); if total() > 1.: t.append_array([[Jeu.touche("pousser"), "Mélanger"], [Jeu.touche("ranger"), "Vider"], [Jeu.touche("choix3"), "Servir"]])
	if total() < .1: t.push_front([Jeu.paire("avancer", "reculer"), "autre fiche"])
	if r < Boisson.RECETTES.size():
		var x: Array = Boisson.RECETTES[r]; for k: int in x[2]: l.append([Boisson.INGR[k][0], "%s / %d cl" % [str(snappedf(q[k], .1)).replace(".", ","), x[2][k]], k == i])
		if x[3] > 0: l.append(["Glaçons", "%d / %d" % [glace, x[3]], false])
		if x[4] > 0: l.append([["", "Menthe", "Rondelle", "Ombrelle"][x[4]], "oui" if deco == x[4] else "non", false])
		if x[5]: l.append(["Bien mélanger", "%d %%" % (melange * 100.), false])
	else: for k in q.size(): if q[k] > 0.: l.append([Boisson.INGR[k][0], "%s cl" % str(snappedf(q[k], .1)).replace(".", ","), k == i])
	if l.is_empty(): l.append(["Verse ce que tu veux", "", false])
	return {"titre": Boisson.RECETTES[r][0] if r < Boisson.RECETTES.size() else "À ton idée", "lignes": l, "txt": "Pour %s" % Table.nom_de(f[1]) if f[1] != 0 else "", "bas": "", "touches": t, "pres": [_rang(i) + Vector3(0, .45, 0), Boisson.INGR[i][0]] if penche < .1 else [verre_ou() + Vector3(0, -.12, -.16), "%d cl" % int(q[i])], "sortir": "Quitter le bar"}
