class_name Billard extends Node3D
## Billard : 16 billes, chocs, bandes, poches, roulement. Calcul a pas fixe pour que tout le monde voie la meme chose.
const R := .0286; const FROT := .32; const COULEURS := ["f2ead8", "e8b820", "1f4fb0", "c8281e", "5a2a86", "e07a1c", "1d7a3e", "7a1f22", "141414"]
var a := 1.12; var b := .56; var p: Array[Vector2] = []; var v: Array[Vector2] = []; var rot: Array[Basis] = []; var dedans: Array[bool] = []; var mm := MultiMesh.new(); var ombres := MultiMesh.new(); var bouge := false; var reste := 0.0; var chute := PackedFloat32Array(); var poches: Array[Vector2] = []; var tombees: Array = []; var premiere := -1   # ce que le coup a fait, pour l'arbitre
signal choc(ou: Vector3, force: float)
signal empochee(n: int)
func _init(d: Array) -> void:
	position = Vector3(d[0], d[2] + R, -float(d[1])); a = d[3]; b = d[4]; poches = [Vector2(-a, -b), Vector2(0, -b - .012), Vector2(a, -b), Vector2(-a, b), Vector2(0, b + .012), Vector2(a, b)]; mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; var s := SphereMesh.new(); s.radius = R; s.height = 2 * R; s.radial_segments = 28; s.rings = 14; mm.mesh = s; mm.instance_count = 16; var mi := MultiMeshInstance3D.new(); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi.multimesh = mm; mi.material_override = Objets.matiere("vivant", {"motif_type": 1, "rug": .09, "chiffres": Textures.lire("chiffres")}); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	ombres.transform_format = MultiMesh.TRANSFORM_3D; var q := PlaneMesh.new(); q.size = Vector2(R * 4.6, R * 4.6); ombres.mesh = q; ombres.instance_count = 16; var oi := MultiMeshInstance3D.new(); oi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; oi.multimesh = ombres; var om := ShaderMaterial.new(); om.shader = load("res://objets/ombre_bille.gdshader"); oi.material_override = om; oi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(oi)
	for i in 16: mm.set_instance_color(i, Color(COULEURS[i if i <= 8 else i - 8])); mm.set_instance_custom_data(i, Color(i, 0, 0, 0))
	placer()
func placer() -> void:
	p.clear(); v.clear(); rot.clear(); dedans.clear(); chute.resize(16); var ordre := [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 13, 6, 14, 7, 15]; var g := RandomNumberGenerator.new(); g.seed = 7; p.resize(16); p[0] = Vector2(-a * .5, 0); var k := 0
	for l in 5:
		for c in l + 1: p[ordre[k]] = Vector2(a * .5 + l * R * 1.735, (c - l * .5) * R * 2.004); k += 1
	for i in 16: v.append(Vector2.ZERO); dedans.append(true); chute[i] = 0.; rot.append(Basis(Quaternion(Vector3(g.randf() - .5, g.randf() - .5, g.randf() - .5).normalized(), g.randf() * TAU)))
	_montrer()
func tirer(d: Vector2, force: float) -> void: v[0] = d.normalized() * force * 5.2; bouge = true; choc.emit(to_global(Vector3(p[0].x, 0, p[0].y)), .3 + force * .6)
func avancer(dt: float) -> void:
	if not bouge: return
	reste += dt
	while reste > 1. / 480.: reste -= 1. / 480.; _pas(1. / 480.)
	_montrer()
func _pas(h: float) -> void:
	bouge = false
	for i in 16:
		if not dedans[i]:
			if chute[i] < 1.: chute[i] += h * 5.; bouge = true
			continue
		var l := v[i].length()
		if l <= 0.: continue
		v[i] *= maxf(l - FROT * h * (1. + l * .35), 0.) / l; p[i] += v[i] * h; bouge = true; rot[i] = (Basis(Vector3(v[i].y, 0, -v[i].x).normalized(), l * h / R) * rot[i]).orthonormalized() if v[i].length() > 1e-4 else rot[i]
		for t in poches:
			if p[i].distance_to(t) < .062: dedans[i] = false; chute[i] = 0.; v[i] = Vector2.ZERO; p[i] = t; tombees.append(i); empochee.emit(i); break
		if not dedans[i]: continue
		var bord := false
		for t in poches: bord = bord or p[i].distance_to(t) < .085
		if bord: continue
		if absf(p[i].x) > a - R: p[i].x = signf(p[i].x) * (a - R); choc.emit(to_global(Vector3(p[i].x, 0, p[i].y)), absf(v[i].x) * .12); v[i].x *= -.78; v[i].y *= .96
		if absf(p[i].y) > b - R: p[i].y = signf(p[i].y) * (b - R); choc.emit(to_global(Vector3(p[i].x, 0, p[i].y)), absf(v[i].y) * .12); v[i].y *= -.78; v[i].x *= .96
	for i in 15:
		if not dedans[i]: continue
		for j in range(i + 1, 16):
			if not dedans[j]: continue
			var d := p[j] - p[i]; var l := d.length_squared()
			if l >= 4. * R * R or l < 1e-9: continue
			if i == 0 and premiere < 0: premiere = j
			l = sqrt(l); var n := d / l; var e := (2. * R - l) * .5; p[i] -= n * e; p[j] += n * e; var q := (v[i] - v[j]).dot(n)
			if q > 0.: v[i] -= n * q * .97; v[j] += n * q * .97; choc.emit(to_global(Vector3(p[i].x, 0, p[i].y)), minf(q * .3, 1.))
	if not bouge and not dedans[0]: dedans[0] = true; p[0] = Vector2(-a * .5, 0)
func _montrer() -> void:
	for i in 16: mm.set_instance_transform(i, Transform3D(rot[i] if chute[i] < 1. or dedans[i] else Basis().scaled(Vector3.ZERO), Vector3(p[i].x, 0. if dedans[i] else -.14 * chute[i] * chute[i], p[i].y)))
	for i in 16: ombres.set_instance_transform(i, Transform3D(Basis() if dedans[i] else Basis().scaled(Vector3.ZERO), Vector3(p[i].x, .0012 - R, p[i].y)))
func viser(d: Vector2) -> Array:   # premiere bille touchee, ou la bande : [longueur, numero]
	var m := 3.; var q := -1
	for i in range(1, 16):
		if dedans[i]: var o := p[i] - p[0]; var t := o.dot(d); var e := absf(o.cross(d)); if t > 0. and e < 2. * R and t - sqrt(4. * R * R - e * e) < m: m = t - sqrt(4. * R * R - e * e); q = i
	if q < 0: m = minf((a - R - signf(d.x) * p[0].x) / maxf(absf(d.x), 1e-4), (b - R - signf(d.y) * p[0].y) / maxf(absf(d.y), 1e-4))
	return [m, q]
