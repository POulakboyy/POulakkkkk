class_name Armes extends Node3D
## Gifles, battes et revolver. L'hote dit qui tient quoi et si le coup est valable ; chacun decide chez soi comment il tombe. Personne ne saigne : on vole, on voit des etoiles, on se releve.
const DEPART := [["batte", Vector3(-7.62, .03, -4.62), .5], ["batte", Vector3(7.62, .03, -3.9), -.6], ["revolver", Vector3(-5.24, 1.132, 3.05), .4]]
const PORTEE := {"gifle": 1.75, "batte": 2.3, "revolver": 32.}; const DELAI := {"gifle": 430, "batte": 560, "revolver": 330}; const COUPS := 6
var jeu: Jeu; var e := {"l": []}; var _o: Array[Node3D] = []; var _froid := {}; var _attend := 0.0; var _etoiles: Array = []; var _trous: Array[MeshInstance3D] = []; var _eclair: MeshInstance3D; var _trait: MeshInstance3D; var _t := 0.0; var _recus := 0.0; var _abri := 0.0; var _pris := 0.0
func _init(j: Jeu) -> void:
	jeu = j; name = "Armes"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for d: Array in DEPART: e.l.append({"g": d[0], "ou": d[1], "cap": d[2], "port": 0, "n": COUPS}); var o := batte() if d[0] == "batte" else revolver(); add_child(o); _o.append(o)
	_eclair = Objets.piece(_etoile(.075, .030, 7), Objets.matiere("vivant", {"teinte": Color("ffd27a"), "emission": 9.})); _eclair.visible = false; add_child(_eclair); _trait = Objets.piece(BoxMesh.new(), Objets.matiere("vivant", {"teinte": Color("ffe9b0"), "emission": 3.})); _trait.visible = false; add_child(_trait); _poser_tout()

# ------------------------------------------------------------------ les objets : la poignee est a l'origine, l'arme pointe vers +y
static func batte() -> Node3D:
	var n := Node3D.new(); n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, -.105], [.020, -.103], [.0225, -.094], [.020, -.086], [.0135, -.078], [.0128, .02]]), 20), Objets.matiere("vivant", {"teinte": Color("2b2320"), "rug": .9}))); n.add_child(Objets.piece(Objets.tourner(Objets.V([[.0126, .02], [.0140, .10], [.0190, .24], [.0275, .38], [.0325, .50], [.0335, .60], [.0315, .655], [.022, .676], [0, .682]]), 28), Objets.matiere("vivant", {"teinte": Color("c89558"), "rug": .34})))
	for y: float in [.30, .312]: n.add_child(Objets.piece(Objets.tourner(Objets.V([[.0232 + (y - .30) * .75, y], [.0236 + (y - .30) * .75, y + .003], [.0238 + (y - .30) * .75, y + .006]]), 24), Objets.matiere("vivant", {"teinte": Color("7a1f1c"), "rug": .5})))
	return n
