class_name Canards extends Node3D
## La mere canard et ses cinq petits : ils traversent quand ca leur chante, toute la rue s'arrete. Qui a des frites en main les a sur les talons.
const TOUR := [Vector3(5.2, 0, 11.), Vector3(5.6, 0, 15.6), Vector3(4.6, 0, 21.8), Vector3(4.9, 0, 27.), Vector3(4.2, 0, 32.), Vector3(4.6, 0, 40.), Vector3(2.9, 0, 47.4), Vector3(-1.4, 0, 48.4), Vector3(-5.6, 0, 47.), Vector3(-6.3, 0, 39.), Vector3(-5.4, 0, 31.6), Vector3(-9.6, 0, 29.4), Vector3(-10.4, 0, 22.4), Vector3(-9.2, 0, 15.4), Vector3(-7.6, 0, 11.2), Vector3(-3.4, 0, 9.4), Vector3(.8, 0, 10.2)]
var jeu: Jeu; var l: Array[Dictionary] = []; var _k := 0; var _pause := 0.; var _t := 0.; var _coin := 3.; var _long := []; var _suit: Marcheur = null; static var _maille: Array[ArrayMesh] = []
func _init(j: Jeu) -> void:
	jeu = j; name = "Canards"
	for i in 6:
		var n := Node3D.new(); add_child(n); var petit := i > 0; var e := .46 if petit else 1.; var c := Node3D.new(); n.add_child(c); var d := corps(petit); c.add_child(Objets.piece(d[0], Objets.matiere("vivant", {"rug": .85}))); c.scale = Vector3.ONE * e; var pi := []
		for s: float in [-1., 1.]: var q := Node3D.new(); q.position = Vector3(s * .048, .085, -.01); c.add_child(q); q.add_child(Objets.piece(d[1], Objets.matiere("vivant", {"teinte": Color("e07f22"), "rug": .6}))); pi.append(q)
		var om := QuadMesh.new(); om.orientation = PlaneMesh.FACE_Y; om.size = Vector2.ONE * 1.3; var mo := ShaderMaterial.new(); mo.shader = load("res://objets/ombre.gdshader"); mo.set_shader_parameter("demi", Vector2.ONE * .34); mo.set_shader_parameter("force", .9); mo.render_priority = -1; var o := Objets.piece(om, mo); add_child(o)
		l.append({"sol": 0., "o": o, "n": n, "c": c, "p": TOUR[0] + Vector3(0, 0, -.35 * i), "v": Vector3.ZERO, "cap": 0., "h": 0., "vy": 0., "pas": i * 1.3, "pi": pi, "e": e, "peur": 0.})
