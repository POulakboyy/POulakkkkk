class_name Vallee extends Node3D
## Ce qu'on voit depuis la terrasse et depuis le bout de la rue : la colline qui descend, ses routes et ses maisons, puis la ville jusqu'a la brume.
## Tout est construit au chargement a partir d'une graine, donc identique chez tout le monde. Rien ici n'est accessible a pied.
const R0 := Rect2(-88., -17.2, 176., 101.2); const FOND := 66.; const PENTE := 215.; const ROUTES := [52., 122.]; const SECT := 8
var _r := RandomNumberGenerator.new(); var _b := FastNoiseLite.new(); var mats: Array[ShaderMaterial] = []; var _mai: Array = []; var _lam: Array = []; var _arb: Array = []; var _occ := {}
func _init() -> void:
	name = "Vallee"; _r.seed = 7; _b.seed = 3; _b.frequency = .021
	_sol(); _colline(); _ville(); _poser()
func _mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://decor/%s.gdshader" % n); m.set_shader_parameter("lut", Textures.lire("lut")); m.set_shader_parameter("ciel", Textures.lire("ciel")); mats.append(m); return m
static func ecart(x: float, z: float) -> float:   # distance au bord du plateau
	var c := R0.get_center(); var q := Vector2(absf(x - c.x) - R0.size.x * .5, absf(z - c.y) - R0.size.y * .5); return Vector2(maxf(q.x, 0.), maxf(q.y, 0.)).length() + minf(maxf(q.x, q.y), 0.)
func hauteur(x: float, z: float, brut := false) -> float:
	var d := ecart(x, z); if d <= 0.: return -.3
	if not brut:
		for r: float in ROUTES:
			var e := absf(d - r); if e < 10.: return lerpf(_profil(r), _profil(d) + _bosse(x, z, d), smoothstep(4.2, 10., e))
	return _profil(d) + _bosse(x, z, d)
func _profil(d: float) -> float: var t := clampf(d / PENTE, 0., 1.); return -.3 - FOND * (1. - pow(1. - t, 1.75))
func _bosse(x: float, z: float, d: float) -> float: return _b.get_noise_2d(x, z) * 7. * smoothstep(2., 40., d) * (1. - smoothstep(150., PENTE, d))
func _tour() -> Array:   # le contour du plateau : [point, normale]
	var l := []; var a := R0.position; var b := R0.end; var cs := [[Vector2(b.x, a.y), 0.], [Vector2(b.x, b.y), 1.], [Vector2(a.x, b.y), 2.], [Vector2(a.x, a.y), 3.]]   # angles : nord-est, puis dans le sens des aiguilles
	for i in 4:
		var p: Vector2 = cs[i][0]; var n0 := Vector2(0, -1).rotated(PI / 2. * i)
		for k in 9: l.append([p, n0.rotated(PI / 2. * k / 8.)])
		var q: Vector2 = cs[(i + 1) % 4][0]; var n := n0.rotated(PI / 2.); var c := int(p.distance_to(q) / 6.)
		for k in range(1, c): l.append([p.lerp(q, k / float(c)), n])
	return l
func _sol() -> void:
	var t := _tour(); var ds := [-.6, .4, 1.4, 3., 5.5, 9., 14., 20., 28., 36., 42., 46., 47.8, 49., 52., 55., 56.2, 58., 62., 70., 80., 92., 104., 112., 116., 117.8, 119., 122., 125., 126.2, 128., 132., 142., 156., 172., 190., 208., 235., 290., 400., 600., 1000., 1900.]
	var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var n := t.size()
	for d: float in ds:
		for q: Array in t:
			var p: Vector2 = q[0] + q[1] * d; v.append(Vector3(p.x, hauteur(p.x, p.y), p.y)); var ro := 0.
			for r: float in ROUTES: ro = maxf(ro, 1. if absf(d - r) < 3.1 else 0.)
			c.append(Color(ro, ro * .30 + smoothstep(PENTE - 20., PENTE + 60., d) * .10, smoothstep(PENTE - 30., PENTE + 30., d)))
	for j in ds.size() - 1:
		for i in n: var a := j * n + i; var b := j * n + (i + 1) % n; ix.append_array([a, a + n, b, b, a + n, b + n])
	var nr := PackedVector3Array(); nr.resize(v.size())
	for i in range(0, ix.size(), 3): var k := (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]); k = k if k.y > 0. else -k; nr[ix[i]] += k; nr[ix[i + 1]] += k; nr[ix[i + 2]] += k
	for i in nr.size(): nr[i] = nr[i].normalized()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nr; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mt := _mat("pente");
	mt.set_shader_parameter("ta", Textures.lire("mat_a")); mt.set_shader_parameter("herbe", 22.); mt.set_shader_parameter("bitume", 23.); add_child(Objets.piece(m, mt))