static func revolver() -> Node3D:   # canon vers +y, crosse vers -z
	var n := Node3D.new(); var acier := Objets.matiere("vivant", {"teinte": Color("c2c6cc"), "rug": .22, "metal": 1.}); var bois := Objets.matiere("vivant", {"teinte": Color("5a2f1b"), "rug": .42})
	var c := Objets.piece(Objets.tourner(Objets.V([[0, .062], [.0065, .062], [.0065, .066], [.0118, .068], [.0112, .198], [.0125, .200], [.0125, .210], [.0068, .211], [.0068, .150], [0, .150]]), 20), acier); c.position.z = .030; n.add_child(c)
	var b := Objets.piece(Objets.tourner(Objets.V([[0, .004], [.0215, .004], [.0235, .008], [.0235, .050], [.0215, .056], [0, .056]]), 24), acier); b.position.z = .022; b.name = "barillet"; n.add_child(b)
	for i in 6: var a := TAU * i / 6.; var r := Objets.piece(Objets.tourner(Objets.V([[.0052, .010], [.0056, .014], [.0056, .050], [0, .0565]]), 8), Objets.matiere("vivant", {"teinte": Color("2a2b2e"), "rug": .4, "metal": 1.})); r.position = Vector3(cos(a) * .0205, 0, sin(a) * .0205); b.add_child(r)
	for d: Array in [[Vector3(.017, .082, .014), Vector3(0, .030, .003), acier], [Vector3(.013, .070, .010), Vector3(0, .030, .049), acier], [Vector3(.018, .016, .058), Vector3(0, -.004, .018), acier], [Vector3(.005, .016, .014), Vector3(0, -.008, .052), acier], [Vector3(.0035, .010, .007), Vector3(0, .202, .046), acier]]: var m := BoxMesh.new(); m.size = d[0]; var p := Objets.piece(m, d[2]); p.position = d[1]; n.add_child(p)
	var g := Objets.piece(Objets.tourner(Objets.V([[0, -.052], [.018, -.050], [.0215, -.040], [.0165, .0], [.0150, .034], [0, .036]]), 20), bois); g.rotation.x = PI / 2 + .30; g.position = Vector3(0, -.012, -.020); g.scale = Vector3(.72, 1., 1.05); n.add_child(g)
	var t := TorusMesh.new(); t.inner_radius = .0125; t.outer_radius = .0155; t.rings = 18; t.ring_segments = 6; var po := Objets.piece(t, acier); po.rotation.z = PI / 2; po.position = Vector3(0, .018, -.004); n.add_child(po)
	var g2 := Node3D.new(); n.scale = Vector3.ONE * 1.32; g2.add_child(n); return g2
static func _etoile(r: float, r2: float, n := 5) -> ArrayMesh:   # une etoile pleine, un peu bombee
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: float in [1., -1.]:
		for i in n * 2:
			var a := PI * i / n; var b := PI * (i + 1) / n; var p := Vector3(sin(a), cos(a), 0) * (r if i % 2 == 0 else r2); var q := Vector3(sin(b), cos(b), 0) * (r if i % 2 == 1 else r2)
			for v: Vector3 in ([Vector3(0, 0, r * .22 * f), p, q] if f < 0. else [Vector3(0, 0, r * .22 * f), q, p]): s.set_normal(Vector3(v.x, v.y, r * .6 * f).normalized()); s.add_vertex(v)
	return s.commit()

# ------------------------------------------------------------------ prendre, poser
func moi() -> int: return de(Reseau.moi())
func de(id: int) -> int:
	for i in e.l.size(): if e.l[i].port == id and id != 0: return i
	return -1
func genre_de(id: int) -> String: var i := de(id); return e.l[i].g if i >= 0 else ""
@rpc("any_peer", "call_local", "reliable") func demande(a: String, i: int, ou := Vector3.ZERO, cap := 0.) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	if i < 0 or i >= e.l.size() or not ou.is_finite() or not is_finite(cap): return
	var x: Dictionary = e.l[i]
	if a == "prendre" and x.port == 0 and de(id) < 0: x.port = id
	elif a == "poser" and x.port == id and ou.length() < Voyage.BORD: x.port = 0; x.ou = ou; x.cap = cap
	else: return
	etat.rpc(e.duplicate(true))
@rpc("authority", "call_local", "reliable") func etat(n: Dictionary) -> void:
	for i in mini(n.l.size(), e.l.size()):
		if n.l[i].port != e.l[i].port: Son.bruit("accroche" if n.l[i].g == "revolver" else "lance", _o[i].global_position if is_inside_tree() else Vector3.ZERO, .6)
	var avant := moi(); e = n; _poser_tout(); if moi() >= 0 and avant < 0 and jeu.mains.verre != null: jeu.mains.poser()
func lacher(id: int) -> void:
	var i := de(id); if i < 0: return
	var g := jeu.qui(id); e.l[i].port = 0; if g != null: e.l[i].ou = Voyage.r + _au_sol(g.global_position, e.l[i].g); e.l[i].cap = randf() * TAU
	else: e.l[i].ou = DEPART[i][1]
	etat.rpc(e.duplicate(true))