static func corps(petit: bool) -> Array:
	# un seul boyau du croupion au sommet du crane, puis le bec, les ailes, les yeux
	if _maille.is_empty():
		for y in 2:
			var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var b := Color("f2cf4e") if y == 1 else Color("efe9dc"); var t := Color("f4d765") if y == 1 else Color("1f5b41"); var g := 1.25 if y == 1 else 1.
			boyau(s, [[Vector3(0, .235, -.225), .004, .004, b], [Vector3(0, .215, -.195), .034, .018, b], [Vector3(0, .190, -.150), .068, .048, b], [Vector3(0, .172, -.085), .096, .076, b], [Vector3(0, .165, -.010), .106, .088, b], [Vector3(0, .170, .060), .096, .082, b], [Vector3(0, .195, .110), .070, .066, b], [Vector3(0, .232, .134), .046, .048, b], [Vector3(0, .262, .142), .038, .040, Color("f7f3ea") if y == 0 else t], [Vector3(0, .290, .146), .038 * g, .040 * g, t], [Vector3(0, .322, .152), .047 * g, .050 * g, t], [Vector3(0, .352, .156), .047 * g, .050 * g, t], [Vector3(0, .378, .156), .034 * g, .036 * g, t], [Vector3(0, .393, .155), .004, .004, t]], 18)
			var o := Color("e8922a"); boyau(s, [[Vector3(0, .332, .185), .024, .018, o], [Vector3(0, .326, .215), .023, .011, o], [Vector3(0, .321, .240), .026, .007, o], [Vector3(0, .320, .254), .018, .005, o], [Vector3(0, .320, .258), .002, .002, o]], 12)
			for c: float in [-1., 1.]:
				var a := b.darkened(.10); boyau(s, [[Vector3(c * .070, .205, .070), .004, .004, a], [Vector3(c * .092, .200, .040), .016, .036, a], [Vector3(c * .102, .190, -.025), .017, .048, a], [Vector3(c * .088, .196, -.100), .015, .036, a], [Vector3(c * .060, .212, -.165), .010, .018, a], [Vector3(c * .046, .222, -.195), .002, .002, a]], 10)
				var z := .040 * g; boyau(s, [[Vector3(c * (z - .004), .350, .176), .001, .001, Color("0d0c0c")], [Vector3(c * z, .350, .178), .0085, .0085, Color("0d0c0c")], [Vector3(c * (z + .005), .350, .180), .006, .006, Color("0d0c0c")], [Vector3(c * (z + .007), .350, .181), .001, .001, Color("0d0c0c")]], 8)
			_maille.append(s.commit())
		var q := SurfaceTool.new(); q.begin(Mesh.PRIMITIVE_TRIANGLES); boyau(q, [[Vector3(0, .01, 0), .009, .009, Color.WHITE], [Vector3(0, -.070, .002), .008, .008, Color.WHITE], [Vector3(0, -.078, .010), .012, .008, Color.WHITE], [Vector3(0, -.081, .035), .030, .004, Color.WHITE], [Vector3(0, -.081, .062), .036, .003, Color.WHITE], [Vector3(0, -.081, .066), .004, .002, Color.WHITE]], 10); _maille.append(q.commit())
	return [_maille[1 if petit else 0], _maille[2]]
static func boyau(s: SurfaceTool, a: Array, n: int) -> void:
	# anneaux [centre, demi-largeur, demi-hauteur, couleur] le long d'une ligne, dans le plan de symetrie
	var pts := []; for i in a.size():
		var t: Vector3 = ((a[mini(i + 1, a.size() - 1)][0] as Vector3) - (a[maxi(i - 1, 0)][0] as Vector3)).normalized(); var x := Vector3.RIGHT if absf(t.x) < .9 else Vector3.FORWARD; x = (x - t * x.dot(t)).normalized(); var y := t.cross(x); var r := []
		for k in n + 1: var w := TAU * k / n; r.append((a[i][0] as Vector3) + x * cos(w) * float(a[i][1]) + y * sin(w) * float(a[i][2]))
		pts.append(r)
	var base := []
	for i in a.size(): for k in n + 1:
		var du: Vector3 = pts[i][(k + 1) % n] - pts[i][(k + n - 1) % n]; var dv: Vector3 = pts[mini(i + 1, a.size() - 1)][k] - pts[maxi(i - 1, 0)][k]; var no := du.cross(dv); no = no.normalized() if no.length() > 1e-12 else ((a[i][0] as Vector3) - (a[1 if i == 0 else i - 1][0] as Vector3)).normalized(); s.set_color(a[i][3]); s.set_normal(no); s.add_vertex(pts[i][k])
	var o: int = s.get_meta("n", 0)
	for i in a.size() - 1: for k in n: var p := o + i * (n + 1) + k; for q: int in [p, p + n + 1, p + 1, p + 1, p + n + 1, p + n + 2]: s.add_index(q)
	s.set_meta("n", o + a.size() * (n + 1))
func places() -> Array: return l.map(func(d: Dictionary) -> Vector3: return d.p)
func _gourmand() -> Marcheur:
	# quelqu'un tient-il un cornet ?
	var m := 11.; var r: Marcheur = null; var q := [jeu.joueur] + jeu.invites.values()
	for g: Marcheur in q:
		if g == null or g.monture != null or absf(g.global_position.z) < 5.4 and absf(g.global_position.x) < 8.3: continue
		var a: Mains = jeu.mains if g == jeu.joueur else g.get("mains"); if a == null or a.verre == null or int(a.bois.get("r", 0)) != Friterie.FRITES or a.niveau < .06: continue
		var d := g.global_position.distance_to(l[0].p); if d < m: m = d; r = g
	return r