func _lampe(o: Vector3, taille: float, c: Color, trajet := Vector4.ZERO) -> void: _lam.append([o, taille, c, trajet])
func _libre(x: float, z: float, r: float) -> bool:
	var k := Vector2i(floori(x / 12.), floori(z / 12.))
	for i in 9:
		for q: Vector3 in _occ.get(k + Vector2i(i % 3 - 1, i / 3 - 1), []):
			if Vector2(q.x - x, q.y - z).length() < q.z + r: return false
	return true
func _prendre(x: float, z: float, r: float) -> void:
	var k := Vector2i(floori(x / 12.), floori(z / 12.)); var l: Array = _occ.get(k, []); l.append(Vector3(x, z, r)); _occ[k] = l
func _suivre(d: float, pas: float, f: Callable) -> void:   # marche le long d'une route en courbe de niveau
	var t := _tour(); var n := t.size(); var reste := 0.
	for i in n:
		var a: Vector2 = t[i][0] + t[i][1] * d; var b: Vector2 = t[(i + 1) % n][0] + t[(i + 1) % n][1] * d; var l := a.distance_to(b); var s := reste
		while s < l: var w := s / l; f.call(a.lerp(b, w), (t[i][1] as Vector2).lerp(t[(i + 1) % n][1], w).normalized(), (b - a) / maxf(l, .01)); s += pas
		reste = s - l
func _colline() -> void:
	var orange := Color(1., .55, .20)
	for r: float in ROUTES:
		_suivre(r, 27., func(p: Vector2, n: Vector2, _t: Vector2) -> void: var q := p + n * 3.6; _lampe(Vector3(q.x, _profil(r) + 5.2, q.y), .42, orange * 1.7))
		for c: float in [-1., 1.]:   # les maisons, au-dessus et au-dessous de la route
			_suivre(r + c * 13.5, 19., func(p: Vector2, n: Vector2, _t: Vector2) -> void:
				if _r.randf() < .30 or (absf(p.x) < 16. and p.y < -17. and c < 0. and r < 60.): return
				var et := 2 if _r.randf() < .35 else 1; var l := Vector3(_r.randf_range(9., 14.), 3. * et + .6, _r.randf_range(7.5, 9.)); var y := hauteur(p.x, p.y) + (-.6 if c < 0. else .4); var a := atan2(n.x * -c, n.y * -c) + _r.randf_range(-.12, .12)
				_mai.append([Transform3D(Basis(Vector3.UP, a).scaled_local(l), Vector3(p.x, y, p.y)), Color.from_hsv(_r.randf_range(.04, .13), _r.randf_range(.12, .42), _r.randf_range(.42, .72)), Color(_r.randf(), _r.randf_range(.25, .75), 2.6, 1.)]); _prendre(p.x, p.y, 8.5)
				if _r.randf() < .6: var g := p + n * -c * 6.8 + Vector2(_r.randf_range(-4., 4.), _r.randf_range(-1., 1.)); _lampe(Vector3(g.x, y + 1.9, g.y), .14, Color(1., .66, .32) * 1.1)
				if _r.randf() < .16: var g := p + n * c * 9.; _lampe(Vector3(g.x, hauteur(g.x, g.y) + .3, g.y), 1.1, Color(.10, .55, .75) * .5))   # une piscine eclairee
		var t := _tour(); var n := t.size()   # les phares : des petits bouts de route, l'un apres l'autre
		for i in range(0, n, 2):
			var a: Vector2 = t[i][0] + t[i][1] * r; var b: Vector2 = t[(i + 2) % n][0] + t[(i + 2) % n][1] * r; var l := a.distance_to(b); if l < 9. or _r.randf() < .55: continue
			var v := Vector3(b.x - a.x, 0, b.y - a.y); var sens := _r.randf() < .5; var o := Vector3(a.x, _profil(r) + .8, a.y) if sens else Vector3(b.x, _profil(r) + .8, b.y); if not sens: v = -v
			var cote := Vector3(-v.z, 0, v.x).normalized() * 1.5
			for e: float in [-.6, .6]: _lampe(o + cote + cote.normalized() * e, .17, Color(1., .93, .78) * 1.5, Vector4(v.x, v.y, v.z, l / 9.))
	for i in 1500:   # les arbres, serres dans la pente, plus rares en bas
		var a := _r.randf() * TAU; var d := 3.5 + 200. * pow(_r.randf(), 1.35); var t := _tour_au(_r.randf()); var p: Vector2 = t[0] + t[1] * d; d = ecart(p.x, p.y); var pres := absf(p.x) < 30. and p.y < -17. and d < 26.
		var h := _r.randf_range(4.5, 9.) if not pres else _r.randf_range(1.2, 2.1) + d * .06; var pr := false
		for r: float in ROUTES: pr = pr or absf(d - r) < 5.5
		if pr or not _libre(p.x, p.y, h * .22): continue
		_prendre(p.x, p.y, h * .24); _arb.append([Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(h * _r.randf_range(.85, 1.15), h, h)), Vector3(p.x, hauteur(p.x, p.y) - h * .06, p.y)), Color.from_hsv(_r.randf_range(.20, .36), _r.randf_range(.10, .4), _r.randf_range(.62, 1.05)), 2 if pres else (1 if _r.randf() < .30 else 0)])
