class_name Pote extends Marcheur
## Un ami mene par l'ordinateur, pour que la soiree vive meme seul.
var mains: Mains; var role := ""; var etape := 0; var chemin: Array[Vector3] = []; var pause := 1.0; var regarde: Node3D = null; var _t := 0.0; var _bloque := 0.0; var _vers: Variant = null; var _depuis := 0.0; var _invite := false
func _ready() -> void: _t = randf() * 5.
func _process(dt: float) -> void:
	_t += dt; var j: Variant = regarde.p.levres() if regarde != null and regarde.global_position.distance_to(global_position) < 4.5 else null
	p.regard = j if j != null and fmod(_t, 11.) < 7.5 else p.global_position + p.global_basis.orthonormalized() * Vector3(sin(_t * .23) * 2.4, 1.25 + sin(_t * .37) * .3, 3.); super(dt)
func sursaute(ou: Vector3) -> void:   # un coup de feu dans la piece
	var d := ou.distance_to(global_position); if d > 14. or p.chute != null: return
	p.tasse.v += 1.2; p.bousculer((global_position - ou).normalized() * 1.5); _surpris = 2.4; _source = ou
var _surpris := 0.0; var _source := Vector3.ZERO; var rancune := 0.0
func vexe(_qui: Marcheur, g: String) -> void: rancune = 7.; _surpris = 3.; _source = _qui.p.levres(); get_tree().create_timer(.7 if g == "gifle" else 1.2).timeout.connect(func() -> void: if is_inside_tree() and p.chute == null: p.gesticuler([4, 8, 9, 14, 18].pick_random()))
func venir(s: Transform3D) -> void:
	_invite = true; if siege != null and siege == s: return
	if siege != null: lever_du_siege()
	_vers = s; _depuis = 0.
func repartir() -> void:
	if not _invite: return
	_invite = false; _vers = null; if siege != null and not chemin.is_empty(): lever_du_siege()
func _physics_process(dt: float) -> void:
	envie = Vector3.ZERO
	if _vers != null and p.chute == null:   # il vient a la table ; s'il n'y arrive pas a pied, il s'y assoit quand meme
		_depuis += dt; var d := (_vers as Transform3D).origin - global_position; d.y = 0
		if d.length() < .75 or _depuis > 6.: asseoir(_vers); _vers = null; super(dt); return
		envie = _contourner(d.normalized()); super(dt); return
	if p.chute == null and siege == null and not chemin.is_empty():
		pause -= dt
		if pause < 0.:
			var d := chemin[etape] - global_position; d.y = 0; envie = _contourner(d.normalized()) * (.55 if role == "nage" else .8); _bloque = _bloque + dt if get_real_velocity().length() < .15 else 0.
			if d.length() < .28 or _bloque > 2.5: etape = (etape + 1) % chemin.size(); _bloque = 0.; pause = randf_range(2.5, 7.) if role != "nage" else -1.
	super(dt)
func _contourner(d: Vector3) -> Vector3:   # laisse passer les gens au lieu de leur rentrer dedans
	for g: Marcheur in get_tree().get_nodes_in_group("gens"):
		if g == self or g.collision_layer == 0: continue
		var v := g.global_position - global_position; v.y = 0; var l := v.length(); var portee := large + g.large + .75
		if l < portee and l > .01 and v.dot(d) > 0.: var co := d.cross(Vector3.UP); d = (d - co * signf(v.dot(co) + .001) * (1. - l / portee) * 1.8).normalized()
	return d
