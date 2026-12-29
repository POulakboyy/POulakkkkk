class_name Guide extends Node3D
## Le chemin choisi sur la carte : des pancartes en carton plantees au bord de la route, comme pour une fete, et le prochain virage a annoncer. Tout est en coordonnees de la carte ; le noeud est pose dans le monde, qui glisse.
var jeu: Jeu; var but := Vector3.INF; var nom := ""; var l := PackedVector3Array(); var noeuds := PackedByteArray(); var long := PackedFloat32Array(); var i := 0; var virages: Array = []; var _t := 0.; var _perdu := 0.; var _plantes: Array = []; var _suivi := false
func _init(j: Jeu) -> void: jeu = j; name = "Guide"
func actif() -> bool: return but != Vector3.INF
func vers(b: Vector3, n: String) -> void:
	but = b; nom = n; _calculer(); _planter()
func oublier() -> void: but = Vector3.INF; nom = ""; l.clear(); virages = []; _enlever()
func _moi() -> Vector3: return Voyage.carte(jeu.joueur.global_position)
func _calculer() -> void:
	var m := jeu.voyage.monde; if m._gps == null: m._graphe()
	var g := m._gps; var ids := g.get_id_path(g.get_closest_point(_moi()), g.get_closest_point(but)); l = PackedVector3Array(); noeuds = PackedByteArray(); long = PackedFloat32Array(); i = 0; virages = []; _perdu = 0.
	for k in ids.size():
		var p := g.get_point_position(ids[k])
		if k > 0: var a := g.get_point_position(ids[k - 1]); var n := ceili(a.distance_to(p) / 5.); for x in range(1, n): l.append(a.lerp(p, float(x) / n)); noeuds.append(0)
		l.append(p); noeuds.append(int(g.get_point_connections(ids[k]).size() > 2))
	var d := 0.; for k in l.size(): d += l[k].distance_to(l[k - 1]) if k > 0 else 0.; long.append(d)
	var k := 1   # a chaque carrefour ou l'on tourne vraiment, un virage a annoncer ; deux noeuds colles n'en font qu'un
	while k < l.size() - 1:
		if noeuds[k] == 1:
			var a := _a(long[k] - 16.); var c := _a(long[k] + 16.); var u := Vector2(l[k].x - a.x, l[k].z - a.z); var v := Vector2(c.x - l[k].x, c.z - l[k].z); var w := u.angle_to(v) if u.length() > 1. and v.length() > 1. else 0.
			if absf(w) > .5 and (virages.is_empty() or long[k] - virages[-1].d > 26.): virages.append({"d": long[k], "k": k, "s": signf(w), "a": w})
			elif absf(w) > .5 and absf(w) > absf(virages[-1].a): virages[-1] = {"d": long[k], "k": k, "s": signf(w), "a": w}
		k += 1
func _a(d: float) -> Vector3:   # le point du chemin a cette distance du depart
	d = clampf(d, 0., long[-1]); var k := clampi(long.bsearch(d), 1, l.size() - 1) if l.size() > 1 else 0
	return l[0] if k == 0 else l[k - 1].lerp(l[k], clampf((d - long[k - 1]) / maxf(long[k] - long[k - 1], .01), 0., 1.))
func reste() -> float: return maxf(long[-1] - long[i], 0.) if not long.is_empty() else 0.
func suivant() -> Dictionary:   # {"m": metres, "s": -1 a gauche, 1 a droite, 0 tout droit}
	for v: Dictionary in virages: if v.d > long[i] - 4.: return {"m": v.d - long[i], "s": v.s, "a": v.a}
	return {"m": reste(), "s": 0., "a": 0.}
static func dit(m: float) -> String: return "%s km" % String.num(m / 1000., 1).replace(".", ",") if m > 950. else "%d m" % (int(m / 50.) * 50 if m > 100. else maxi(int(m / 10.) * 10, 10))
func _process(dt: float) -> void:
	if not actif() or l.size() < 2 or jeu.joueur == null: return
	_t -= dt; if _t > 0.: return
	_t = .12; var q := _moi(); var m := 1e9; var k := i
	for x in range(maxi(i - 12, 0), mini(i + 40, l.size())): var d := Vector2(l[x].x - q.x, l[x].z - q.z).length_squared(); if d < m: m = d; k = x
	i = k; if Vector2(q.x - but.x, q.z - but.z).length() < 26.: Reseau.ici.dit.emit("Tu y es : %s." % nom); Son.bruit("clochette", jeu.joueur.global_position, .6); oublier(); return
	_perdu = _perdu + .12 if m > 38. * 38. else 0.   # il a pris une autre route : on repart d'ou il est
	if _perdu > 1.4: _calculer(); _planter()
	for p: Array in _plantes: p[0].visible = p[1] > long[i] - 30. and p[1] < long[i] + 420.

