class_name Marcheur extends CharacterBody3D
## Deplacement commun au joueur et aux potes : elan, freinage, virages, sauts, marches, nage, bousculades.
const TRAITS := {"ours": {"marche": 1.40, "course": 3.9, "saut": .55, "masse": 2.2}, "chat": {"marche": 1.35, "course": 4.3, "saut": 1.05, "masse": .8}, "lapin": {"marche": 1.40, "course": 4.6, "saut": 1.45, "masse": .75}, "cochon": {"marche": 1.25, "course": 3.6, "saut": .6, "masse": 1.6}, "canard": {"marche": .85, "course": 2.6, "saut": .8, "masse": .5}}
const EAU := -.12
var p: Perso; var t: Dictionary; var envie := Vector3.ZERO; var courir := false; var veut_sauter := 0.0; var maintient := false; var accroupir := false
var _sol_t := 0.0; var _vy := 0.0; var dans_eau := false; var siege: Variant = null; var cap := 0.0; var _releve := 0.0; var forme := CollisionShape3D.new(); var large := .3; var epais := .25; var taille := 1.; var _heurt := 0.0
var monture: Vehicule = null; var place := 0
signal plouf(ou: Vector3, force: float)
signal pas(ou: Vector3, force: float)
signal heurt(ou: Vector3, force: float)
signal touche(b: RigidBody3D)

func _init(e := "ours", tenue: Variant = null, teintes := {}) -> void:
	p = Perso.new(e, tenue, teintes); t = TRAITS[e]; add_child(p); var me: Dictionary = p.modele.infos.mesures; var c := CapsuleShape3D.new(); c.radius = clampf(float(me.v[0]) * p.ech * .92, .17, .36); c.height = maxf((float(me.ty) + .1) * p.ech, c.radius * 2.1); forme.shape = c; forme.position.y = c.height / 2 + .01; add_child(forme)
	collision_layer = 2; collision_mask = 1 | 4; large = (float(me.v[0]) + float(me.br[0]) * 1.35) * p.ech; epais = maxf(float(me.v[1]), float(me.p[1])) * p.ech + .05; taille = (float(me.ty) + .1) * p.ech; floor_snap_length = .22; floor_max_angle = deg_to_rad(50); platform_floor_layers = 1; platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING; p.top_level = true; p.pente = sol_sous

func _enter_tree() -> void: add_to_group("gens")

func sol_sous(q: Vector3) -> float:
	if not is_inside_tree(): return global_position.y
	var r := PhysicsRayQueryParameters3D.create(q + Vector3(0, .45, 0) if absf(q.y - global_position.y) < 1. else Vector3(q.x, global_position.y + .45, q.z), Vector3(q.x, global_position.y - .5, q.z), 1); var h := get_world_3d().direct_space_state.intersect_ray(r); return h.position.y if not h.is_empty() else global_position.y

func quitter_engin() -> void:   # sans attendre la confirmation de l'hote
	if monture != null: var v := monture; v.occupants[place] = 0; v.jeu.garage.demander("descendre", v.n); demonter()
func aller(tr: Transform3D) -> void:
	quitter_engin(); global_position = tr.origin; cap = tr.basis.get_euler().y; velocity = Vector3.ZERO; p.placer(Transform3D(Basis(Vector3.UP, cap), tr.origin)); reset_physics_interpolation()

