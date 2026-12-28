class_name Pote extends Marcheur
## Un ami mene par l'ordinateur, pour que la soiree vive meme seul.
var mains: Mains; var role := ""; var etape := 0; var chemin: Array[Vector3] = []; var pause := 1.0; var regarde: Node3D = null; var _t := 0.0; var _bloque := 0.0; var _vers: Variant = null; var _depuis := 0.0; var _invite := false
func _ready() -> void: _t = randf() * 5.
func _process(dt: float) -> void:
	_t += dt; _surpris -= dt; rancune -= dt; _vivre(dt); var pres: bool = regarde != null and regarde.global_position.distance_to(global_position) < 4.5; var j: Variant = null
	if _surpris > 0.: j = _source
	elif _ecoute != null and is_instance_valid(_ecoute): j = _ecoute.p.levres()
	elif pres and (regarde.p.geste > 0 or regarde.p.parole > .05 or fmod(_t, 11.) < 4.5): j = regarde.p.levres()
	p.regard = j if j != null else p.global_position + p.global_basis.orthonormalized() * Vector3(sin(_t * .23) * 2.4, 1.25 + sin(_t * .37) * .3, 3.); super(dt)
func sursaute(ou: Vector3) -> void:   # un coup de feu dans la piece
	var d := ou.distance_to(global_position); if d > 14. or p.chute != null: return
	p.tasse.v += 1.2; p.bousculer((global_position - ou).normalized() * 1.5); _surpris = 2.4; _source = ou
var _ecoute: Marcheur = null; var _dit := 0.; var _causer := randf_range(1., 6.); var _venge := -1.
func _vivre(dt: float) -> void:   # ils causent entre eux, rient, et rendent les gifles
	var J: Jeu = Reseau.ici.jeu if Reseau.ici != null else null; if J == null or p.chute != null: return
	if _dit > 0.:
		_dit -= dt; p.parole = clampf(absf(sin(_t * 11.) * sin(_t * 4.3 + 1.)) * 1.2, 0., 1.) if _dit > 0. else 0.
		if _dit <= 0.: for g: Pote in J.potes: if g._ecoute == self: g._ecoute = null; if randf() < .30 and g.p.geste == 0: g.p.gesticuler([13, 10, 2, 14, 11].pick_random())
	_causer -= dt
	if _causer < 0. and _dit <= 0.:
		_causer = randf_range(5., 14.); var l: Array = J.potes.filter(func(g: Pote) -> bool: return g != self and g.p.chute == null and g.global_position.distance_to(global_position) < 3.4); if l.is_empty() or _ecoute != null: return
		_dit = randf_range(1.3, 3.2); Son.bruit("voix_" + p.espece, p.levres(), .16); for g: Pote in l: if g._dit <= 0.: g._ecoute = self
		_ecoute = l.pick_random() if (l.pick_random() as Pote)._dit <= 0. else null; get_tree().create_timer(_dit).timeout.connect(func() -> void: if is_inside_tree(): _ecoute = null)
		if p.geste == 0 and randf() < .35: p.gesticuler([5, 14, 10, 16, 4].pick_random())
	if _venge > 0.: _venge -= dt; if _venge <= 0. and rancune > 0.: var x: Marcheur = _ennemi if is_instance_valid(_ennemi) else regarde; var d := x.global_position - global_position; d.y = 0; if d.length() < 1.5 and x.p.chute == null and Reseau.maitre(): _rendre_la_gifle(J, d, J.armes.numero(x))
var _ennemi: Marcheur = null
func _rendre_la_gifle(J: Jeu, d: Vector3, a: int) -> void:
	if siege == null: cap = atan2(d.x, d.z)
	p.gesticuler(19); rancune = 0.; await get_tree().create_timer(.22).timeout; if is_inside_tree() and p.chute == null: J.armes.frappe_de(J.armes.numero(self), "gifle", a, d.normalized())
func emouvoir(genre: String, ou: Vector3) -> void:   # quelque chose vient de se passer dans la piece
	if p.chute != null or ou.distance_to(global_position) > 9.: return
	_surpris = randf_range(1.8, 3.); _source = ou; get_tree().create_timer(randf_range(.15, .9)).timeout.connect(func() -> void: if is_inside_tree() and p.chute == null and p.geste == 0 and randf() < .75: p.gesticuler({"rire": [13, 13, 2, 5], "bravo": [2, 2, 16, 10], "honte": [13, 5, 12, 11, 15], "peur": [12, 15, 13]}[genre].pick_random()))
var _surpris := 0.0; var _source := Vector3.ZERO; var rancune := 0.0
func vexe(_qui: Marcheur, g: String) -> void: _ennemi = _qui; rancune = 7.; _venge = 2.4 if randf() < .6 else -1.; _surpris = 3.; _source = _qui.p.levres(); get_tree().create_timer(.7 if g == "gifle" else 1.2).timeout.connect(func() -> void: if is_inside_tree() and p.chute == null: p.gesticuler([4, 8, 9, 14, 18].pick_random()))
var poste: Variant = null; var _au_poste := 0.   # un endroit ou rester debout, tourne comme il faut
func a_son_poste() -> bool: return poste != null and siege == null and p.chute == null and Vector2(global_position.x - poste.origin.x, global_position.z - poste.origin.z).length() < .22
func venir(s: Transform3D) -> void:
	_invite = true; if siege != null and siege == s: return
	if siege != null: lever_du_siege()
	_vers = s; _depuis = 0.
func repartir() -> void:
	if not _invite: return
	_invite = false; _vers = null; if siege != null and not chemin.is_empty(): lever_du_siege()
var mene := Vector3.ZERO   # la ou quelqu'un d'autre l'envoie
func _physics_process(dt: float) -> void:
	envie = mene
	if _vers != null and p.chute == null:   # il vient a la table ; s'il n'y arrive pas a pied, il s'y assoit quand meme
		_depuis += dt; var d := (_vers as Transform3D).origin - global_position; d.y = 0
		if d.length() < .75 or _depuis > 6.: asseoir(_vers); _vers = null; super(dt); return
		envie = _contourner(d.normalized()); super(dt); return
	if poste != null and p.chute == null:
		if siege != null: lever_du_siege()
		var d := (poste as Transform3D).origin - global_position; d.y = 0; _au_poste = 0. if d.length() < .12 else _au_poste + dt
		if d.length() >= .12:
			if _au_poste > 9.: aller(poste); _au_poste = 0.
			else: envie = _contourner(d.normalized()) * clampf(d.length() * 1.6, .25, .85)
		else: cap = lerp_angle(cap, (poste as Transform3D).basis.get_euler().y, 1. - exp(-dt * 7.))
		super(dt); return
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
