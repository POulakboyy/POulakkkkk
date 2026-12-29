class_name Bord extends Control
## Le tableau de bord : un vrai compteur a aiguille, ses rouleaux de kilometres, trois voyants ; a cote, le mot du copilote pour le prochain virage.
var hud: Hud; var jeu: Jeu; var _a := 0.; var _v := 0.; var _tour := 0.; var _der: Vehicule = null; var _km := -1.; var _gv := 0.; var _cop := 0.; var _roul := 0.
const NOIRS := ["sportive", "muscle", "coin", "chopper"]
func _init(h: Hud) -> void: hud = h; jeu = h.jeu; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; draw.connect(_dessine)
func _process(dt: float) -> void:
	var m: Vehicule = jeu.joueur.monture if jeu.joueur != null and hud.actif else null
	if m != null: _der = m
	_a = move_toward(_a, 1. if m != null else 0., dt * 2.8); visible = _a > .001 or jeu.guide != null and jeu.guide.actif() and hud.actif; if not visible: return
	if m != null:
		var v := m.vitesse.length() * 3.6; _v = lerpf(_v, v + (sin(Time.get_ticks_msec() * .031) * .5 if v > 8. else 0.), 1. - exp(-dt * 9.)); if jeu.joueur.place == 0: Carnet.d.km = float(Carnet.d.km) + v / 3.6 * dt / 1000.; _roul += v / 3.6 * dt; if _roul > 400.: _roul = 0.; Carnet.ecrire()
	else: _v = move_toward(_v, 0., dt * 60.)
	_cop = move_toward(_cop, 1. if jeu.guide != null and jeu.guide.actif() and hud.actif and not hud.carte.ouverte else 0., dt * 3.); queue_redraw()
func _dessine() -> void:
	var e := hud._ech(); var u := 1. - pow(1. - _a, 3.); var R := 128. * e; var c := Vector2(size.x - R - 40 * e, size.y - R - 36 * e + (1. - u) * 340 * e)
	if _a > .001 and _der != null and is_instance_valid(_der): _cadran(c, R, e, _der)
	if _cop > .001: _copilote(Vector2(size.x - (2. * R + 60 * e) * u - 24 * e, size.y - 150 * e), e)
func _cadran(c: Vector2, R: float, e: float, v: Vehicule) -> void:
	var noir := v.genre in NOIRS; var fond := Color("17130f") if noir else Color("efe5cc"); var enc := Color("f3e9d2") if noir else Color("2a1712"); var mx := ceili(float(v.T.vmax) * 3.6 * 1.18 / 20.) * 20; var f := Platine.police("sansita-gras")
	draw_circle(c + Vector2(4, 9) * e, R * 1.05, Color(0, 0, 0, .34), true, -1., true)
	for q: Array in [[1.06, Color("4b4640")], [1.045, Color("d9d3c6")], [1.01, Color("8a8378")], [.985, Color("3a3530")], [.965, fond.darkened(.20)], [.93, fond.darkened(.07)], [.86, fond]]: draw_circle(c, R * q[0], q[1], true, -1., true)
	draw_arc(c, R * 1.03, -2.7, -1.0, 40, Color(1, 1, 1, .75), 3. * e, true); draw_arc(c, R * 1.03, .5, 1.8, 30, Color(0, 0, 0, .35), 3. * e, true)
	var A := func(k: float) -> float: return lerpf(-PI * 1.25, PI * .25, k)
	draw_arc(c, R * .885, A.call(.82), A.call(1.), 24, Color("c3301f"), 5. * e, true)
	var n := mx / 20; var pas := 1 if n < 8 else 2; for i in n * 4 + 1:
		var w: float = A.call(i / (n * 4.)); var d := Vector2(cos(w), sin(w)); var g := i % 4 == 0; draw_line(c + d * R * (.76 if g else .82 if i % 2 == 0 else .845), c + d * R * .905, enc, (4.2 if g else 1.7) * e, true)
		if g and (i / 4) % pas == 0: var t := str(i * 5); var z := int(23 * e); var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; draw_string(f, (c + d * R * .605 + Vector2(-l * .5, z * .36)).round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, enc)
	draw_string(f, c + Vector2(-60, -30) * e, "km/h", HORIZONTAL_ALIGNMENT_CENTER, 120 * e, int(17 * e), Color(enc, .7))
	# les rouleaux
	var km := float(Carnet.d.km); var o := c + Vector2(-42, 40) * e; var L := 14. * e; var H := 21. * e; draw_rect(Rect2(o - Vector2(4, 4) * e, Vector2(L * 6 + 8 * e, H + 8 * e)), Color("5d564c")); draw_rect(Rect2(o - Vector2(2, 2) * e, Vector2(L * 6 + 4 * e, H + 4 * e)), Color("0c0a08"))
	for i in 6:
		var p := pow(10., 4 - i); var x := fposmod(km / p, 10.); var b := floorf(x); var s := x - b; if i < 5: var sous := fposmod(km / (p * .1), 10.); s = clampf(sous - 9., 0., 1.)
		var z := Rect2(o + Vector2(L * i, 0), Vector2(L - 1.2 * e, H)); var bl := i == 5; draw_rect(z, Color("b5301f") if bl else Color("1c1916")); var t := int(17 * e)
		for k in 2:
			var y := (k - s) * H; if y > -H * .75 and y < H * .75: var a := clampf(1. - absf(y) / (H * .75), 0., 1.); draw_string(f, (z.position + Vector2(0, H * .79 + y)).round(), str(int(b + k) % 10), HORIZONTAL_ALIGNMENT_CENTER, L - 1.2 * e, t, Color(.97, .94, .86, a))
		draw_rect(Rect2(z.position, Vector2(z.size.x, H * .22)), Color(0, 0, 0, .45)); draw_rect(Rect2(z.position + Vector2(0, H * .80), Vector2(z.size.x, H * .20)), Color(0, 0, 0, .45))
	# les voyants : phares, frein, turbo
	var V := [[Vector2(-34, 88), Color("3f7fe0"), v.phares], [Vector2(0, 94), Color("e23b24"), v.frein_main], [Vector2(34, 88), Color("f0a020"), v.turbo > 0.]]
	for q: Array in V:
		var w: Vector2 = c + q[0] * e; var k: Color = q[1]; if q[2]: draw_circle(w, 15 * e, Color(k, .22), true, -1., true); draw_circle(w, 10 * e, Color(k, .3), true, -1., true)
		draw_circle(w, 7.4 * e, Color(.25, .22, .19), true, -1., true); draw_circle(w, 5.8 * e, k.lightened(.15) if q[2] else k.darkened(.72), true, -1., true); draw_circle(w - Vector2(1.6, 2) * e, 1.8 * e, Color(1, 1, 1, .55 if q[2] else .22), true, -1., true)
	# l'aiguille
	var w: float = A.call(clampf(_v / mx, 0., 1.03)); var d := Vector2(cos(w), sin(w)); var n2 := Vector2(-d.y, d.x); var om := Vector2(3, 5) * e
	for q: Array in [[om, Color(0, 0, 0, .30)], [Vector2.ZERO, Color("cf2f1c")]]: draw_colored_polygon(PackedVector2Array([c + q[0] + d * R * .83, c + q[0] + n2 * 4.6 * e - d * R * .20, c + q[0] - n2 * 4.6 * e - d * R * .20]), q[1])
	draw_circle(c + Vector2(1, 2) * e, 15 * e, Color(0, 0, 0, .4), true, -1., true); draw_circle(c, 13.5 * e, Color("2a2622"), true, -1., true); draw_circle(c, 9 * e, Color("8d867a"), true, -1., true); draw_circle(c - Vector2(2, 2.5) * e, 4 * e, Color("e9e4d8"), true, -1., true)
	var gl := PackedVector2Array(); for i in 21: var a := lerpf(-PI * .97, -PI * .10, i / 20.); gl.append(c + Vector2(cos(a), sin(a)) * R * .93)   # le reflet du verre
	for i in 21: var a := lerpf(-PI * .10, -PI * .97, i / 20.); gl.append(c + Vector2(cos(a) * R * .93, sin(a) * R * .55))
	draw_colored_polygon(gl, Color(1, 1, 1, .075 if noir else .16))