var _tour := 0
func _process(dt: float) -> void:
	dt = minf(dt, .05); _t += dt; var cam := get_viewport().get_camera_3d(); if cam == null or jeu.joueur == null: return
	var c := cam.global_position; visible = c.distance_to(l[0].p) < 60. and not (absf(c.x) < 8. and absf(c.z) < 5. and jeu.quartier.ouvert < .02); _pause -= dt; _coin -= dt; var fr := _gourmand(); if fr != _suit: _suit = fr; _coin = 0. if fr != null else _coin
	if visible and _coin < 0.: _coin = randf_range(2.5, 8.) if fr == null else randf_range(.7, 1.6); Son.bruit("coin" if randf() < .5 else "coin_petit", (l[0] if randf() < .5 else l[1 + randi() % 5]).p, .5)
	_tour = (_tour + 1) % 6; var ds := l[_tour]   # un canard par image lit la hauteur du sol sous lui
	if is_inside_tree(): var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ds.p + Vector3(0, .5, 0), ds.p - Vector3(0, .6, 0), 1)); ds.sol = lerpf(ds.sol, h.position.y, .5) if not h.is_empty() else ds.sol
	for i in 6:
		var d := l[i]; var but: Vector3; var vit := .62; d.peur -= dt
		if i == 0:
			but = TOUR[_k]
			if fr != null: but = fr.global_position + (d.p - fr.global_position).normalized() * .75; vit = 1.5
			elif d.p.distance_to(but) < .4: _k = (_k + 1) % TOUR.size(); if randf() < .35: _pause = randf_range(1.5, 5.)
			if fr == null and _pause > 0.: vit = 0.
		else: var a: Dictionary = l[i - 1]; but = a.p - Vector3(sin(a.cap), 0, cos(a.cap)) * (.42 if i == 1 else .26); vit = clampf(d.p.distance_to(but) * 3.2, 0., 1.9) if fr == null else clampf(d.p.distance_to(but) * 4., 0., 2.4)
		var v: Vector3 = but - d.p; v.y = 0; if v.length() < .06: vit = 0.
		for w in jeu.garage.engins:   # personne ne les a jamais touches
			if w.vitesse.length() < 2.: continue
			var r: Vector3 = d.p - w.vue.origin; r.y = 0; if r.length() < 3.4 and r.dot(w.vitesse) > -.5 and d.peur < 0.: var co := w.vitesse.cross(Vector3.UP).normalized(); d.v = co * signf(co.dot(r) + .01) * 3.6; d.vy = randf_range(2.8, 4.); d.peur = 1.4; Son.bruit("coin", d.p, .9); if visible: for k in 4: jeu.fumee.souffler(d.p + Vector3(0, .2, 0), Vector3(randf() - .5, .8, randf() - .5), .03, 1.1, .5)
		if d.peur <= 0.: d.v = d.v.move_toward(v.normalized() * vit, dt * 4.)
		else: d.v *= exp(-dt * 1.2)
		d.vy -= 9.8 * dt; d.h = maxf(d.h + d.vy * dt, 0.); if d.h == 0.: d.vy = 0.
		d.p += d.v * dt; var s: float = d.v.length(); if s > .05: d.cap = lerp_angle(d.cap, atan2(d.v.x, d.v.z), 1. - exp(-dt * 9.))
		d.pas += dt * s * (15. if i == 0 else 27.); if not visible: continue
		var n: Node3D = d.n; var sol: float = d.sol; n.position = Vector3(d.p.x, d.h + sol, d.p.z); n.rotation.y = d.cap; var oo: Node3D = d.o; oo.position = Vector3(d.p.x, sol + .012, d.p.z); oo.scale = Vector3.ONE * (.44 if i == 0 else .22) * (1. + d.h * .7); var b := minf(s * 2.2, 1.); var corps_: Node3D = d.c; corps_.rotation = Vector3(-.05 * b, .10 * sin(d.pas) * b, .17 * sin(d.pas) * b + .03 * sin(_t * 1.3 + i)); corps_.position.y = absf(cos(d.pas)) * .014 * b * float(d.e)
		for k in 2: var q: Node3D = d.pi[k]; var f: float = d.pas + PI * k; q.rotation.x = sin(f) * .6 * b if d.h == 0. else .9; q.position.y = .085 + maxf(cos(f), 0.) * .03 * b
