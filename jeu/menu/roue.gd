class_name Roue extends Control
## Huit sous-bocks poses en rond : on garde la touche enfoncee, on vise, on relache. Molette, E ou gachette haute droite pour changer de serie.
const SERIES := [["Sympa", [[1, "Salut"], [2, "Bravo"], [10, "Nickel"], [13, "Mort de rire"], [16, "Rock"], [7, "Santé"], [4, "Crier"], [5, "Montrer"]]], ["Moins sympa", [[8, "Doigt"], [9, "Deux doigts"], [18, "Bras d'honneur"], [11, "Nul"], [15, "Je t'ai à l'œil"], [12, "Consterné"], [14, "Aucune idée"], [17, "Chialer"]]], ["Danser", [[24, "Pas de côté"], [25, "Disco"], [26, "Bras en l'air"], [27, "Robot"], [28, "Twist"], [29, "Charleston"], [30, "Toupie"], [31, "La poule"]]]]
var jeu: Jeu; var ouverte := false; var serie := 0; var vise := -1; var _d := Vector2.ZERO; var _a := 0.0; var _g: Array[float] = [0., 0., 0., 0., 0., 0., 0., 0.]; var _tourne := 0.0; static var ici: Roue; var _carton: Texture2D; var _img := {}
func _init(j: Jeu) -> void: jeu = j; ici = self; mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT); _carton = load("res://menu/roue/bock.png"); for x: Array in SERIES: for g: Array in x[1]: _img[g[0]] = load("res://menu/roue/%s.png" % _nom(g[0]))
func permis() -> bool: return jeu.joueur != null and jeu.joueur.actif and jeu.joueur.p.chute == null and jeu.mode == null
func bouger(v: Vector2) -> void: _d = (_d + v).limit_length(120.)   # la souris
func _process(dt: float) -> void:
	var tient := permis() and Input.is_action_pressed("roue")
	if tient and not ouverte: ouverte = true; _d = Vector2.ZERO; vise = -1; Son.bruit("carte", jeu.joueur.global_position + Vector3.UP, .35)
	elif not tient and ouverte: ouverte = false; if permis(): _jouer()
	_a = move_toward(_a, 1. if ouverte else 0., dt * (7. if ouverte else 9.)); _tourne = move_toward(_tourne, 0., dt * 5.)
	if ouverte:
		var s := Input.get_vector("vue_gauche", "vue_droite", "vue_haut", "vue_bas"); if s.length() < .35: s = Input.get_vector("gauche", "droite", "avancer", "reculer") if Manette.active else Vector2.ZERO
		if s.length() > .35: _d = s * 110.
		elif Manette.active: _d = _d if vise >= 0 else Vector2.ZERO
		var n := posmod(roundi((_d.angle() + PI / 2) / (TAU / 8.)), 8) if _d.length() > 34. else -1
		if n != vise: vise = n; if n >= 0: Son.bruit("cran", jeu.joueur.global_position + Vector3.UP, .25); Manette.vibre(.12, 0., .03)
		var ch := int(Input.is_action_just_pressed("zoom_moins") or Input.is_action_just_pressed("choix1") and not Manette.active or Input.is_action_just_pressed("gifler")) - int(Input.is_action_just_pressed("zoom_plus"))
		if ch != 0: serie = posmod(serie + ch, SERIES.size()); _tourne = float(ch); Son.bruit("carte", jeu.joueur.global_position + Vector3.UP, .3)
	for i in 8: _g[i] = lerpf(_g[i], 1. if i == vise and ouverte else 0., 1. - exp(-dt * 18.))
	visible = _a > .005; if visible: queue_redraw()
func _jouer() -> void:
	if vise < 0: return
	var n: int = SERIES[serie][1][vise][0]; var j := jeu.joueur
	if n >= 24 and j.siege != null: Reseau.ici.dit.emit("Lève-toi pour danser."); return
	j.p.gesticuler(n)
func _draw() -> void:
	var e := size.y / 1080.; var o := size * Vector2(.5, .5); var u := 1. - pow(1. - _a, 3.); var f := Platine.police("sansita-gras"); var S: Array = SERIES[serie]; draw_circle(o, 450 * e * (.9 + .1 * u), Color(.03, .015, .01, .34 * u), true, -1., true)
	if Manette.active: var x0 := o.x - 74. * e; var k0: float = jeu.hud_touche.call(self, Vector2(x0, o.y + 88 * e), Jeu.touche("choix3"), .8 * e, u); draw_string(f, Vector2(x0 + k0 + 9 * e, o.y + 113 * e), "J'accuse !", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(25 * e), 1), Color(1., .95, .84, u))
	for i in 8:
		var a := TAU * i / 8. - PI / 2 + _tourne * .35; var r := (292. - 60. * (1. - u) + 20. * _g[i]) * e; var c := o + Vector2(cos(a), sin(a)) * r; var t := (196. + 40. * _g[i]) * e * (.7 + .3 * u); var incl := (float((i * 37) % 11) - 5.) * .012 * (1. - _g[i]); draw_set_transform(c, incl)
		var clair := lerpf(.80, 1., _g[i]) if vise >= 0 else .95; draw_circle(Vector2(3, 8 + 8 * _g[i]) * e, t * .50, Color(0, 0, 0, .34 * u), true, -1., true); draw_texture_rect(_carton, Rect2(Vector2(-t, -t) * .5, Vector2(t, t)), false, Color(clair, clair, clair, u)); var k := t * .82; draw_texture_rect(_img[S[1][i][0]], Rect2(Vector2(-k, -k) * .5, Vector2(k, k)), false, Color(clair, clair, clair, u)); draw_set_transform(Vector2.ZERO)
	var mot: String = S[1][vise][1] if vise >= 0 else S[0]; var n := int((50 if vise >= 0 else 44) * e); while f.get_string_size(mot, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > 300 * e: n -= 1
	draw_string_outline(f, o + Vector2(-200, 12) * e, mot, HORIZONTAL_ALIGNMENT_CENTER, 400 * e, n, int(12 * e), Color(.05, .02, .015, .6 * u)); draw_string(f, o + Vector2(-200, 12) * e, mot, HORIZONTAL_ALIGNMENT_CENTER, 400 * e, n, Color(1., .95, .84, u) if vise < 0 else Color(1., .78, .40, u))
	var suivant: String = SERIES[(serie + 1) % SERIES.size()][0]; var l := f.get_string_size(suivant, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * e)).x; var x := o.x - (l + 62 * e) * .5; jeu.hud_touche.call(self, Vector2(x, o.y + 34 * e), Jeu.touche("gifler" if Manette.active else "choix1"), e * .8, u); draw_string(f, Vector2(x + (62 if not Manette.active else 66) * e, o.y + 61 * e), suivant, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * e), Color(1., .95, .84, .85 * u))
static func _nom(n: int) -> String: return "g%d" % n if n < 24 else "d%d" % (n - 24)
