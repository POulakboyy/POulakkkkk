class_name Joueur extends Marcheur
## Clavier, souris ou manette, et camera qui suit par-dessus l'epaule.
var cam := Camera3D.new(); var lacet := 0.0; var tangage := -.12; var recul := 2.9; var _r := 2.9; var _c := Vector3.INF; var _mains: Mains = null; var actif := true; var vise := false; var sensible := .0024; var _pousse := 0.0; var secousse := 0.0; var _bascule_c := false; var _bascule_a := false
func _ready() -> void: cam.fov = 58.; cam.near = .06; cam.far = 900.; cam.top_level = true; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.make_current()
func _unhandled_input(e: InputEvent) -> void:
	if not actif: return
	if Roue.ici != null and Roue.ici.ouverte: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: lacet -= e.relative.x * sensible; tangage = clampf(tangage - e.relative.y * sensible * (-1. if Reglages.d.inverse else 1.), -1.15, .75)
	if e.is_action_pressed("zoom_plus"): recul = maxf(recul - .3, 1.5)
	if e.is_action_pressed("zoom_moins"): recul = minf(recul + .3, 4.6)
	if e.is_action_pressed("sauter"): veut_sauter = .13
	if e.is_action_pressed("courir") and not e.is_echo(): _bascule_c = not _bascule_c
	if e.is_action_pressed("accroupir") and not e.is_echo(): _bascule_a = not _bascule_a
func _physics_process(dt: float) -> void:
	var v := Input.get_vector("gauche", "droite", "avancer", "reculer") if actif and not (Manette.active and Roue.ici != null and Roue.ici.ouverte) else Vector2.ZERO; envie = Basis(Vector3.UP, lacet) * Vector3(v.x, 0, v.y); courir = actif and (_bascule_c if Reglages.d.courir_b else Input.is_action_pressed("courir")); if v.length() < .1: _bascule_c = false
	; maintient = actif and Input.is_action_pressed("sauter"); accroupir = actif and (_bascule_a if Reglages.d.accroupi_b else Input.is_action_pressed("accroupir"))
	_pousse = _pousse + dt if siege != null and v.length() > .5 else 0.
	if _pousse > .22: lever_du_siege()
	super(dt)
func _process(dt: float) -> void:
	var s := Input.get_vector("vue_gauche", "vue_droite", "vue_haut", "vue_bas") if actif and not (Roue.ici != null and Roue.ici.ouverte) else Vector2.ZERO; s = Manette.courbe(s) * Reglages.d.stick / 5.; lacet -= s.x * dt * 3.4; tangage = clampf(tangage - s.y * dt * 2.3 * (-1. if Reglages.d.inverse else 1.), -1.15, .75)
	var b := Basis(Vector3.UP, lacet) * Basis(Vector3.RIGHT, tangage); p.regard = p.global_position + Vector3(0, p.R[p.N.tete].y * p.ech + .12, 0) - b.z * 5.; super(dt)
	if vise: return
	var h: float = float(p.modele.infos.mesures.ty) * p.ech; var but := p.chute.centre() + Vector3(0, .35, 0) if p.chute != null else p.global_position + Vector3(0, h * (.98 if siege == null else .86) + p.P[0].y * .25 - p.R[0].y * .25, 0)
	_c = but if _c == Vector3.INF or _c.distance_to(but) > 3. else Vector3(lerpf(_c.x, but.x, 1. - exp(-dt * 18.)), lerpf(_c.y, but.y, 1. - exp(-dt * 9.)), lerpf(_c.z, but.z, 1. - exp(-dt * 18.)))
	var ep := b.x * (.34 if not Reglages.d.epaule else -.34) * clampf(recul / 2.9, .6, 1.); var dir := (b.z * recul + ep); var r := PhysicsShapeQueryParameters3D.new(); var sp := SphereShape3D.new(); sp.radius = .16; r.shape = sp; r.transform = Transform3D(Basis(), _c); r.motion = dir; r.collision_mask = 1; var k: float = get_world_3d().direct_space_state.cast_motion(r)[0]; var but_r := maxf(k, .12); _r = but_r if but_r < _r else lerpf(_r, but_r, 1. - exp(-dt * 5.)); var pos := _c + dir * _r; pos.y = maxf(pos.y, .16 if not dans_eau else .1)
	if absf(pos.x) < 5.2 and absf(pos.z + 11.4) < 2.6: pos.y = maxf(pos.y, Eau.Y + .34)   # la camera reste au sec
	cam.global_transform = Transform3D(b, pos); cam.fov = lerpf(cam.fov, float(Reglages.CHAMPS[Reglages.d.champ]) + (7. if Reglages.d.secousse else 0.) * p.course * clampf(p.vitesse.length() / 4.5, 0., 1.), 1. - exp(-dt * 5.))
	secousse = maxf(secousse - dt * 1.6, 0.); var iv: float = _mains.ivresse if _mains != null else 0.
	if Reglages.d.secousse and (secousse > 0. or iv > .1): var s2 := secousse * secousse * .06; cam.rotate_object_local(Vector3.RIGHT, randf_range(-s2, s2)); cam.rotate_object_local(Vector3.BACK, randf_range(-s2, s2) + sin(p.temps * .9) * .035 * iv)
	p.visible = pos.distance_to(_c) > .5
	if cam.current:   # personne ne bouche la vue : qui est colle a la camera s'efface
		for g: Marcheur in get_tree().get_nodes_in_group("gens"):
			if g != self and not g.has_meta("cache") and g.collision_layer != 0: var q := g.p.global_position; q.y = clampf(pos.y, q.y, q.y + g.taille); g.p.visible = q.distance_to(pos) > g.epais + .10