func _copilote(q: Vector2, e: float) -> void:   # q : le bord droit du mot
	var g := jeu.guide; if g == null or not g.actif() or g.long.is_empty(): return
	var s := g.suivant(); var f := Platine.police("main-stylo"); var F := Platine.police("main-pinceau"); var t: String = ("Tout droit" if s.s == 0. else "À droite" if s.s > 0. else "À gauche") if s.s == 0. or s.m > 22. else "Tourne à droite !" if s.s > 0. else "Tourne à gauche !"; var t2: String = "dans %s" % Guide.dit(s.m) if s.s != 0. and s.m > 22. else ""; var t3 := "%s, %s" % [g.nom, Guide.dit(g.reste())]
	var l := maxf(F.get_string_size(t + (" " + t2 if t2 != "" else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * e)).x, f.get_string_size(t3, HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * e)).x) + 150 * e; var h := 112. * e; var u := 1. - pow(1. - _cop, 3.); var o := Vector2(q.x - l, q.y + (1. - u) * 260 * e); var P := load("res://menu/ecrans/papier.png")
	draw_set_transform(o, -.012); draw_rect(Rect2(Vector2(4, 8) * e, Vector2(l, h)), Color(0, 0, 0, .32)); draw_texture_rect(P, Rect2(Vector2.ZERO, Vector2(l, h)), false, Color(.97, .92, .80)); draw_colored_polygon(PackedVector2Array([Vector2(l * .5 - 46 * e, -12 * e), Vector2(l * .5 + 44 * e, -15 * e), Vector2(l * .5 + 46 * e, 12 * e), Vector2(l * .5 - 44 * e, 15 * e)]), Color(.93, .86, .62, .6))
	var pr: bool = s.s != 0. and s.m < 80.; var co := Color(.70, .12, .08) if pr else Color(.13, .17, .42); _fleche(Vector2(58, 58) * e, s.a if s.s != 0. else 0., (1. + (.08 * sin(Time.get_ticks_msec() * .009) if pr else 0.)) * e, co); draw_string(F, Vector2(116, 52) * e, t + (" " + t2 if t2 != "" else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * e), co); draw_string(f, Vector2(116, 94) * e, t3, HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * e), Color(.13, .14, .26)); draw_set_transform(Vector2.ZERO)
func _fleche(c: Vector2, a: float, e: float, co: Color) -> void:   # une fleche au feutre : elle monte, puis tourne
	var t := PackedVector2Array(); var k := clampf(a, -2., 2.); var d := Vector2(sin(k), -cos(k)); var m := Vector2(-sin(k) * 12., -2.) * e
	for i in 13: var u := i / 12.; var p0 := c + m + Vector2(0, 34) * e; var p1 := c + m; var p2 := c + m + d * 34. * e; t.append(p0.lerp(p1, u).lerp(p1.lerp(p2, u), u))
	draw_polyline(t, co, 10. * e, true); draw_circle(t[0], 5. * e, co, true, -1., true); var b := t[-1]; var n := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([b + d * 17. * e, b + n * 18. * e - d * 7. * e, b - n * 18. * e - d * 7. * e]), co)
