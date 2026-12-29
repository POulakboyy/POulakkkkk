class_name Maison extends Stand
## Chez soi : les objets qu'on pose, les couleurs qu'on choisit, le nom sur la plaque. La maison est celle de l'hote ; un invite peut se servir de tout, et offrir un objet.
const HUMEURS := ["ff8a3c", "ff4f86", "5aa8ff", "7ddc6a", ""]; const LOIN := 4.2; const TABLEAU := Vector3(.62, 1.39, 4.985)
class Meuble extends Node3D:
	var id := ""; var uid := 0; var corps: Node3D; var bloc: StaticBody3D; var ombre: MeshInstance3D; var etat := 0; var t := 0.; var genre := ""; var tourne := 0.; var saut := Ressort.new(170., 9.); var qui := 0
var objets := {}; var _base := -1; var _fantome: Node3D = null; var _cle := ""; var _rond: MeshInstance3D; var onglet := 0; var ligne := 0; var _tour := 0.; var _bouge := 0; var _pose := Transform3D(); var _ok := false; var _essai := {}; var _bon: Dictionary = {}; var _assis := {}
func _init(j: Jeu) -> void: super(j, "Maison"); libre_service = true; e = chez_moi()
func places_max() -> int: return 0
func ou() -> Vector3: return TABLEAU
func _ready() -> void:
	_base = jeu.sieges.size(); var t := Catalogue.modele("tableau"); t.position = TABLEAU; t.rotation.y = PI; add_child(t)
	var tm := TorusMesh.new(); tm.inner_radius = .93; tm.outer_radius = 1.; tm.rings = 48; tm.ring_segments = 6; _rond = Objets.piece(tm, Objets.matiere("vivant", {"teinte": Color("ffe2a0"), "emission": 1.4}).duplicate()); _rond.visible = false; add_child(_rond); recu(e)

# ------------------------------------------------------------------ ce qui est garde, ce qui est partage
func chez_moi() -> Dictionary:
	var o := {}; for i in (Carnet.d.chez_moi as Array).size(): var x: Array = Carnet.d.chez_moi[i]; if x.size() >= 4 and Catalogue.OBJETS.has(x[0]) and x[1] is Transform3D: o[i + 1] = x.duplicate()
	return {"l": [], "t": 0, "txt": "", "fini": false, "o": o, "c": Carnet.d.couleurs.duplicate(), "n": Reglages.d.prenom}
func neuf() -> void: if Reseau.maitre(): e = chez_moi()
func sauver() -> void: Carnet.d.chez_moi = e.o.values().duplicate(true); Carnet.d.couleurs = e.c.duplicate(); Carnet.ecrire()
func a_moi_ici() -> bool: return Reseau.maitre()   # je suis chez moi
func traiter(id: int, a: String, v: Variant) -> void:
	var maitre := id == Reseau.moi()
	match a:
		"poser":   # [numero ou 0, objet, place]
			if not v is Array or v.size() < 3 or not Catalogue.OBJETS.has(v[1]) or not v[2] is Transform3D or not (v[2] as Transform3D).is_finite() or not _dehors_ok((v[2] as Transform3D).origin): return
			var t: Transform3D = (v[2] as Transform3D).orthonormalized(); var n := int(v[0])
			if n > 0 and maitre and e.o.has(n): e.o[n][1] = t
			elif n == 0 and e.o.size() < Catalogue.MAX:
				n = 1; while e.o.has(n): n += 1
				e.o[n] = [v[1], t, 0, "" if maitre else Reseau.nom(id)]
				if not maitre: jeu.defis.compte(id, "cadeaux"); Reseau.ici.annonce.rpc("%s offre : %s." % [Reseau.nom(id), (Catalogue.OBJETS[v[1]][0] as String).to_lower()])
			else: return
		"ranger":
			if not maitre or not e.o.has(int(v)): return
			Catalogue.ajouter(e.o[int(v)][0], 1); e.o.erase(int(v))
		"couleur":
			if not maitre or not v is Array or not Catalogue.COULEURS.has(v[0]): return
			e.c[v[0]] = clampi(int(v[1]), 0, (Catalogue.COULEURS[v[0]][2] as Array).size() - 1)
		"utiliser":
			if not e.o.has(int(v)): return
			if e.o[int(v)][0] == "lampe": e.o[int(v)][2] = (int(e.o[int(v)][2]) + 1) % HUMEURS.size()
			else: joue.rpc(int(v), id, randi() % 1000); return
		_: return
	sauver(); envoyer()
