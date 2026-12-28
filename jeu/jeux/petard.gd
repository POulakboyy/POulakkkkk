class_name Petard extends Stand
## La patate chaude, dans toute la villa : un petard allume passe de main en main au contact. Quand il saute, celui qui le tient vole.
const OU := Vector3(-5.22, 1.146, 4.0)
var objet: Node3D; var _boum := 0.0; var _froid := 0.0; var _meche := 0.0; var _pause := 0.0; var _ma := 0.0; var _bout: MeshInstance3D
func _init(j: Jeu) -> void:
	super(j, "Petard"); objet = Node3D.new(); add_child(objet); objet.add_child(Objets.piece(Objets.tourner(Objets.V([[0, -.055], [.022, -.055], [.024, -.052], [.024, .052], [.022, .055], [.006, .055], [.004, .050], [0, .050]]), 24), Objets.matiere("vivant", {"teinte": Color("a3241c"), "rug": .55})))
	for y: float in [-.034, .034]: var a := Objets.piece(Objets.tourner(Objets.V([[.0243, -.007], [.0247, 0], [.0243, .007]]), 24), Objets.matiere("vivant", {"teinte": Color("d9b04a"), "rug": .35, "metal": 1.})); a.position.y = y; objet.add_child(a)
	objet.add_child(Objets.piece(Objets.tourner(Objets.V([[.0025, .05], [.0018, .085], [0, .086]]), 8), Objets.matiere("vivant", {"teinte": Color("d8c9a4"), "rug": .9}))); _bout = Objets.piece(Objets.tourner(Objets.V([[0, .083], [.005, .087], [0, .093]]), 8), Objets.matiere("vivant", {"teinte": Color("ffb030"), "emission": 5.})); objet.add_child(_bout); neuf(); _poser()
func ou() -> Vector3: return jeu.joueur.global_position
func titre() -> String: return "Le pétard"
func neuf() -> void: e.qui = 0; e.v = []; e.fini = false
func _poser() -> void: objet.position = OU; objet.rotation = Vector3(PI / 2, .6, 0); objet.visible = true; _bout.visible = false
func en_jeu() -> bool: return e.qui != 0
func offres(q: Vector3) -> Array:
	var d := Vector2(q.x - OU.x, q.z - OU.z).length(); if d > 1.15 or en_jeu(): return []
	return [d * .4, OU + Vector3(0, .22, 0), [["utiliser", "Allumer le pétard" if not Reseau.seul() else "Le pétard se joue à deux ou plus", func() -> void: if not Reseau.seul(): allumer.rpc_id(1)]]]
@rpc("any_peer", "call_local", "reliable") func allumer() -> void:
	if not Reseau.maitre() or en_jeu() or Reseau.seul(): return
	e.l = Reseau.ici.membres.keys(); e.v = e.l.duplicate(); e.fini = false; e.txt = "Le pétard est allumé. Touche quelqu'un pour le passer."; _manche(e.v.pick_random())
func _manche(id: int) -> void: e.qui = id; _boum = randf_range(13., 27.); _froid = 1.6; envoyer()
@rpc("any_peer", "call_local", "reliable") func passer(a: int) -> void:
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	if Reseau.maitre() and id == e.qui and a in e.v and a != id and _froid < 0.: var x: Marcheur = jeu.qui(id); var y: Marcheur = jeu.qui(a); if x != null and y != null and x.global_position.distance_to(y.global_position) < 2.4: e.qui = a; _froid = .9; e.txt = "%s le passe à %s." % [Table.nom_de(id), Table.nom_de(a)]; envoyer()
func sortie(id: int) -> void:
	if not id in e.l: return
	e.l.erase(id); e.v.erase(id)
	if en_jeu():
		if e.v.size() < 2: _fin()
		elif e.qui == id: _manche(e.v.pick_random())
	else: envoyer()
@rpc("authority", "call_local", "reliable") func saute(id: int) -> void:
	var g: Marcheur = jeu.qui(id); var o := objet.global_position; Son.bruit("boum", o, 1.2); Son.bruit("rire", o, .6); jeu.choc(o, 1.)
	for i in 26: jeu.fumee.souffler(o, Vector3(randf() - .5, randf() * .9, randf() - .5) * 3.2, .10, randf_range(1.2, 2.6), .5)
	if g != null and not g is Invite: g.lever_si_assis(); if jeu.mode != null: jeu.mode.quitter()
	if g != null and not g is Invite and g.p.chute == null: g.p.tomber(Vector3(randf() - .5, 0, randf() - .5).normalized() * 3.4 + Vector3(0, 5.2, 0), Vector3(randf() - .5, randf() - .5, randf() - .5) * 9.)
	for b in jeu.ballons: var d := b.global_position - o; if d.length() < 3.: b.apply_central_impulse(d.normalized() * b.mass * 5. / maxf(d.length(), .6))
func _fin() -> void:
	e.qui = 0; if e.v.size() == 1: e.l = e.l.filter(func(x: int) -> bool: return Reseau.ici.membres.has(x)); gagnant(e.v[0], "Pétard")
	else: neuf(); envoyer()
func _process(dt: float) -> void:
	if not en_jeu(): return
	_froid -= dt; var g: Marcheur = jeu.qui(e.qui); if g == null: return
	var h := g.p.monde(g.p.P[g.p.N.tete]) + Vector3(0, .34 * g.p.ech, 0); objet.global_position = objet.global_position.lerp(h, 1. - exp(-dt * 14.)); objet.rotation = Vector3(.3 * sin(g.p.temps * 5.), g.p.temps * 2., .3); _bout.visible = true; _meche -= dt; _ma -= dt
	if _meche < 0.: _meche = .05; jeu.fumee.souffler(objet.global_transform * Vector3(0, .09, 0), Vector3(randf() - .5, .8, randf() - .5) * .3, .010, .8, .4)
	if _ma < 0.: _ma = .42; Son.bruit("tic", objet.global_position, .55)
	if e.qui == Reseau.moi() and _froid < 0.:
		for id: int in jeu.invites: var o: Invite = jeu.invites[id]; if id in e.v and o.global_position.distance_to(g.global_position) < g.large + o.large + .42: _froid = .5; passer.rpc_id(1, id); g.p.gesticuler(6); Son.bruit("pouce", g.global_position, .6); break
	if Reseau.maitre():
		_boum -= dt
		if _boum < 0.:
			var q: int = e.qui; saute.rpc(q); e.v.erase(q); e.txt = "%s a sauté." % Table.nom_de(q)
			if e.v.size() < 2: _fin()
			else: _manche(e.v.pick_random())
func recu(_a: Dictionary) -> void: if not en_jeu(): _poser()
func panneau() -> Dictionary:
	if e.txt == "" or not en_jeu() and not e.fini: return {}
	return {"titre": "", "lignes": [], "txt": "Tu as le pétard, passe-le !" if e.qui == Reseau.moi() else e.txt, "bas": "", "alerte": e.qui == Reseau.moi()}