func _tour_au(u: float) -> Array:
	var c := R0.get_center(); var p := 2. * (R0.size.x + R0.size.y) + 420.; var s := u * p; var k := 105.; var l := [R0.size.x, k, R0.size.y, k, R0.size.x, k, R0.size.y, k]; var i := 0
	while s > l[i] and i < 7: s -= l[i]; i += 1
	var w: float = s / l[i]; var n := Vector2(0, -1).rotated(PI / 2. * (i / 2)); var hx := R0.size.x * .5; var hz := R0.size.y * .5
	if i % 2 == 1: return [c + [Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz), Vector2(-hx, -hz)][i / 2], n.rotated(PI / 2. * w)]
	return [c + [Vector2(lerpf(-hx, hx, w), -hz), Vector2(hx, lerpf(-hz, hz, w)), Vector2(lerpf(hx, -hx, w), hz), Vector2(-hx, lerpf(hz, -hz, w))][i / 2], n]
func _ville() -> void:
	var y := -.3 - FOND; var o := Basis(Vector3.UP, .21); var cen := Vector2(-300., -900.); var c2 := Vector2(760., -560.); var orange := Color(1., .55, .20)
	for i in range(-24, 25):
		for j in range(-30, 31):
			var g := o * Vector3(i * 66., 0, j * 50.); var d := ecart(g.x, g.z); if d < PENTE + 25. or d > 1250.: continue
			var p := Vector2(g.x, g.z); var t := exp(-pow(p.distance_to(cen) / 210., 2.)) + .55 * exp(-pow(p.distance_to(c2) / 150., 2.)); var parc := _b.get_noise_2d(g.x * .35, g.z * .35) > .34 and t < .2
			for k in ([0, 1, 2, 3, 4] if d < 700. else [0, 1, 2]):
				if parc: break
				if _r.randf() < .16: continue
				var haut := 3. * int(_r.randf_range(2., 5.) + (6. if _r.randf() < .10 else 0.) + t * pow(_r.randf(), .8) * 42.); var l := Vector3(_r.randf_range(13., 21.) + t * 6., haut + .8, _r.randf_range(12., 17.) + t * 6.)
				var q := g + o * Vector3([-20., 0., 20., -12., 12.][k] + _r.randf_range(-2., 2.), 0, [-13., -13., -13., 14., 14.][k]); _mai.append([Transform3D(o.scaled_local(l), Vector3(q.x, y, q.z)), Color.from_hsv(_r.randf_range(.02, .14), _r.randf_range(.08, .35), _r.randf_range(.28, .55)), Color(_r.randf(), _r.randf_range(.10, .42) + t * .12, _r.randf_range(2.6, 3.6), 0.)])
				if haut > 60.: _lampe(Vector3(q.x, y + haut + 4., q.z), .7, Color(1., .10, .06) * 1.6)
			for k in 4: var q := g + o * (Vector3(-33., 0, -25. + k * 12.5) if k < 2 else Vector3(-33. + (k - 1) * 22., 0, -25.)); _lampe(Vector3(q.x, y + 7., q.z), .42, orange * (1.35 if _r.randf() < .86 else 1.) if _r.randf() < .9 else Color(.75, .86, 1.) * 1.2)
			if d < 900.:   # la circulation : phares blancs d'un cote, feux rouges de l'autre
				for k in 2:
					if _r.randf() < .45: continue
					var v := o * Vector3(66., 0, 0); var s := g + o * Vector3(-33., 0, -25.); var aller := k == 0; var n := (v.cross(Vector3.UP)).normalized() * 2.2 * (1. if aller else -1.)
					_lampe((s if aller else s + v) + n + Vector3(0, 1., 0), .34, (Color(1., .92, .76) * 1.5) if (aller if v.dot(-g) > 0. else not aller) else Color(1., .12, .05) * 1.1, Vector4(v.x, 0, v.z, _r.randf_range(5., 8.)) * (1. if aller else -1.) * Vector4(1, 1, 1, 1. if aller else -1.))