func _au_sol(q: Vector3, g: String) -> Vector3: var r := PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.3, 0), q + Vector3(0, -1.2, 0), 1); var h := get_world_3d().direct_space_state.intersect_ray(r); var y: float = h.position.y if not h.is_empty() else q.y; return Vector3(q.x, y + (.034 if g == "batte" else .018), q.z)
func _poser_tout() -> void:
	for i in e.l.size():
		var x: Dictionary = e.l[i]; if x.port != 0: continue
		var debout: bool = x.g == "batte" and (x.ou as Vector3).distance_to(DEPART[i][1]) < .05
		_o[i].transform = Transform3D(Basis(Vector3.UP, x.cap) * (Basis(Vector3.RIGHT, -.20) if debout else Basis(Vector3.RIGHT, PI / 2) if x.g == "batte" else Basis(Vector3.FORWARD, PI / 2)), Voyage.ici(x.ou) + (Vector3(0, .105, 0) if debout else Vector3.ZERO)); _o[i].visible = true
func offres(q: Vector3) -> Array:
	var i := moi(); var g := jeu.joueur; if i >= 0: return []
	if jeu.porte != 0: return []
	for k in e.l.size():
		var x: Dictionary = e.l[k]; if x.port != 0: continue
		var w := Voyage.ici(x.ou); var d := Vector2(q.x - w.x, q.z - w.z).length(); if d < 1.15 and absf(q.y - w.y) < 2.5: return [d, w + Vector3(0, .5 if x.g == "batte" else .22, 0), [["utiliser", "Prendre la batte" if x.g == "batte" else "Prendre le revolver", demander.bind("prendre", k)]]]
	return []
func demander(a: String, k: int) -> void: demande.rpc_id(1, a, k)
func ranger() -> void:   # on la pose devant soi
	var i := moi(); if i < 0: return
	var g := jeu.joueur; demande.rpc_id(1, "poser", i, Voyage.r + _au_sol(g.global_position + g.p.global_basis.orthonormalized().z * (g.epais + .3), e.l[i].g), g.cap + PI / 2)

# ------------------------------------------------------------------ frapper
func frapper(gifle := false) -> void:
	var j := jeu.joueur; if _attend > 0. or j.p.chute != null or jeu.au_billard: return
	var g := "gifle" if gifle or moi() < 0 else genre_de(Reseau.moi())
	if g != "gifle" and j.siege != null: g = "gifle"
	_attend = DELAI[g] / 1000. + .06; j.p.gesticuler({"gifle": 19, "batte": 20, "revolver": 21}[g]); var delai: float = {"gifle": .22, "batte": .27, "revolver": .02}[g]
	if g != "revolver" and j.siege == null: j.velocity += j.p.global_basis.orthonormalized().z * 1.1
	await get_tree().create_timer(delai).timeout
	if j != jeu.joueur or j.p.chute != null: return
	var o := j.cam.global_position; var d := -j.cam.global_basis.z
	if g == "revolver": o = j.p.monde(j.p.P[j.p.N.poitrine]) + Vector3(0, .12, 0); d = (_vise_point(j) - o).normalized()
	else: d = Vector3(d.x, 0, d.z).normalized() if j.siege != null else j.p.global_basis.orthonormalized().z
	coup.rpc_id(1, g, _cible(j, g, o, d), d)
func _vise_point(j: Joueur) -> Vector3:   # ce que montre le milieu de l'ecran
	var o := j.cam.global_position; var d := -j.cam.global_basis.z; var r := PhysicsRayQueryParameters3D.create(o, o + d * 40., 1); var h := get_world_3d().direct_space_state.intersect_ray(r); var l: float = o.distance_to(h.position) if not h.is_empty() else 40.
	for g: Marcheur in jeu.gens:
		if g == j: continue
		var t := _touche_corps(g, o, d); if t > .4 and t < l: l = t
	return o + d * l