# ------------------------------------------------------------------ les pancartes
static var _carton: Array[Mesh] = []
static func _planche(s: float) -> Mesh:   # une fleche decoupee dans un carton de demenagement, deux epaisseurs, un piquet
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var p := PackedVector2Array([Vector2(-.74, -.225), Vector2(.36, -.24), Vector2(.35, -.36), Vector2(.80, .015), Vector2(.37, .37), Vector2(.36, .235), Vector2(-.76, .215), Vector2(-.70, 0.)])
	if s == 0.: p = PackedVector2Array([Vector2(-.70, -.23), Vector2(.71, -.21), Vector2(.69, .22), Vector2(-.72, .20)])
	if s < 0.: for x in p.size(): p[x].x *= -1.
	var f := Geometry2D.triangulate_polygon(p); var mettre := func(a: Vector3, b: Vector3, c: Vector3, co: Color) -> void:
		var n := (c - a).cross(b - a).normalized(); for v: Vector3 in [a, b, c]: t.set_normal(n); t.set_color(co); t.add_vertex(v)
	var V := func(q: Vector2, z: float) -> Vector3: return Vector3(q.x, 1.30 + q.y, z)
	for z: float in [.022, -.012]:
		for x in range(0, f.size(), 3):
			var a: Vector3 = V.call(p[f[x]], z); var b: Vector3 = V.call(p[f[x + 1]], z); var c: Vector3 = V.call(p[f[x + 2]], z); if ((c - a).cross(b - a)).z * z < 0.: var e := b; b = c; c = e
			mettre.call(a, b, c, Color(.93, .73, .47) if z > 0. else Color(.70, .52, .33))
	for x in p.size():
		var a: Vector3 = V.call(p[x], .022); var b: Vector3 = V.call(p[(x + 1) % p.size()], .022); var c := a - Vector3(0, 0, .034); var d := b - Vector3(0, 0, .034)
		if s < 0.: var e := a; a = b; b = e; e = c; c = d; d = e
		mettre.call(a, c, b, Color(.62, .45, .28)); mettre.call(b, c, d, Color(.62, .45, .28))
	for q: Array in [[-.035, .035, -.065, -.014]]:   # le piquet
		var c := [Vector3(q[0], 0, q[2]), Vector3(q[1], 0, q[2]), Vector3(q[1], 0, q[3]), Vector3(q[0], 0, q[3])]
		for x in 4: var a: Vector3 = c[x]; var b: Vector3 = c[(x + 1) % 4]; var h := Vector3(0, 1.62, 0); mettre.call(a, b, a + h, Color(.55, .40, .26)); mettre.call(b, b + h, a + h, Color(.55, .40, .26))
	return t.commit()
func _enlever() -> void: for p: Array in _plantes: p[0].queue_free(); _plantes = []
func _planter() -> void:
	_enlever(); if l.size() < 2: return
	if _carton.is_empty(): _carton = [_planche(-1.), _planche(0.), _planche(1.)]
	var L: Array = []; for v: Dictionary in virages: L.append([v.d - 15., v.s, true]); if v.d > 90.: L.append([v.d - 75., v.s, false])
	var d := 260.; while d < long[-1] - 60.:
		var dd := d; if not L.any(func(q: Array) -> bool: return absf(q[0] - dd) < 120.): L.append([d, 0., false])
		d += 380.
	L.append([long[-1] - 34., 0., true]); var es := get_world_3d().direct_space_state
	for q: Array in L:
		if q[0] < 4.: continue
		var a := _a(q[0]); var b := _a(q[0] + 3.); var u := Vector3(b.x - a.x, 0, b.z - a.z); if u.length() < .1: continue
		u = u.normalized(); var r := u.cross(Vector3.UP); var o := a + r * (5.0 if jeu.voyage.monde.zone(a + r * 5.6) != "route" else 6.4); var de := Voyage.ici(o) + Vector3(0, 4, 0); var h := es.intersect_ray(PhysicsRayQueryParameters3D.create(de, de - Vector3(0, 9, 0), 1)); if not h.is_empty(): o.y = Voyage.carte(h.position).y
		var n := Node3D.new(); var g := absi(str(roundi(q[0])).hash()); n.position = o; n.basis = Basis(Vector3.UP, atan2(-u.x, -u.z) + .16 + (g % 7 - 3) * .03) * Basis(Vector3.BACK, (g % 9 - 4) * .014); if q[2]: n.scale = Vector3.ONE * 1.22
		n.add_child(Objets.piece(_carton[int(q[1]) + 1], Objets.matiere("vivant", {"rug": .95}))); var t := Label3D.new(); t.font = Platine.police("main-pinceau"); t.text = nom if q[1] != 0. or q[2] else "%s\nc'est par là" % nom; t.font_size = 120; t.pixel_size = .0021; t.modulate = Color(.10, .05, .04) if q[1] == 0. else Color(.45, .05, .03); t.outline_size = 0; t.shaded = false; t.double_sided = false; t.position = Vector3(-.10 * q[1], 1.295, .026); t.line_spacing = -38.; n.add_child(t)
		var la := t.font.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x * .0021; t.pixel_size *= minf(1.05 / maxf(la, .1), .34 / .25 if t.text == nom else .8)
		add_child(n); _plantes.append([n, q[0]]); n.visible = false