static func _secteur(p: Vector3) -> int: return posmod(int(floor((atan2(p.z - 33., p.x) / TAU + .5) * SECT)), SECT)
func _multi(l: Array, m: Mesh, mt: Material, perso: bool, marge: float) -> void:   # l : [transform, couleur, donnees] ; un paquet par secteur, pour ne dessiner que devant soi
	var par := []; for i in SECT: par.append([])
	for q: Array in l: par[_secteur((q[0] as Transform3D).origin)].append(q)
	for s: Array in par:
		if s.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = perso; mm.mesh = m; mm.instance_count = s.size(); var bo := AABB((s[0][0] as Transform3D).origin, Vector3.ZERO)
		for i in s.size():
			mm.set_instance_transform(i, s[i][0]); mm.set_instance_color(i, s[i][1]); bo = bo.expand((s[i][0] as Transform3D).origin)
			if perso: mm.set_instance_custom_data(i, s[i][2])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = bo.grow(marge); add_child(n)
func _poser() -> void:
	var toits := _mai.filter(func(q: Array) -> bool: return q[2].a > .5); var plats := _mai.filter(func(q: Array) -> bool: return q[2].a < .5); var mi := _mat("immeuble"); _multi(toits, _maison(true), mi, true, 12.); _multi(plats, _maison(false), mi, true, 90.)
	var ml := _mat("lampions"); var quad := QuadMesh.new(); _multi(_lam.map(func(q: Array) -> Array: return [Transform3D(Basis.from_scale(Vector3.ONE * float(q[1])), q[0]), q[2], Color(q[3].x, q[3].y, q[3].z, q[3].w)]), quad, ml, true, 70.)
	var mf := _mat("feuillage"); mf.set_shader_parameter("feuil", Textures.lire("feuil"))
	for k in 3: _multi(_arb.filter(func(q: Array) -> bool: return q[2] == k), arbre(k), mf, false, 10.)
	print_verbose("vallee : %d batiments, %d lampes, %d arbres" % [_mai.size(), _lam.size(), _arb.size()]); _mai.clear(); _lam.clear(); _arb.clear(); _occ.clear()
