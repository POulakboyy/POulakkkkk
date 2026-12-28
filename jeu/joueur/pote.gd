class_name Pote extends Marcheur
## Un ami mene par l'ordinateur, pour que la soiree vive meme seul.
var mains: Mains; var role := ""; var etape := 0; var chemin: Array[Vector3] = []; var pause := 1.0; var regarde: Node3D = null; var _t := 0.0; var _bloque := 0.0
func _ready() -> void: _t = randf() * 5.
func _process(dt: float) -> void:
	_t += dt; var j: Variant = regarde.p.levres() if regarde != null and regarde.global_position.distance_to(global_position) < 4.5 else null
	p.regard = j if j != null and fmod(_t, 11.) < 7.5 else p.global_position + p.global_basis.orthonormalized() * Vector3(sin(_t * .23) * 2.4, 1.25 + sin(_t * .37) * .3, 3.); super(dt)
func _physics_process(dt: float) -> void:
	envie = Vector3.ZERO
	if p.chute == null and siege == null and not chemin.is_empty():
		pause -= dt
		if pause < 0.:
			var d := chemin[etape] - global_position; d.y = 0; envie = d.normalized() * (.55 if role == "nage" else .8); _bloque = _bloque + dt if get_real_velocity().length() < .15 else 0.
			if d.length() < .28 or _bloque > 2.5: etape = (etape + 1) % chemin.size(); _bloque = 0.; pause = randf_range(2.5, 7.) if role != "nage" else -1.
	super(dt)