static func _dehors_ok(o: Vector3) -> bool: return absf(o.x) < 17. and o.z > -17. and o.z < 14. and o.y > -1.6 and o.y < 3.3
static func verifier(d: Variant) -> Dictionary:   # la maison d'un ami, telle qu'il la decrit
	var r := {"o": {}, "c": {}}; if not d is Dictionary: return r
	if d.get("o") is Dictionary: for u: Variant in d.o: var x: Variant = d.o[u]; if r.o.size() < Catalogue.MAX and u is int and x is Array and x.size() >= 3 and Catalogue.OBJETS.has(x[0]) and x[1] is Transform3D and (x[1] as Transform3D).is_finite() and _dehors_ok((x[1] as Transform3D).origin): r.o[u] = [x[0], (x[1] as Transform3D).orthonormalized(), clampi(int(x[2]), 0, 9), ""]
	if d.get("c") is Dictionary: for z: Variant in d.c: if Catalogue.COULEURS.has(z): r.c[z] = clampi(int(d.c[z]), 0, (Catalogue.COULEURS[z][2] as Array).size() - 1)
	return r
func _ici() -> Dictionary:   # la maison ou l'on se trouve : celle de l'hote, celle d'un ami, ou une maison a vendre
	if Voyage.k == 0: return e
	var id := jeu.voyage.habitant(Voyage.k); if id == 0: return {"n": "", "vide": true}
	var d: Dictionary = Reseau.ici.membres[id].get("maison", {}).duplicate(); d.n = Reseau.nom(id) if id != Reseau.moi() else ""; return d
func recu(_avant: Dictionary) -> void: montrer()
func montrer() -> void:
	if _base < 0: return
	var e := _ici(); var o: Dictionary = e.get("o", {}); for u: int in objets.keys(): if not o.has(u) or o[u][0] != objets[u].id: objets[u].queue_free(); objets.erase(u)
	for u: int in o:
		if not objets.has(u): _creer(u, o[u][0])
		var m: Meuble = objets[u]; if m.transform != o[u][1] or m.etat != int(o[u][2]) or m.qui == 0: m.transform = o[u][1]; m.etat = int(o[u][2]); m.qui = 1; _allumer(m)
	jeu.sieges.resize(_base); var l := objets.keys(); l.sort(); _assis = {}
	for u: int in l:   # poufs et trones deviennent des places ou s'asseoir
		var m: Meuble = objets[u]; if m.id in ["pouf", "trone"]: _assis[jeu.sieges.size()] = m; jeu.sieges.append(Transform3D(m.basis, m.position + m.basis * (Vector3(0, .285, .02) if m.id == "pouf" else Vector3(0, .485, .07))))
	if jeu.joueur != null and jeu.joueur.siege != null and not jeu.joueur.siege in jeu.sieges: jeu.joueur.lever_du_siege()
	colorer(e.get("c", {})); if jeu.quartier != null: jeu.quartier.nommer(str(e.get("n", "")), e.has("vide"))
func colorer(c: Dictionary) -> void:
	var a := PackedVector4Array(); var b := PackedVector4Array()
	for z: String in Catalogue.COULEURS:
		var d: Array = Catalogue.COULEURS[z]; var k := clampi(int(c.get(z, 0)), 0, (d[2] as Array).size() - 1); var s: Color = d[1]; var t := Color(d[2][k][1]); a.append(Vector4(s.r, s.g, s.b, 1. if k > 0 else 0.)); b.append(Vector4(t.r, t.g, t.b, 0.))
		if z == "feutre": a.append(Vector4(17. / 255., 84. / 255., 58. / 255., a[-1].w)); b.append(Vector4(t.r * .5, t.g * .5, t.b * .5, 0.))   # le tapis lui-meme est plus profond que ses bords
	for m in jeu.decor.murs: m.set_shader_parameter("ech_a", a); m.set_shader_parameter("ech_b", b)