static func _touche_corps(g: Marcheur, o: Vector3, d: Vector3) -> float:   # distance le long du rayon, ou -1
	var a := g.p.chute.centre() - Vector3(0, .1, 0) if g.p.chute != null else g.p.monde(g.p.P[0]) - Vector3(0, g.taille * .4, 0); var h := .3 if g.p.chute != null else maxf(g.p.monde(g.p.P[g.p.N.tete]).y + .12 - a.y, .3); var b := a + Vector3(0, h, 0); var c := Geometry3D.get_closest_points_between_segments(a, b, o, o + d * 40.); return o.distance_to(c[1]) if (c[0] as Vector3).distance_to(c[1]) < g.large + .06 else -1.
func _cible(j: Marcheur, g: String, o: Vector3, d: Vector3) -> int:
	var m := 1e9; var id := 0
	for x: Marcheur in jeu.gens:
		if x == j: continue
		var l := -1.
		if g == "revolver":
			l = _touche_corps(x, o, d); if l < 0. or not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * l, 1)).is_empty(): continue
		else:
			var v := x.global_position - j.global_position; v.y = 0; l = v.length(); if l > PORTEE[g] - .15 + x.large - .25 or v.normalized().dot(d) < (.45 if l > .8 else .1): continue
		if l < m: m = l; id = numero(x)
	return id
func numero(x: Marcheur) -> int: return Reseau.moi() if x == jeu.joueur else (x as Invite).id if x is Invite else -(x as Passant).num - Trafic.N0 if x is Passant else -jeu.potes.find(x) - 1
@rpc("any_peer", "call_local", "reliable") func coup(g: String, a: int, d: Vector3) -> void:   # l'hote verifie
	if not Reseau.maitre() or not g in PORTEE or not d.is_finite() or d.length() < .5: return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id; frappe_de(id, g, a, d.normalized())
func frappe_de(id: int, g: String, a: int, d: Vector3) -> void:
	var qui := jeu.qui(id); var t := Time.get_ticks_msec(); if qui == null or t < int(_froid.get(id, 0)): return
	_froid[id] = t + int(DELAI[g]) - 60; var i := de(id)
	if g != "gifle":
		if (i < 0 or e.l[i].g != g) and id > 0: return
		if g == "revolver" and i >= 0:
			if e.l[i].n <= 0: e.l[i].n = COUPS; _froid[id] = t + 1500; vide.rpc(id, true); return
			e.l[i].n -= 1; if e.l[i].n == 0: vide.rpc(id, false)
	var x := jeu.qui(a) if a != 0 else null
	if x == null or x == qui or x.global_position.distance_to(qui.global_position) > float(PORTEE[g]) + .7: a = 0
	touche.rpc(id, a, g, d)
	if a != 0: jeu.au_coup(id, a, g)
	if x != null and a != 0: jeu.emotion("rire", x.p.levres(), x)
@rpc("authority", "call_local", "reliable") func vide(id: int, recharge: bool) -> void:
	var g := jeu.qui(id); if g == null: return
	Son.bruit("recharge" if recharge else "clic_vide", g.p.monde(g.p.P[g.p.N.poitrine]), .9); if recharge and id == Reseau.moi(): _attend = 1.4; Reseau.ici.dit.emit("Tu recharges.")