func _physics_process(dt: float) -> void:
	if p.chute != null: _au_tapis(dt); return
	if monture != null: _en_selle(); return
	if siege != null: _assis(); return
	var au_sol := is_on_floor(); _sol_t = .12 if au_sol else _sol_t - dt; veut_sauter -= dt; var bassin := absf(global_position.x) < 5.0 and global_position.z < -9.0 and global_position.z > -13.8; var h := (forme.shape as CapsuleShape3D).height; var etait := dans_eau; dans_eau = bassin and global_position.y < EAU - h * .30
	if dans_eau: p._humide = 1.
	if dans_eau and not etait: plouf.emit(Vector3(global_position.x, EAU, global_position.z), clampf(-velocity.y * .22 + .3, .3, 1.6))
	if _releve > 0.: envie = Vector3.ZERO; veut_sauter = 0.
	var cible: Vector3 = envie.limit_length(1.) * (t.course if courir else t.marche) * (.5 if accroupir else 1.) * (.55 if dans_eau else 1.); var vh := Vector3(velocity.x, 0, velocity.z)
	# elan : on part vite, on freine fort, un demi-tour coute de la vitesse
	var contre: bool = vh.length() > .5 and cible.length() > .1 and vh.normalized().dot(cible.normalized()) < -.2; var acc: float = (3.2 if dans_eau else 4.5 if not au_sol else 20. if contre else 11. / sqrt(t.masse) + 3. if cible.length() > vh.length() else 15.); vh = vh.move_toward(cible, acc * dt)
	if cible.length() > .1 and au_sol and not contre: vh = vh.slerp(cible.normalized() * vh.length(), 1. - exp(-dt * 7.)) if vh.length() > .05 else vh
	if envie.length() > .1: var v := atan2(envie.x, envie.z); cap = rotate_toward(cap, v, dt * lerpf(11., 6.5, clampf(vh.length() / 4.5, 0, 1)) * (.55 if not au_sol else 1.) * clampf(absf(wrapf(v - cap, -PI, PI)) * 2.2, .15, 1.))
	if dans_eau:
		var fond := EAU - h * .58; _vy = lerpf(velocity.y, 0., 1. - exp(-dt * 3.2)) + ((fond - global_position.y) * 14. + sin(p.temps * 1.8) * .25) * dt
		if veut_sauter > 0. or (is_on_wall() and envie.dot(-get_wall_normal()) > .5 and _bord()): _vy = 5.6 if _bord() else 2.2; veut_sauter = 0.; p.tasse.v += .5
	else:
		_vy = velocity.y
		if veut_sauter > 0. and _sol_t > 0.: _vy = sqrt(2. * 15. * float(t.saut)); veut_sauter = 0.; _sol_t = 0.; p.tasse.v += .9; floor_snap_length = 0.
		elif not au_sol: _vy -= (15. if _vy > 0. and maintient else 26. if _vy > 0. else 21.) * dt; floor_snap_length = .22; _vy = maxf(_vy, -3.0 if p.espece == "canard" and maintient else -18.)
		else: _vy = -1.; floor_snap_length = .22
	velocity = Vector3(vh.x, _vy, vh.z); var avant_y := velocity.y; _marche(vh, dt); move_and_slide()
	if is_on_floor() and not au_sol and avant_y < -2.: p.atterrir(-avant_y); pas.emit(global_position, clampf(-avant_y / 8., .3, 1.)); if avant_y < -11.: p.tomber(Vector3(0, 0, 0))
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var q := c.get_collider()
		if q is RigidBody3D: touche.emit(q); var f := (-c.get_normal() * maxf(vh.length(), .6) * 1.3 + Vector3(0, .35, 0)); (q as RigidBody3D).apply_impulse((f - (q as RigidBody3D).linear_velocity * .5) * minf((q as RigidBody3D).mass, 6.) * .55, c.get_position() - q.global_position)
	_cotoyer(dt); _se_relever(dt); p.accroupi = lerpf(p.accroupi, 1. if accroupir or _releve > .45 else 0., 1. - exp(-dt * (9. if _releve <= 0. else 5.))); p.nage = move_toward(p.nage, (1. if envie.length() > .1 else .35) if dans_eau else 0., dt * 3.); p.au_sol = is_on_floor() and not dans_eau; p.vitesse = get_real_velocity()

func _marche(vh: Vector3, dt: float) -> void:   # monte seul les petites marches
	if not is_on_floor() or vh.length() < .2: return
	var d := vh * dt * 2.5; var tr := global_transform
	if not test_move(tr, d): return
	var haut := Vector3(0, .32, 0)
	if test_move(tr, haut) or test_move(tr.translated(haut), d): return
	var k := KinematicCollision3D.new()
	if test_move(tr.translated(haut + d), -haut, k) and k.get_normal().y > .7: global_position.y += haut.y + k.get_travel().y + .005

func _se_relever(dt: float) -> void:   # une main au sol, on ramasse ses jambes, puis on pousse
	if _releve <= 0.: return
	_releve -= dt; var k := smoothstep(1.15, .95, _releve) * smoothstep(.30, .55, _releve); var b := p.global_basis.orthonormalized(); var c := "D"; var w := {"pos": p.global_position + b.z * .34 * p.ech - b.x * .26 * p.ech + Vector3(0, .05, 0), "doigts": (b.z * .8 - Vector3.UP * .5).normalized(), "pouce": b.x, "w": k, "serre": .1}; p.buts[c] = w if _releve > 0. else null