func _creer(u: int, k: String) -> void:
	var d: Array = Catalogue.OBJETS[k]; var m := Meuble.new(); m.id = k; m.uid = u; m.corps = Catalogue.modele(k); m.add_child(m.corps); add_child(m); objets[u] = m; if d[2] == "mur": return
	m.bloc = StaticBody3D.new(); var f := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = d[3] * .92; s.height = d[4] if k not in ["trone", "pouf"] else .3; f.shape = s; f.position.y = s.height * .5; m.bloc.add_child(f); m.add_child(m.bloc)
	if k == "trone": var g := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(.66, 1.5, .1); g.shape = x; g.position = Vector3(0, .8, -.27); m.bloc.add_child(g)
	m.ombre = _ombre(d[3]); m.add_child(m.ombre)
static func _ombre(r: float) -> MeshInstance3D:
	var q := QuadMesh.new(); q.orientation = PlaneMesh.FACE_Y; q.size = Vector2.ONE * (r + .55) * 2.; var o := ShaderMaterial.new(); o.shader = load("res://objets/ombre.gdshader"); o.set_shader_parameter("demi", Vector2.ONE * r * .8); o.set_shader_parameter("force", .55); o.render_priority = -5; var i := Objets.piece(q, o); i.position.y = .010; return i
func _allumer(m: Meuble) -> void:
	if m.id != "lampe": return
	var g: MeshInstance3D = m.corps.get_node("globe"); var c: String = HUMEURS[m.etat % HUMEURS.size()]; g.material_override.set_shader_parameter("feux", .42 if c != "" else 0.); g.material_override.set_shader_parameter("lueur", Color(c if c != "" else "ff8a3c"))
	if m.is_inside_tree(): Son.bruit("bouton", m.global_position, .6)

# ------------------------------------------------------------------ s'en servir
@rpc("authority", "call_local", "reliable") func joue(u: int, id: int, h: int) -> void:
	var m: Meuble = objets.get(u); var g: Marcheur = jeu.qui(id); if m == null or g == null: return
	var o := m.global_position + Vector3(0, .5, 0); var moi := g == jeu.joueur
	match m.id:
		"canard": m.saut.v = -7.; Son.bruit("couac", o, 1.2); g.p.gesticuler(6)
		"flamant": m.t = 16.; m.genre = "danse"; Son.bruit("couac", o, .5)
		"nain": g.p.gesticuler(8); m.saut.v = 4.; Son.bruit("voix_cochon", o, .5); jeu.emotion("rire", o)
		"buste": g.p.gesticuler(1); Son.bruit("fanfare", o, .7)
		"cactus":
			g.p.gesticuler(5); await get_tree().create_timer(.45).timeout; if not is_instance_valid(g) or g.p.chute != null: return
			Son.bruit("stupeur", o, .9); Son.bruit("tissu", o, .8); jeu.emotion("rire", o); m.saut.v = 3.; if moi: var v := (g.global_position - m.global_position).normalized(); g.p.tomber(v * 2.6 + Vector3(0, 2.6, 0), v.cross(Vector3.UP) * -2.)
		"poisson":
			if m.t > 0.: return
			m.t = 8.1; m.genre = "chante"; Son.bruit("chanson", m.global_position, 1.)
		"bonbons": g.p.gesticuler(7); Son.bruit("cran", o, .8); Son.bruit("bille", o, .4); await get_tree().create_timer(.7).timeout; if is_instance_valid(g): _bonbon(g, h % 4, moi)
