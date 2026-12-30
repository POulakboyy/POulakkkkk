class_name Artifice extends Node3D
## Les feux d'artifice : trois mortiers dans l'herbe pour qui a vingt-cinq jetons, et toutes les dix minutes la ville tire le sien, a la meme heure chez tout le monde.
const OU := Vector3(4.6, -.05, 45.6); const PRIX := 25; const TEINTES := ["ff5a4a", "ffc24a", "6fd3ff", "8dff9a", "ff8ae0", "fff0c8", "a88bff"]; const VILLE := 600000
var jeu: Jeu; var _g: Array[Dictionary] = []; var _dernier := -1; static var _mm := {}
func _init(j: Jeu) -> void:
	jeu = j; name = "Artifice"; var bois := Objets.matiere("vivant", {"teinte": Color("7a5230"), "rug": .8})
	for d: Array in [[Vector3(.9, .06, .34), Vector3(0, .05, 0)], [Vector3(.9, .22, .03), Vector3(0, .16, .17)], [Vector3(.9, .22, .03), Vector3(0, .16, -.17)], [Vector3(.03, .22, .34), Vector3(.45, .16, 0)], [Vector3(.03, .22, .34), Vector3(-.45, .16, 0)]]: var m := BoxMesh.new(); m.size = d[0]; var b := Objets.piece(m, bois); b.position = OU + d[1]; add_child(b)
	for i in 3: var t := Objets.piece(Objets.tourner(Objets.V([[.055, 0], [.055, .48], [.062, .48], [.062, .50], [.046, .50], [.046, .05], [0, .05]]), 20), Objets.matiere("vivant", {"teinte": Color(["a3241c", "1f4f8a", "c79a2e"][i]), "rug": .55})); t.position = OU + Vector3(-.28 + i * .28, .06, 0); t.rotation = Vector3(0, 0, (i - 1) * -.09); add_child(t)
static func gerbe(genre: int, graine: int) -> MultiMesh:
	var r := RandomNumberGenerator.new(); r.seed = graine; var cle := genre * 100 + graine % 7; if _mm.has(cle): return _mm[cle]
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = QuadMesh.new(); var n: int = [300, 240, 260, 220][genre]; m.instance_count = n; var a := Color(TEINTES[graine % 7]); var b := Color(TEINTES[(graine * 3 + 2) % 7])
	for i in n:
		var y := 1. - 2. * (i + .5) / n; var w := i * 2.39996; var s := sqrt(1. - y * y); var d := Vector3(cos(w) * s, y, sin(w) * s) * r.randf_range(.92, 1.05); var c := a
		if genre == 1: d = Vector3(cos(w), .12 * r.randf_range(-1., 1.), sin(w)).rotated(Vector3.RIGHT, .5) if i > 40 else d * .45; c = b if i <= 40 else a
		elif genre == 2: d *= r.randf_range(.35, 1.); d.y = absf(d.y) * .8 + .2; c = Color("ffcf7a")
		elif genre == 3: d = d * (.5 if i % 2 == 0 else 1.); c = a if i % 2 == 0 else b
		m.set_instance_transform(i, Transform3D()); m.set_instance_color(i, c.srgb_to_linear()); m.set_instance_custom_data(i, Color(d.x, d.y, d.z, r.randf()))
	_mm[cle] = m; return m
func tirer(de: Vector3, haut: float, force: float, graine: int) -> void: _g.append({"o": de, "h": haut, "f": force, "g": graine, "t": 0., "m": null, "loin": force > 24.}); if force < 24.: Son.bruit("fusee", de, 1.)
@rpc("any_peer", "call_local", "reliable") func lance(k: int, graine: int) -> void:
	if k < 0 or k > 2: return
	var o := OU + Vector3(-.28 + k * .28, .55, 0); tirer(o, randf_range(24., 32.), 21., absi(graine) % 9999); for i in 14: jeu.fumee.souffler(o, Vector3(randf() - .5, 1.6, randf() - .5) * .8, .08, 1.6, .35)
	jeu.emotion("bravo", jeu.joueur.global_position)