@rpc("authority", "call_local", "reliable") func touche(id: int, a: int, g: String, d: Vector3) -> void:
	var qui := jeu.qui(id); var x := jeu.qui(a) if a != 0 else null; if qui == null: return
	var o := qui.p.monde(qui.p.P[qui.p.N.poitrine]); var la_bas := x.p.monde(x.p.P[x.p.N.tete]) if x != null else o + d
	if g == "revolver": _feu(qui, o, d, x)
	if x == null: return
	var fort: float = {"gifle": .5, "batte": 1., "revolver": .9}[g]; Son.bruit({"gifle": "claque", "batte": "coup_batte", "revolver": "coup_sourd"}[g], la_bas, 1.); jeu.choc(la_bas, fort * .7); etourdir(x, 3 if g == "gifle" else 5)
	if g == "gifle": for i in 5: jeu.fumee.souffler(la_bas + d * .1, d * randf_range(.4, 1.4) + Vector3(randf() - .5, randf() * .6, randf() - .5) * .6, .02, .5, .30)
	x.p.tete_y.v += 9. * signf(d.dot(x.p.global_basis.x) + .001) * fort; x.p.bousculer(d * 5. * fort)
	if x is Invite: return   # sa machine decide de la suite
	if x == jeu.joueur: _encaisser(g, d, id)
	else: _bot(x as Pote, g, d, qui)
func _encaisser(g: String, d: Vector3, de_: int) -> void:
	var j := jeu.joueur; j.secousse = maxf(j.secousse, .9 if g != "gifle" else .6); Manette.vibre(.5, 1., .3); _pris = 1.; _recus = _recus + (1. if g == "gifle" else 3.)
	if not Reglages.d.coups or _abri > 0. and _recus < 6. or j.siege != null or jeu.au_billard or jeu.mode != null and g == "gifle":
		if j.p.geste < 19: j.p.gesticuler(22)
	elif g != "gifle" or _recus >= 3.:
		voler(j, g, d); if jeu.mains.verre != null: jeu.mains.casser()
	else: j.pousse(d * 2.2, false); j.p.gesticuler(22)
	if Reseau.ici != null and de_ > 0: Carnet.d.coups_pris = int(Carnet.d.get("coups_pris", 0)) + 1
func voler(x: Marcheur, g: String, d: Vector3) -> void:
	if x.p.chute != null: return
	_recus = 0. if x == jeu.joueur else _recus; if x == jeu.joueur and jeu.mode != null: jeu.mode.quitter()
	var k := clampf(1.25 - (x.t.masse - 60.) * .004, .75, 1.3); var v: Vector3 = {"gifle": d * 3.0 + Vector3(0, 1.8, 0), "batte": d * 5.4 + Vector3(0, 3.4, 0), "revolver": d * 4.6 + Vector3(0, 2.3, 0)}[g] * k; x.p.tomber(v, d.cross(Vector3.UP) * -5. + Vector3(0, randf_range(-3., 3.), 0))
func _bot(x: Pote, g: String, d: Vector3, qui: Marcheur) -> void:
	if x.monture != null: x.p.gesticuler(22); x.vexe(qui, g); return
	if g != "gifle" and x.siege == null: voler(x, g, d)
	else: x.p.gesticuler(22); if x.siege == null: x.pousse(d * 2., false)
	x.vexe(qui, g)

# ------------------------------------------------------------------ ce qu'on voit
func _feu(qui: Marcheur, o: Vector3, d: Vector3, x: Marcheur) -> void:
	var m: Mains = qui.mains if qui is Invite or qui is Pote else jeu.mains; var bout: Vector3 = m.arme.global_transform * Vector3(0, .284, .040) if m.arme != null else o + d * .6; Son.bruit("coup_feu", bout, 1.3); var l := 30.; if x != null: l = maxf(bout.distance_to(x.p.monde(x.p.P[x.p.N.poitrine])) - .1, .2)
	else:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 40., 1 | 4))
		if not h.is_empty():
			l = bout.distance_to(h.position); if h.collider is RigidBody3D: (h.collider as RigidBody3D).apply_central_impulse(d * (h.collider as RigidBody3D).mass * 9.); Son.bruit("ballon", h.position, 1.)
			else: _trou(h.position, h.normal)
			for i in 7: jeu.fumee.souffler(h.position + h.normal * .02, (h.normal as Vector3) * randf_range(.3, 1.3) + Vector3(randf() - .5, randf() - .2, randf() - .5) * .8, .018, randf_range(.5, 1.1), .4)
	_eclair.global_transform = Transform3D(Basis.looking_at(-d, Vector3.UP.rotated(d, randf() * TAU)) if absf(d.y) < .98 else Basis(), bout + d * .04).scaled_local(Vector3.ONE * randf_range(.9, 1.4)); _eclair.visible = true; _trait.global_transform = Transform3D(Basis.looking_at(d) if absf(d.y) < .98 else Basis(), bout + d * l * .5).scaled_local(Vector3(.004, .004, l)); _trait.visible = true; _t = .055
	for i in 6: jeu.fumee.souffler(bout, d * randf_range(.3, 1.6) + Vector3(randf() - .5, randf() * .5, randf() - .5) * .3, .02, randf_range(.7, 1.6), .35)
	if qui == jeu.joueur: Manette.vibre(.3, 1., .14); jeu.joueur.secousse = maxf(jeu.joueur.secousse, .55); jeu.joueur.tangage = minf(jeu.joueur.tangage + .035, .75)
	for g: Marcheur in jeu.potes: (g as Pote).sursaute(bout)