func _bonbon(g: Marcheur, k: int, moi: bool) -> void:
	var o := g.p.levres(); var ma: Mains = g.get("mains") if not moi else jeu.mains
	match k:
		0: if ma != null: ma._brule = 2.1; g.p.gesticuler(4); Son.bruit("allumette", o, 1.)
		1: g.p.grosse = 28.; Son.bruit("bulle", o, 1.)
		2:   # le hoquet
			for i in 9:
				if not is_instance_valid(g): return
				g.p.tasse.v += 3.4; Son.bruit("goutte", g.p.levres(), .9); if moi and g.siege == null and g.monture == null and g.is_on_floor(): g.velocity.y = 2.1
				await get_tree().create_timer(randf_range(.7, 1.6)).timeout
		3: g.p.gesticuler(12); Son.bruit("rot", o, .9)
	if moi: Reseau.ici.dit.emit(["Goût : lave en fusion.", "Goût : modestie. Mauvais pour la tête.", "Goût : ressort.", "Goût : chaussette de sport."][k])
func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	for u: int in objets:
		var m: Meuble = objets[u]; if m.global_position.distance_squared_to(c.global_position) > 900.: continue
		m.t = maxf(m.t - dt, 0.); m.saut.vers(0., dt); var x := clampf(m.saut.x, -.55, .6)
		match m.id:
			"canard": m.corps.scale = Vector3(1. - x * .55, 1. + x, 1. - x * .55)
			"cactus": m.corps.rotation.x = x * .4
			"flamant":
				var b := Perso.mesure; var k := smoothstep(0., .8, m.t) * smoothstep(16., 15.2, m.t); m.corps.position.y = absf(sin(PI * b)) * .10 * k; m.corps.rotation = Vector3(sin(PI * b) * .12 * k, sin(PI * b * .25) * 1.3 * k, sin(PI * b) * .17 * k)
			"nain":   # il ne bouge que quand on ne le regarde pas
				var q: Marcheur = null; var dm := 6.; for g in jeu.gens: var d := g.global_position.distance_to(m.global_position); if d < dm: dm = d; q = g
				if q != null and not c.is_position_in_frustum(m.global_position + Vector3(0, .5, 0)): var d := m.to_local(q.global_position); m.tourne = atan2(d.x, d.z)
				m.corps.rotation.y = m.tourne; m.corps.position.y = maxf(x, 0.) * .3
			"poisson": _chanter(m)
	for k: int in _assis:   # qui s'assoit fait parler le pouf
		var m: Meuble = _assis[k]; var pris := 0; for g in jeu.gens: if g.siege != null and g.siege == jeu.sieges[k]: pris = 1 if not g is Invite else (g as Invite).id + 1
		if pris != m.qui - 1:
			if pris != 0 and m.qui >= 1: Son.bruit("prout" if m.id == "pouf" else "fanfare", m.global_position + Vector3(0, .3, 0), 1. if m.id == "pouf" else .7); m.saut.v = -4.; if m.id == "pouf": jeu.emotion("rire", m.global_position)
			m.qui = pris + 1
		if m.id == "pouf": m.corps.scale.y = 1. + clampf(m.saut.x, -.3, .3) - (.10 if pris != 0 else 0.)
	if mode_actif() and _fantome != null: _fantome.visible = onglet == 0
func _chanter(m: Meuble) -> void:
	var t := 8.1 - m.t; var k := smoothstep(0., .25, m.t) * smoothstep(0., .3, t) if m.t > 0. else 0.; var te: Node3D = m.corps.get_node("tete"); var qu: Node3D = m.corps.get_node("queue"); var b := t / .47
	te.rotation.y = -.85 * k * smoothstep(-.3, .6, sin(PI * b * .25 + .6)) - .12 * k * absf(sin(TAU * b)); te.rotation.z = .10 * k * sin(TAU * b); qu.rotation.y = (.35 + .45 * sin(TAU * b)) * k

