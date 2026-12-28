class_name Jeu extends Node3D
## La soiree : assemble la villa, l'eau, les potes, les objets, et ce qu'on peut y faire.
const POTES := {"ours": {"role": "bar", "ou": Vector3(-6.55, 0, .9), "cap": PI / 2}, "cochon": {"role": "canape", "siege": 8, "fume": "cigare"}, "chat": {"role": "poker", "siege": 1, "fume": "cigarette", "verre": true}, "lapin": {"role": "balade", "ou": Vector3(-1.6, 0, 1.2), "cap": 2.4, "chemin": [Vector3(-2.3, 0, 3.7), Vector3(-1.2, 0, 3.6), Vector3(2.6, 0, -4.4), Vector3(3.2, 0, -.6), Vector3(-2.6, 0, .4)]}, "canard": {"role": "nage", "ou": Vector3(2.4, -.4, -11.2), "cap": 0., "chemin": [Vector3(3.6, 0, -10.2), Vector3(3.4, 0, -12.6), Vector3(-1., 0, -12.8), Vector3(-3.4, 0, -11.6), Vector3(-.6, 0, -10.1)]}}
var decor: Decor; var eau: Eau; var fumee: Fumee; var billard: Billard; var joueur: Joueur; var mains: Mains; var potes: Array[Pote] = []; var gens: Array[Marcheur] = []; var sieges: Array[Transform3D] = []; var ballons: Array[RigidBody3D] = []; var queue: Node3D
var invite := ""; var invite_ou := Vector3.INF; var _faire := Callable(); var tir := 0.0; var au_billard := false; var angle := 0.0; var recharge := 0.0; var son: Node = null; var ligne: MeshInstance3D; var _sillage := 0.0; var ombre_max := 24