static func _maison(toit: bool) -> ArrayMesh:   # boite posee au sol, enfoncee de quelques metres ; toit a deux pans ou plat
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var f := func(p: Array) -> void:
		var n: Vector3 = ((p[2] as Vector3) - p[0]).cross(p[1] - p[0]).normalized()
		for i in ([0, 1, 2, 0, 2, 3] if p.size() == 4 else [0, 1, 2]): s.set_normal(n); s.add_vertex(p[i])
	var b := -1.; var x := .5; var a := [Vector3(-x, 0, x), Vector3(x, 0, x), Vector3(x, 0, -x), Vector3(-x, 0, -x)]
	for i in 4: var p: Vector3 = a[i]; var q: Vector3 = a[(i + 1) % 4]; f.call([p + Vector3(0, b, 0), p + Vector3.UP, q + Vector3.UP, q + Vector3(0, b, 0)])
	if not toit: f.call([a[0] + Vector3.UP, a[3] + Vector3.UP, a[2] + Vector3.UP, a[1] + Vector3.UP])
	else:
		var e := .56; var g := Vector3(-e, 1.62, 0); var d := Vector3(e, 1.62, 0); f.call([Vector3(-e, .95, e), g, d, Vector3(e, .95, e)]); f.call([Vector3(e, .95, -e), d, g, Vector3(-e, .95, -e)])
		f.call([Vector3(-x, 1, -x), Vector3(-x, 1.58, 0), Vector3(-x, 1, x)]); f.call([Vector3(x, 1, x), Vector3(x, 1.58, 0), Vector3(x, 1, -x)])
	return s.commit()
static func arbre(genre: int) -> ArrayMesh:   # hauteur 1 ; 0 : feuillu, 1 : conifere, 2 : buisson. UV2 : prise au vent, lumiere (le coeur est sombre)
	var r := RandomNumberGenerator.new(); r.seed = 11 + genre; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var tuile: Vector2 = [Vector2(0, 0), Vector2(0, .5), Vector2(.5, 0)][genre]
	for i: int in [26, 22, 14][genre]:
		var u: float = i / float([25, 21, 13][genre]); var c: Vector3; var t: float; var nn: Vector3
		if genre == 1: var a: float = i * 2.4; var ray := .24 * (1. - u) + .02; c = Vector3(cos(a) * ray, .16 + u * .80, sin(a) * ray); t = .40 - u * .20; nn = Vector3(cos(a), .5, sin(a)).normalized()
		else: var ph := acos(1. - 1.75 * u); var a: float = i * 2.4; nn = Vector3(sin(ph) * cos(a), cos(ph), sin(ph) * sin(a)); c = Vector3(0, .62 if genre == 0 else .40, 0) + nn * Vector3(.27, .25, .27) * (1. if genre == 0 else 1.5); t = .42 if genre == 0 else .62
		var z := (nn + Vector3(r.randf_range(-.5, .5), r.randf_range(-.3, .3), r.randf_range(-.5, .5))).normalized(); var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x); var ro := r.randf_range(-.5, .5) if genre == 1 else r.randf() * TAU; var x2 := x * cos(ro) + y * sin(ro); var y2 := y * cos(ro) - x * sin(ro)
		for k in [0, 1, 2, 0, 2, 3]: var q: Vector2 = [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)][k]; s.set_normal((nn * .8 + (x2 * q.x + y2 * q.y) * .9).normalized()); s.set_uv(tuile + Vector2(q.x + .5, .5 - q.y) * .5); s.set_uv2(Vector2(c.y, clampf(.35 + .75 * nn.y * .5 + .35, .2, 1.))); s.add_vertex(c + (x2 * q.x + y2 * q.y) * t)
	if genre == 0:
		for k in 3:
			var a := k * PI / 3.; var d := Vector3(cos(a), 0, sin(a)) * .022
			for q: Array in [[-d, 0], [d, 0], [d * .6, .5], [-d, 0], [d * .6, .5], [-d * .6, .5]]: s.set_normal(Vector3(0, 0, 1)); s.set_uv(Vector2(.245, .24)); s.set_uv2(Vector2(0, .1)); s.add_vertex((q[0] as Vector3) + Vector3(0, float(q[1]), 0))
	return s.commit()