# ------------------------------------------------------------------ proposer
func offres(q: Vector3) -> Array:
	var m := 9.; var r := []
	for u: int in objets:
		var o: Meuble = objets[u]; var d: Array = Catalogue.OBJETS[o.id]; var l: float = Vector2(o.position.x - q.x, o.position.z - q.z).length() - (d[3] if d[2] == "sol" else 0.); if l > .75 + (.5 if d[2] == "mur" else 0.) or absf(o.position.y - q.y) > (2.4 if d[2] == "mur" else 1.3) or l >= m: continue
		var a := []; if d[6] != "": a.append(["utiliser", d[6], demander.bind("utiliser", u)])
		elif jeu.joueur.siege == null: a.append(["utiliser", "S'asseoir", func() -> void: _asseoir(o)])
		if a_moi_ici(): a.append(["choix2", "Déplacer", _reprendre.bind(u)])
		if not a.is_empty(): m = l; r = [maxf(l, .05) + .25, o.position + o.basis * Vector3(0, minf(d[4] + .1, 1.3) if d[2] == "sol" else -.25, 0), a]
	var dt := Vector2(q.x - TABLEAU.x, q.z - TABLEAU.z).length(); if dt < 1.25 and dt < m + .3: r = [dt * .6, TABLEAU + Vector3(0, -.62, 0), [["utiliser", "Aménager la maison" if a_moi_ici() else "Offrir un objet à %s" % (e.n if str(e.n) != "" else "ton hôte"), ouvrir], ["choix2", "Photo de groupe", func() -> void: jeu.souvenirs.demande.rpc_id(1)]]]
	if not r.is_empty() and r[1].x == TABLEAU.x and not Reseau.seul(): r[2].append(["choix3", "Lancer un défi", func() -> void: jeu.defis.demande.rpc_id(1, "defi")])
	return r
func _asseoir(o: Meuble) -> void: for k: int in _assis: if _assis[k] == o: jeu.joueur.asseoir(jeu.sieges[k])

# ------------------------------------------------------------------ amenager : on marche, on regarde, ca se pose la ou on regarde
func mode_actif() -> bool: return jeu.mode == self
func ouvrir() -> void:
	if jeu.mode != null: jeu.mode.quitter()
	jeu.mode = self; actif = true; jeu.joueur.molette = false; onglet = 0; ligne = 0; _bouge = 0; _essai = {}; _montrer(Catalogue.OBJETS.keys()[ligne])
func _reprendre(u: int) -> void: ouvrir(); _bouge = u; ligne = Catalogue.OBJETS.keys().find(objets[u].id); _tour = 0.; _montrer(objets[u].id); objets[u].visible = false; if objets[u].bloc != null: objets[u].bloc.process_mode = Node.PROCESS_MODE_DISABLED
func quitter() -> void:
	_lacher(); _montrer(""); actif = false; if jeu.mode == self: jeu.mode = null
	jeu.joueur.molette = true; colorer(e.c); _essai = {}
func _lacher() -> void:
	if _bouge != 0 and objets.has(_bouge): objets[_bouge].visible = true; if objets[_bouge].bloc != null: objets[_bouge].bloc.process_mode = Node.PROCESS_MODE_INHERIT
	_bouge = 0
func _montrer(k: String) -> void:
	if _fantome != null: _fantome.queue_free(); _fantome = null
	_cle = k; _rond.visible = k != ""; if k != "": _fantome = Catalogue.modele(k); add_child(_fantome); _pose = Transform3D(Basis(), Vector3.INF)