static func touches() -> void:
	var T := {"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A, KEY_LEFT], "droite": [KEY_D, KEY_RIGHT], "courir": [KEY_SHIFT], "sauter": [KEY_SPACE], "accroupir": [KEY_CTRL], "utiliser": [KEY_E], "fumer": [KEY_F], "cigare": [KEY_G], "tomber": [KEY_X], "pause": [KEY_ESCAPE], "aide": [KEY_TAB]}; var B := {"sauter": JOY_BUTTON_A, "utiliser": JOY_BUTTON_X, "fumer": JOY_BUTTON_Y, "accroupir": JOY_BUTTON_B, "courir": JOY_BUTTON_LEFT_STICK, "tomber": JOY_BUTTON_DPAD_DOWN, "cigare": JOY_BUTTON_DPAD_UP, "pause": JOY_BUTTON_START}; var A := {"gauche": [JOY_AXIS_LEFT_X, -1.], "droite": [JOY_AXIS_LEFT_X, 1.], "avancer": [JOY_AXIS_LEFT_Y, -1.], "reculer": [JOY_AXIS_LEFT_Y, 1.], "vue_gauche": [JOY_AXIS_RIGHT_X, -1.], "vue_droite": [JOY_AXIS_RIGHT_X, 1.], "vue_haut": [JOY_AXIS_RIGHT_Y, -1.], "vue_bas": [JOY_AXIS_RIGHT_Y, 1.], "agir": [JOY_AXIS_TRIGGER_RIGHT, 1.]}; var S := {"agir": MOUSE_BUTTON_LEFT, "pousser": MOUSE_BUTTON_RIGHT, "zoom_plus": MOUSE_BUTTON_WHEEL_UP, "zoom_moins": MOUSE_BUTTON_WHEEL_DOWN}
	for n: String in T.keys() + A.keys() + S.keys():
		if not InputMap.has_action(n): InputMap.add_action(n, .2)
	for n: String in T:
		for k: int in T[n]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(n, e)
	for n: String in B: var e := InputEventJoypadButton.new(); e.button_index = B[n]; InputMap.action_add_event(n, e)
	for n: String in A: var e := InputEventJoypadMotion.new(); e.axis = A[n][0]; e.axis_value = A[n][1]; InputMap.action_add_event(n, e)
	for n: String in S: var e := InputEventMouseButton.new(); e.button_index = S[n]; InputMap.action_add_event(n, e)

func _siege(x: float, y: float, h: float, cap: float) -> void: sieges.append(Transform3D(Basis(Vector3.UP, cap), Vector3(x, h, -y)))

func monter_doucement(dire: Callable) -> void:   # la meme chose en laissant respirer l'ecran de chargement
	decor = Decor.new(); add_child(decor); dire.call(.6); await get_tree().process_frame; monter(); dire.call(1.); await get_tree().process_frame
func monter() -> void:   # le lourd, une seule fois
	if decor == null: decor = Decor.new(); add_child(decor)
	_tableaux(); eau = Eau.new(decor); add_child(eau); fumee = Fumee.new(); add_child(fumee); billard = Billard.new(decor.infos.billard); add_child(billard)
	for s: Array in decor.infos.seats: _siege(s[0] + cos(s[2]) * .02, s[1] + sin(s[2]) * .02, .49, float(s[2]) + PI / 2)   # chaises de poker
	_siege(6.82, 2.85, .47, -PI / 2); _siege(6.82, 2.2, .47, -PI / 2); _siege(6.82, 1.55, .47, -PI / 2) 
	for y: float in [-3.3, -2.3, -1.2, -.1, .9]: _siege(-4.55, y, .77, -PI / 2)
	queue = Objets.queue(); add_child(queue); queue.visible = false; ligne = Objets.piece(BoxMesh.new(), Objets.matiere("vivant", {"teinte": Color("fff6df"), "emission": .8})); ligne.visible = false; add_child(ligne)
	for d: Array in [[Vector3(-3.4, .3, -7.2), .21, .16, true], [Vector3(4.6, .3, -6.6), .125, .43, false], [Vector3(-1.5, .1, -11.6), .21, .16, true]]: var b := Objets.ballon(d[1], d[2], d[3]); b.position = d[0]; add_child(b); ballons.append(b); b.body_entered.connect(func(_x: Node) -> void: if son != null and b.linear_velocity.length() > 1.: son.jouer("ballon", b.global_position, clampf(b.linear_velocity.length() / 6., .1, 1.))); b.contact_monitor = true; b.max_contacts_reported = 2
	eau.actif = true; billard.choc.connect(func(o: Vector3, f: float) -> void: if son != null and f > .02: son.jouer("bille", o, f))

func _tableaux() -> void:   # aux murs du salon : les habitues, et le plongeon de l'annee derniere
	for t: Array in [["portrait_ours", Vector3(7.980, 2.385, 1.35), Vector2(.522, .776), Vector4(.079, .02, .842, 1.)], ["portrait_chat", Vector3(7.980, 2.385, .55), Vector2(.522, .776), Vector4(.079, .02, .842, 1.)], ["plongeon", Vector3(7.970, 2.47, -2.2), Vector2(1.180, .692), Vector4(.0, .02, .96, .98)]]:
		if not ResourceLoader.exists("res://menu/ecrans/%s.jpg" % t[0]): continue
		var q := QuadMesh.new(); q.size = t[2]; var m := Objets.matiere("vivant", {}).duplicate() as ShaderMaterial; m.shader = load("res://decor/tableau.gdshader"); m.set_shader_parameter("image", load("res://menu/ecrans/%s.jpg" % t[0])); var c: Vector4 = t[3]; m.set_shader_parameter("cadre", Vector4(c.x, c.y * .5, c.z, minf(c.w, .98))); var o := Objets.piece(q, m); o.position = t[1]; o.rotation.y = -PI / 2; add_child(o)

func peupler(espece: String, tenue: Variant = null, teintes := {}) -> void:
	for g in gens: g.queue_free()
	gens.clear(); potes.clear(); joueur = Joueur.new(espece, tenue, teintes); add_child(joueur); joueur.aller(Transform3D(Basis(Vector3.UP, PI + .5), Vector3(3.1, .02, -4.2))); joueur.lacet = PI + 2.55; joueur.tangage = -.10; gens.append(joueur); mains = Mains.new(joueur, fumee); joueur.add_child(mains)
	for e: String in POTES:
		if e == espece: continue
		var d: Dictionary = POTES[e]; var b := Pote.new(e); add_child(b); b.role = d.role; b.regarde = joueur; potes.append(b); gens.append(b); b.mains = Mains.new(b, fumee); b.add_child(b.mains); b.mains.auto = true
		if d.has("siege"): b.aller(sieges[d.siege]); b.asseoir(sieges[d.siege]); b.p._ass = 1.
		else: b.aller(Transform3D(Basis(Vector3.UP, d.cap), d.ou))
		for c: Vector3 in d.get("chemin", []): b.chemin.append(c)
		if d.has("fume"): b.mains.allumer(d.fume == "cigare")
		if d.has("verre"): b.mains.servir()
	for g in gens:
		g.plouf.connect(func(o: Vector3, f: float) -> void: eau.eclabousser(o, f); if son != null: son.jouer("plouf", o, clampf(f, .3, 1.)))
		g.heurt.connect(func(o: Vector3, f: float) -> void: if son != null: son.jouer("bousculade", o, f * .7))
		g.pas.connect(func(o: Vector3, f: float) -> void: if son != null: son.jouer("pas_dehors" if o.z < -5. else "pas", o, f))

func _process(dt: float) -> void:
	if joueur == null: return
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
	_choisir(dt)

func _flotte(o: RigidBody3D) -> bool: return absf(o.position.x) < 5. and absf(o.position.z + 11.4) < 2.4 and o.position.y < 0.05
func _physics_process(dt: float) -> void:
	for o in ballons:
		if _flotte(o):
			var r: float = (o.get_child(0) as CollisionShape3D).shape.radius; var f := clampf((Eau.Y + .008 * sin(o.position.x * 2.1 + Time.get_ticks_msec() * .0013) - o.position.y + r) / (2. * r), 0., 1.)   # part immergee
			if f > 0.:   # Archimede sur le volume immerge, puis la trainee de l'eau
				var v := o.linear_velocity; if v.y < -1.2 and f < .5: eau.eclabousser(Vector3(o.position.x, Eau.Y, o.position.z), clampf(-v.y * .12, .1, .8)); if son != null: son.jouer("plouf", o.position, clampf(-v.y * .1, .15, .6))
				var vol := 4.19 * r * r * r * f * f * (3. - 2. * f); var a := minf(1000. * vol * 9.8 / o.mass, 42.); var k := exp(-dt * (1.6 + v.length() * .9) * f); o.linear_velocity = Vector3(v.x * k, (v.y + a * dt) * exp(-dt * 7. * f), v.z * k); o.angular_velocity *= exp(-dt * 1.4 * f)

# ------------------------------------------------------------------ ce qu'on peut faire ici
func _choisir(dt: float) -> void:
	invite = ""; invite_ou = Vector3.INF; _faire = Callable(); var j := joueur
	if j.p.chute != null or not j.actif: ligne.visible = false; return
	if au_billard: _jouer_billard(dt); return
	var q := j.global_position; var av := j.p.global_basis.orthonormalized().z
	if j.siege != null: invite = "Se lever"; _faire = j.lever_du_siege
	else:
		var d := 1.25; var k := -1
		for i in sieges.size():
			var e := Vector2(sieges[i].origin.x - q.x, sieges[i].origin.z - q.z); var pris := gens.any(func(g: Marcheur) -> bool: return g != j and g.siege != null and (g.siege as Transform3D).origin.distance_to(sieges[i].origin) < maxf((g.large + j.large) * .82, .1))
			if e.length() < d and not pris: d = e.length(); k = i
		if k >= 0: invite = "S'asseoir"; invite_ou = sieges[k].origin + Vector3(0, .32, 0); _faire = func() -> void: j.asseoir(sieges[k])
		var bd := (Vector2(q.x, q.z) - Vector2(billard.position.x, billard.position.z)).abs() - Vector2(billard.a, billard.b)
		if maxf(bd.x, bd.y) < .75 and k < 0: invite = "Jouer au billard"; invite_ou = Vector3(clampf(q.x, billard.position.x - billard.a, billard.position.x + billard.a), 1.08, clampf(q.z, billard.position.z - billard.b, billard.position.z + billard.b)); _faire = _au_billard
	if absf(q.x + 4.7) < 1.1 and q.z > -1.6 and q.z < 4. and (j.siege != null or invite == "" or mains.verre == null): if mains.verre == null or mains.niveau < .1: invite = "Prendre une bière"; invite_ou = Vector3(-5.35, 1.45, q.z); _faire = mains.servir
	for o in ballons:
		if o.global_position.distance_to(q + Vector3(0, .2, 0)) < 1.0 and invite == "": invite = "Lancer le ballon"; invite_ou = o.global_position + Vector3(0, .45, 0); _faire = func() -> void: o.linear_velocity = av * 5.2 + Vector3.UP * 4.4; o.angular_velocity = j.p.global_basis.x * 6.
	if Input.is_action_just_pressed("utiliser") and _faire.is_valid(): _faire.call()
	if Input.is_action_just_pressed("fumer"): if mains.fume != null and not mains.cigare: mains.allumer() 
	elif Input.is_action_just_pressed("cigare"): if mains.fume != null and mains.cigare: mains.allumer()
	if Input.is_action_just_pressed("fumer") and mains.fume == null: mains.allumer(false)
	if Input.is_action_just_pressed("cigare") and mains.fume == null: mains.allumer(true)
	if Input.is_action_just_pressed("agir"): if mains.verre != null: mains.boire()
	elif Input.is_action_just_pressed("agir"): mains.tirer()
	if Input.is_action_just_pressed("tomber") and j.siege == null: j.p.tomber(av * 1.5 + Vector3(0, 1.5, 0), j.p.global_basis.x * 2.)
	if Input.is_action_just_pressed("pousser"): pousser()

func pousser() -> void:
	var j := joueur; var av := j.p.global_basis.orthonormalized().z; _geste = .45
	for g in gens:
		if g != j and g.siege == null and g.p.chute == null and (g.global_position - j.global_position).length() < 1.35 and (g.global_position - j.global_position).normalized().dot(av) > .4: g.p.tomber(av * 3.4 * clampf(j.t.masse / g.t.masse, .5, 1.7) + Vector3(0, 1.6, 0), av.cross(Vector3.UP) * -3.); if son != null: son.jouer("bousculade", g.global_position, .9)
var _geste := 0.0

func _au_billard() -> void:
	au_billard = true; joueur.actif = false; joueur.actif = true; joueur.vise = true; joueur.velocity = Vector3.ZERO; joueur.set_physics_process(false); mains.poser(); if mains.fume != null: mains.allumer()
	angle = (Vector2(billard.a * .5, 0) - billard.p[0]).angle(); tir = 0.

func quitter_billard() -> void: au_billard = false; joueur.vise = false; joueur.set_physics_process(true); queue.visible = false; ligne.visible = false; joueur.p.buts = {"G": null, "D": null}; joueur.p.accroupi = 0.; joueur.lacet = joueur.cam.global_rotation.y; joueur.reset_physics_interpolation()

func _jouer_billard(dt: float) -> void:
	var j := joueur; var pret := not billard.bouge; invite = "Maintiens le clic, relâche pour tirer" if pret else ""; var b := Vector3(billard.p[0].x, 0, billard.p[0].y) + billard.position; j.p.regard = b
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: angle += Input.get_last_mouse_velocity().x * dt * .0011
	angle += Input.get_axis("gauche", "droite") * dt * .8; var d := Vector3(cos(angle), 0, sin(angle)); var g := d.cross(Vector3.UP) * -1.
	if pret:
		if Input.is_action_pressed("agir"): tir = minf(tir + dt * .75, 1.)
		elif tir > .03: billard.tirer(Vector2(cos(angle), sin(angle)), tir); tir = -.35
	if tir < 0.: tir = minf(tir + dt * 1.2, 0.)
	var t := absf(d.x) / maxf(billard.a + .52, .1); t = maxf(t, 0.); var o := Vector2(billard.p[0].x, billard.p[0].y); var k := 0.05
	while absf(o.x - d.x * k) < billard.a + .36 and absf(o.y - d.z * k) < billard.b + .36: k += .02
	var pied := b - d * k; j.global_position = Vector3(pied.x, 0.01, pied.z) + g * .10; j.cap = atan2(d.x, d.z); j.p.accroupi = lerpf(j.p.accroupi, .95 if pret or tir < 0. else .1, 1. - exp(-dt * 8.)); j.p.vitesse = Vector3.ZERO; j.p.au_sol = true
	var bout := b - d * (.045 + .20 * maxf(tir, 0.) - (.10 if tir < -.2 else 0.)); var haut := (d + Vector3(0, -.10, 0)).normalized(); queue.visible = pret or tir < 0.; queue.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, haut)), bout); var L := (j.p.la + j.p.lb) * j.p.ech
	var chev := bout - haut * minf(.24, k * .45) + Vector3(0, -.012, 0); var tal := bout - haut * minf(k + .12, 1.2); j.p.buts.G = {"pos": chev - d * .06 + Vector3(0, .03, 0), "doigts": (d + Vector3(0, -.35, 0)).normalized(), "pouce": -g if false else g * -1., "w": 1., "serre": .15}; j.p.buts.D = {"pos": tal + Vector3(0, .03, 0) - g * -.02, "doigts": (Vector3(0, -1, 0) + g * .3).normalized(), "pouce": d, "w": 1., "serre": .95}
	var v := billard.viser(Vector2(cos(angle), sin(angle))); ligne.visible = pret and tir >= 0.; var lg: float = v[0]; ligne.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled_local(Vector3(.0022, .0008, lg)), b + d * lg * .5 - Vector3(0, Billard.R - .001, 0))
	var cp := b - d * (.60 + .14 * maxf(tir, 0.)) + Vector3(0, .47, 0); j.cam.global_position = j.cam.global_position.lerp(cp, 1. - exp(-dt * 6.)); j.cam.global_basis = j.cam.global_basis.slerp(Basis.looking_at(b + d * .42 - j.cam.global_position), 1. - exp(-dt * 7.)).orthonormalized()
	if billard.bouge and tir >= 0.: j.p.buts = {"G": null, "D": null}   # le coup est parti : on se redresse et on regarde
	if Input.is_action_just_pressed("utiliser"): quitter_billard()