func offres(q: Vector3) -> Array:
	var d := Vector2(q.x - OU.x, q.z - OU.z).length(); return [] if d > 1.5 else [d * .6, OU + Vector3(0, .95, 0), [["utiliser", "Tirer une fusée, %d jetons" % PRIX, func() -> void: if Catalogue.payer(PRIX): Son.bruit("meche", OU, .8); lance.rpc(randi() % 3, randi() % 9999)], ["choix2", "Tout tirer, %d jetons" % (PRIX * 4), _bouquet]]]
func _bouquet() -> void:
	if not Catalogue.payer(PRIX * 4): return
	for i in 9: lance.rpc(i % 3, randi() % 9999); await get_tree().create_timer(randf_range(.25, .7)).timeout
func _process(dt: float) -> void:
	var h := Reseau.horloge(); var u := posmod(h, VILLE); if u < 42000 and jeu.joueur != null and jeu.decor.ciel.heure > .2 and jeu.decor.ciel.heure < .93:   # la ville, de l'autre cote de la vallee
		var k := int(u / (900. if u < 34000 else 350.)) + int(h / VILLE) * 1000
		if k != _dernier: _dernier = k; var r := RandomNumberGenerator.new(); r.seed = k; tirer(Vector3(r.randf_range(-70., 70.), r.randf_range(-24., -12.), r.randf_range(-190., -140.)), r.randf_range(48., 78.), r.randf_range(34., 52.), r.randi() % 9999)
	if _g.is_empty(): return
	var cam := get_viewport().get_camera_3d(); var c := cam.global_position if cam != null else Vector3.ZERO
	for g in _g:
		g.t += dt; var monte: float = 1.15 if not g.loin else 1.6
		if g.t < monte:
			if not g.loin and randf() < dt * 60.: jeu.fumee.souffler(_haut(g, monte), Vector3(randf() - .5, -1., randf() - .5) * .8, .05, .9, .3)
			if not g.has("tr"): g.tr = _voir(2, g.g, .35 if not g.loin else 1.2, 2.2 if not g.loin else 6., .5)
			g.tr.global_position = _haut(g, monte); (g.tr.material_override as ShaderMaterial).set_shader_parameter("age", .12 + fmod(g.t, .10)); continue
		if g.m == null: g.tr.queue_free(); g.m = _voir(g.g % 4, g.g, .34 if not g.loin else 1.0, g.f, 2.9); g.m.global_position = _haut(g, monte); _claque(g.m.global_position, c, g.loin)
		(g.m.material_override as ShaderMaterial).set_shader_parameter("age", g.t - monte); if g.t - monte > 3.2: g.m.queue_free(); g.fin = true
	_g = _g.filter(func(g: Dictionary) -> bool: return not g.has("fin"))
func _haut(g: Dictionary, monte: float) -> Vector3: var u: float = clampf(g.t / monte, 0., 1.); return (g.o as Vector3) + Vector3(sin(g.g) * 3. * u, float(g.h) * (1. - (1. - u) * (1. - u)), cos(g.g) * 3. * u)
func _voir(genre: int, graine: int, grain: float, force: float, duree: float) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new(); m.multimesh = gerbe(genre, graine); var s := ShaderMaterial.new(); s.shader = load("res://decor/feu.gdshader"); s.set_shader_parameter("grain", grain); s.set_shader_parameter("force", force); s.set_shader_parameter("duree", duree); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3.ONE * -force, Vector3.ONE * force * 2.); add_child(m); return m
func _claque(o: Vector3, c: Vector3, loin: bool) -> void:
	# on voit d'abord, on entend apres
	await get_tree().create_timer(o.distance_to(c) / 340.).timeout; if not is_inside_tree(): return
	var d := (o - c).normalized() * 9.; Son.bruit("feu_loin" if loin else "feu", c + d, .30 if loin else 1.); if not loin: jeu.choc(c + d, .25)