func _viser(dt: float) -> void:
	var d: Array = Catalogue.OBJETS[_cle]; var j := jeu.joueur; var c := j.cam; var av := -c.global_basis.z; var o := c.global_position + av * maxf((j.global_position + Vector3(0, 1.1, 0) - c.global_position).dot(av), 0.); var es := get_world_3d().direct_space_state
	var r := PhysicsRayQueryParameters3D.create(o, o + av * LOIN, 1); var h := es.intersect_ray(r); var p := o + av * LOIN; var b := Basis(Vector3.UP, j.lacet + _tour); _ok = false
	if d[2] == "mur":
		if not h.is_empty(): p = h.position + (h.normal as Vector3) * .004; if absf(h.normal.y) < .3: b = Basis(Vector3.UP, atan2(h.normal.x, h.normal.z)); _ok = p.y > .5 and p.y < 2.9
	else:
		if not h.is_empty() and h.normal.y > .7: p = h.position; _ok = true
		else:
			if not h.is_empty(): p = h.position + (h.normal as Vector3) * (float(d[3]) + .02)
			var r2 := PhysicsRayQueryParameters3D.create(p + Vector3(0, .05, 0), p - Vector3(0, 4., 0), 1); h = es.intersect_ray(r2); if not h.is_empty() and h.normal.y > .7: p = h.position; _ok = true
		var s := CylinderShape3D.new(); s.radius = float(d[3]) * .82; s.height = maxf(float(d[4]) - .12, .1); var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.transform = Transform3D(Basis(), p + Vector3(0, .09 + s.height * .5, 0)); q.collision_mask = 1 | 2; _ok = _ok and es.intersect_shape(q, 1).is_empty()
	_ok = _ok and _dehors_ok(p) and Vector2(p.x - Quartier.PORTE.x, p.z - Quartier.PORTE.z).length() > 1.15; var u := 1. - exp(-dt * 18.); var t := Transform3D(b, p); _pose = t if _pose.origin == Vector3.INF or _pose.origin.distance_to(p) > 3. else Transform3D(_pose.basis.slerp(b, u).orthonormalized(), _pose.origin.lerp(p, u)); _bon = {"t": t}
	_fantome.global_transform = _pose; var ry: float = float(d[3]) + .07; _rond.global_transform = _pose * Transform3D(Basis().scaled(Vector3(ry, ry * .22, ry)) if d[2] == "sol" else Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(ry * 1.1, ry * .62, .06)), Vector3(0, .015, 0) if d[2] == "sol" else Vector3(0, 0, .01)); (_rond.material_override as ShaderMaterial).set_shader_parameter("teinte", Color("ffe2a0") if _ok else Color("ff3b2a"))
func jouer(dt: float) -> void:
	var ch := int(Input.is_action_just_pressed("zoom_moins") or Input.is_action_just_pressed("ranger")) - int(Input.is_action_just_pressed("zoom_plus") or Input.is_action_just_pressed("cigare")); var j := jeu.joueur
	if Input.is_action_just_pressed("tomber"): quitter(); return
	if onglet == 0:
		if ch != 0 and _bouge == 0: ligne = posmod(ligne + ch, Catalogue.OBJETS.size()); _montrer(Catalogue.OBJETS.keys()[ligne]); Son.bruit("carte", j.global_position + Vector3.UP, .35)
		if Input.is_action_pressed("choix2"): _tour += dt * 2.6
		_viser(dt)
		if _bouge != 0 and Input.is_action_just_pressed("choix3"): var u := _bouge; quitter(); demander("ranger", u); return
		if Input.is_action_just_pressed("agir"): _poser()
		elif _bouge == 0 and Input.is_action_just_pressed("utiliser"): acheter()
	else:
		var zs := Catalogue.COULEURS.keys(); if ch != 0: ligne = posmod(ligne + ch, zs.size()); Son.bruit("carte", j.global_position + Vector3.UP, .35)
		var z: String = zs[ligne]; var n: int = (Catalogue.COULEURS[z][2] as Array).size(); var k: int = int(_essai.get(z, e.c.get(z, 0)))
		if Input.is_action_just_pressed("choix2"): k = (k + 1) % n; _essai[z] = k; var c: Dictionary = e.c.duplicate(); c.merge(_essai, true); colorer(c); Son.bruit("tissu", j.global_position + Vector3.UP, .4)
		if Input.is_action_just_pressed("utiliser") and k != int(e.c.get(z, 0)):
			if not Catalogue.couleur_a_moi(z, k): if not Catalogue.payer(Catalogue.COULEURS[z][2][k][2]): return
			if not Catalogue.couleur_a_moi(z, k): Carnet.d.achats.append("%s:%d" % [z, k]); Carnet.ecrire()
			Son.bruit("souffle", j.global_position + Vector3.UP, .7); demander("couleur", [z, k])
	if _bouge == 0 and a_moi_ici() and Input.is_action_just_pressed("choix3"): onglet = 1 - onglet; ligne = 0; _essai = {}; colorer(e.c); _montrer(Catalogue.OBJETS.keys()[0] if onglet == 0 else "")