# ------------------------------------------------------------------ les autres : on se frole, on s'ecarte, on se bouscule, jamais l'un dans l'autre
func rayon(d: Vector3) -> float: var l := Vector2(d.dot(Vector3(cos(cap), 0, -sin(cap))) / large, d.dot(Vector3(sin(cap), 0, cos(cap))) / epais); return 1. / maxf(l.length(), .5)   # encombrement dans une direction : large d'epaules, moins epais
func _cotoyer(dt: float) -> void:
	_heurt -= dt; var gene := Vector3.ZERO; var bouge := Vector3.ZERO
	for g: Marcheur in get_tree().get_nodes_in_group("gens"):
		if g == self or g.collision_layer == 0: continue
		var dy := global_position.y - g.global_position.y
		if g.p.chute != null: bouge += _enjamber(g); continue
		if absf(dy) > maxf(taille, g.taille) or not g.p.visible and g.has_meta("cache"): continue
		var d := g.global_position - global_position; d.y = 0; var l := d.length(); var n := d / l if l > .01 else Vector3(sin(cap + 1.6), 0, cos(cap + 1.6)); var r := rayon(n) + g.rayon(-n); var e := l - r
		if dy > g.taille * .62:   # saut sur la tete : on rebondit, et l'autre plie
			if l < g.large and velocity.y < -.5: g.p.tasse.v -= 2.6; heurt.emit(g.global_position + Vector3(0, g.taille, 0), .5); velocity.y = 4.2; velocity += -n * .8
			continue
		if e > .22: continue
		var pese: float = 1. if g.siege != null else g.t.masse / (t.masse + g.t.masse); gene -= n * smoothstep(.22, -.02, e) * (1. if g.siege == null else .6); var vn := (velocity - g.velocity).dot(n)
		if e < 0.:
			bouge += n * e * minf(pese * dt * 16., 1.)
			if vn > 0.: velocity -= n * vn * pese * .45
			if vn > 1.1 and _heurt < 0.:
				_heurt = .35; heurt.emit(global_position + n * r * .5 + Vector3(0, taille * .6, 0), clampf(vn / 4., .2, 1.)); p.bousculer(-n * vn * .5)
				if g.siege == null: g.pousse(n * vn * clampf(t.masse / g.t.masse, .4, 1.8), courir)
				else: g.p.bousculer(n * vn * .5)
	if bouge.length() > .0005: move_and_collide(bouge)
	p.gene = p.gene.lerp(gene.limit_length(1.), 1. - exp(-dt * 7.))

func _enjamber(g: Marcheur) -> Vector3:   # quelqu'un est par terre : on le contourne, on le pousse un peu du pied
	var m := Vector3.ZERO
	for k: String in ["hanches", "poitrine", "tete"]:
		var c: RigidBody3D = g.p.chute.corps[k]; var d := c.global_position - global_position; if absf(d.y) > .6: continue
		d.y = 0; var l := d.length(); var r: float = epais + ((c.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius * .8
		if l < r and l > .01: m += d / l * (l - r) * .22; c.apply_central_impulse(d / l * c.mass * minf(velocity.length(), 2.) * .10)
	return m

func _bord() -> bool: return absf(global_position.x) > 4.2 or global_position.z > -9.8 or global_position.z < -13.0
func pousse(v: Vector3, fort := false) -> void:
	velocity += Vector3(v.x, 0, v.z) * .5; p.bousculer(v)
	if fort and v.length() > 3.2 and p.chute == null: p.tomber(v * .75 + Vector3(0, 1.2, 0))

func _au_tapis(_dt: float) -> void:
	global_position = p.chute.centre() - Vector3(0, .3, 0); forme.disabled = true; velocity = Vector3.ZERO
	if (p.chute.calme > .5 and p.chute.duree > 1.2) or p.chute.duree > 5.: p.relever(); _releve = 1.15; p.accroupi = 1.; global_position = p.global_position + Vector3(0, .02, 0); cap = p.rotation.y; forme.disabled = false; reset_physics_interpolation()

func monter(v: Vehicule, k: int) -> void:
	if siege != null: lever_si_assis()
	if monture == null: Son.bruit("tissu" if v.a_cheval(k) else "portiere", v.siege(k).origin, .7)
	monture = v; place = k; forme.disabled = true; collision_layer = 0; dans_eau = false; p.visible = true; p.ecarte = v.ecart(k); p.pente = Callable(); velocity = Vector3.ZERO; p._rendre()
func demonter(ejecte := false) -> void:   # du cote de sa place d'abord, puis la ou il y a de l'espace
	var v := monture; if v == null: return
	var k := place; monture = null; place = 0; p.assise = null; p.ecarte = 0.; p.incline = 0.; p.pente = sol_sous; collision_layer = 2; p._rendre(); forme.disabled = false; var b := v.vue.basis; cap = atan2(b.z.x, b.z.z); var s := v.siege(k).origin; p.global_rotation = Vector3(0, cap, 0)
	if ejecte: global_position = s + Vector3(0, .3, 0); p.global_position = global_position; reset_physics_interpolation(); return
	var c := 1. if (v.T.places[k] as Vector3).x >= 0. else -1.; var l: float = (v.T.demi as Vector3).x + large + .16; var ou := s + Vector3(0, .9, 0); var esp := get_world_3d().direct_space_state
	for d: Vector3 in [b.x * c * l, b.x * -c * l, b.z * -2.6, b.z * 2.8]:
		var q := v.vue.origin + b.z * (v.T.places[k] as Vector3).z * (1. if absf(d.dot(b.x)) > .1 else 0.) + d; var r := PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.3, 0), q - Vector3(0, 2., 0), 1); r.exclude = [v.get_rid()]; var h := esp.intersect_ray(r); if h.is_empty(): continue
		var f := PhysicsShapeQueryParameters3D.new(); f.shape = forme.shape; f.transform = Transform3D(Basis(), (h.position as Vector3) + Vector3(0, .06, 0) + forme.position); f.collision_mask = 1; f.exclude = [get_rid(), v.get_rid()]; if esp.intersect_shape(f, 1).is_empty(): ou = (h.position as Vector3) + Vector3(0, .03, 0); break
	global_position = ou; velocity = v.vitesse * .8; Son.bruit("tissu" if v.a_cheval(k) else "portiere", s, .6); reset_physics_interpolation(); if v.vitesse.length() > 4.5: p.tomber(v.vitesse + Vector3(0, 1.4, 0), v.vitesse.cross(Vector3.UP) * -.6)