func _trou(o: Vector3, n: Vector3) -> void:
	var t := Objets.piece(CylinderMesh.new(), Objets.matiere("vivant", {"teinte": Color("120d0a"), "rug": .95})); var c: CylinderMesh = t.mesh; c.top_radius = .011; c.bottom_radius = .014; c.height = .003; c.radial_segments = 9; c.rings = 0; add_child(t); t.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) if n.y > -.99 else Basis(Vector3.RIGHT, PI), o); _trous.append(t); if _trous.size() > 24: (_trous.pop_front() as Node).queue_free()
func etourdir(g: Marcheur, n: int) -> void:
	for x: Dictionary in _etoiles: if x.g == g: x.t = 0.; return
	var l: Array[MeshInstance3D] = []; for i in n: var s := Objets.piece(_etoile(.034, .015), Objets.matiere("vivant", {"teinte": Color("ffc83a"), "emission": 1.3, "rug": .4})); add_child(s); l.append(s)
	_etoiles.append({"g": g, "t": 0., "l": l, "d": 1.4 + n * .3})
func _process(dt: float) -> void:
	_attend = maxf(_attend - dt, 0.); _recus = maxf(_recus - dt * .28, 0.); _pris = maxf(_pris - dt * 2.2, 0.); _abri = 2.2 if jeu.joueur != null and jeu.joueur.p.chute != null else maxf(_abri - dt, 0.); _t -= dt
	if _t < 0.: _eclair.visible = false; _trait.visible = false
	for x: Dictionary in _etoiles.duplicate():
		x.t += dt
		if x.t > x.d or not is_instance_valid(x.g):
			for s: Node in x.l: s.queue_free()
			_etoiles.erase(x); continue
		var g: Marcheur = x.g; var c := g.p.os_monde("tete").origin + Vector3(0, .36 * g.p.ech, 0); var k := smoothstep(0., .15, x.t) * (1. - smoothstep(x.d - .35, x.d, x.t))
		for i in x.l.size(): var a: float = TAU * i / x.l.size() + x.t * 4.6; (x.l[i] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, a * 1.7), c + Vector3(cos(a) * .20, .03 * sin(a * 2.), sin(a) * .20) * g.p.ech).scaled_local(Vector3.ONE * maxf(k, .01))
	for i in e.l.size():   # chaque arme suit la main qui la tient
		var x: Dictionary = e.l[i]; var g := jeu.qui(x.port) if x.port != 0 else null
		for q: Marcheur in jeu.gens: var m: Mains = jeu.mains if q == jeu.joueur else q.get("mains"); if m != null and m.arme_i == i and q != g: m.desarmer()
		if g == null:
			if x.port != 0 or not _o[i].visible: _o[i].visible = x.port == 0
			continue
		var m2: Mains = jeu.mains if g == jeu.joueur else g.get("mains"); _o[i].visible = false; if m2 != null and m2.arme_i != i: m2.armer(x.g, i)