func acheter() -> void: if Catalogue.payer(Catalogue.OBJETS[_cle][1]): Catalogue.ajouter(_cle, 1)
func _poser() -> void:
	if not _ok: Son.bruit("clic_vide", jeu.joueur.global_position + Vector3.UP, .5); return
	if _bouge == 0:
		if e.o.size() >= Catalogue.MAX: Reseau.ici.dit.emit("La maison est pleine : range quelque chose d'abord."); return
		if Catalogue.stock(_cle) < 1: acheter()
		if Catalogue.stock(_cle) < 1: return
		Catalogue.ajouter(_cle, -1)
	Son.bruit("caisse", _bon.t.origin, .5); demander("poser", [_bouge, _cle, _bon.t]); if _bouge != 0: _bouge = 0; quitter()
func panneau() -> Dictionary:
	if not actif: return {}
	var l := []; var t := []; var mo := "molette" if not Manette.active else Jeu.touche("ranger")
	if onglet == 1:
		for i in Catalogue.COULEURS.size(): var z: String = Catalogue.COULEURS.keys()[i]; var k := int(_essai.get(z, e.c.get(z, 0))); var c: Array = Catalogue.COULEURS[z][2][k]; l.append([Catalogue.COULEURS[z][0], "%s%s" % [c[0], "" if Catalogue.couleur_a_moi(z, k) else ", %d" % c[2]], i == ligne])
		var z: String = Catalogue.COULEURS.keys()[ligne]; var k := int(_essai.get(z, e.c.get(z, 0))); t = [[mo, "Choisir"], [Jeu.touche("choix2"), "Autre couleur"]]; if k != int(e.c.get(z, 0)): t.append([Jeu.touche("utiliser"), "Repeindre" if Catalogue.couleur_a_moi(z, k) else "Acheter, %d jetons" % Catalogue.COULEURS[z][2][k][2]])
		t.append([Jeu.touche("choix3"), "Objets"]); return {"titre": "Les couleurs", "lignes": l, "txt": "", "bas": "", "touches": t, "bourse": true, "sortir": "Terminé"}
	var clic := Jeu.touche("agir") if Manette.active else "clic"
	if _bouge != 0: return {"titre": Catalogue.OBJETS[_cle][0], "lignes": [], "txt": "", "bas": Catalogue.OBJETS[_cle][5] if _ok else "Ça ne tient pas ici", "touches": [[clic, "Poser"], [Jeu.touche("choix2"), "Tourner"], [Jeu.touche("choix3"), "Ranger"]], "sortir": "Laisser en place"}
	for i in Catalogue.OBJETS.size(): var k: String = Catalogue.OBJETS.keys()[i]; var n := Catalogue.stock(k); l.append([Catalogue.OBJETS[k][0], "à poser" + (" × %d" % n if n > 1 else "") if n > 0 else Hud._nombre(Catalogue.OBJETS[k][1]), i == ligne])
	var a := Catalogue.stock(_cle) > 0; t = [[mo, "Choisir"], [clic, "Poser" if a else "Acheter et poser"], [Jeu.touche("choix2"), "Tourner"]]; if a_moi_ici(): t.append([Jeu.touche("choix3"), "Couleurs"])
	return {"titre": "Ta maison" if a_moi_ici() else "Un cadeau", "lignes": l, "txt": "", "bas": Catalogue.OBJETS[_cle][5] if _ok else "Ça ne tient pas ici", "touches": t, "bourse": true, "sortir": "Terminé"}