func _en_selle() -> void: velocity = Vector3.ZERO; global_position = monture.siege(place).origin; p.vitesse = Vector3.ZERO; p.au_sol = true
func _assis() -> void: velocity = Vector3.ZERO; p.vitesse = Vector3.ZERO; p.au_sol = true
func asseoir(s: Transform3D) -> void: quitter_engin(); siege = s; p.assise = s; cap = s.basis.get_euler().y; forme.disabled = true; global_position = Vector3(s.origin.x, 0.0, s.origin.z)
func lever_si_assis() -> void: if siege != null: lever_du_siege()
func lever_du_siege() -> void:   # se releve du cote libre : devant un canape, a cote ou derriere un tabouret de bar
	var s: Transform3D = siege; siege = null; p.assise = null; forme.disabled = false; var av := s.basis.z.normalized(); var co := s.basis.x.normalized(); var haut := s.origin.y > .65; var ou := Vector3(s.origin.x, .02, s.origin.z) + av * .55
	for d: Vector3 in ([co * .62 - av * .12, co * -.62 - av * .12, av * -.70, av * .55] if haut else [av * .55, av * .75, co * .7, co * -.7, av * -.8]):
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = forme.shape; q.transform = Transform3D(Basis(), Vector3(s.origin.x, .04, s.origin.z) + d + forme.position); q.collision_mask = 1 | 2; q.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): ou = Vector3(s.origin.x, .02, s.origin.z) + d; break
	global_position = ou; reset_physics_interpolation()

func _process(dt: float) -> void:
	if monture != null and p.chute == null:
		var v := monture; p.global_transform = v.pieds(place, self).orthonormalized(); p.assise = v.assise_de(self, place); cap = atan2(v.vue.basis.z.x, v.vue.basis.z.z); v.tenir(p, place); p.animer(minf(dt, .05)); return
	if p.chute == null: p.global_position = get_global_transform_interpolated().origin if siege == null else Vector3(siege.origin.x, 0, siege.origin.z); p.global_rotation = Vector3(0, lerp_angle(p.global_rotation.y, cap, 1. - exp(-dt * 24.)), 0)
	var a := [p.pieds.G.pose, p.pieds.D.pose]; p.animer(minf(dt, .05)); var i := 0
	for c: String in ["G", "D"]:
		if p.pieds[c].pose and not a[i] and p.marche and p.au_sol: pas.emit(p.pieds[c].p, .25 + .5 * p.course)
		i += 1
