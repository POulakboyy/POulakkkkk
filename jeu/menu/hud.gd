class_name Hud extends CanvasLayer
## Presque rien : la touche a cote de l'objet qu'on peut utiliser, et un mot scotche avec les commandes au debut.
const MOT := "ZQSD  marcher\nMaj  courir     Espace  sauter\nE  utiliser\nF  cigarette     G  cigare\nclic  boire, tirer\nclic droit  bousculer\nX  se laisser tomber\nTab  revoir ce mot"
var jeu: Jeu; var bulle := Control.new(); var mot := Control.new(); var _a := 0.0; var _q := Vector2.ZERO; var _t := ""; var _m := 0.0; var _duree := 11.0; var actif := false; var viseur := 0.0
func _init(j: Jeu) -> void:
	jeu = j; layer = 5; bulle.set_anchors_preset(Control.PRESET_FULL_RECT); bulle.mouse_filter = Control.MOUSE_FILTER_IGNORE; bulle.draw.connect(_dessine); add_child(bulle); mot.mouse_filter = Control.MOUSE_FILTER_IGNORE; mot.draw.connect(_papier); add_child(mot)
func _touche(c: Control, q: Vector2, k: String, e: float, a: float) -> float:   # une vraie touche de clavier : flancs, dessus creuse, lettre serigraphiee
	var f := Platine.police("sansita-gras"); var h := 46. * e; var l := maxf(h, f.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * e)).x + 26 * e); var s := StyleBoxFlat.new(); s.set_corner_radius_all(int(9 * e)); s.anti_aliasing_size = 1.
	s.bg_color = Color(.02, .012, .01, .55 * a); s.shadow_color = Color(0, 0, 0, .35 * a); s.shadow_size = int(9 * e); c.draw_style_box(s, Rect2(q + Vector2(0, 3) * e, Vector2(l, h + 3 * e))); s.shadow_size = 0; s.bg_color = Color(.60, .53, .42, a); c.draw_style_box(s, Rect2(q, Vector2(l, h + 2 * e))); s.bg_color = Color(.95, .90, .79, a); s.set_corner_radius_all(int(7 * e)); c.draw_style_box(s, Rect2(q + Vector2(4, 1.5) * e, Vector2(l - 8 * e, h - 7 * e)))
	s.bg_color = Color(.99, .96, .88, a); c.draw_style_box(s, Rect2(q + Vector2(6, 5) * e, Vector2(l - 12 * e, h - 13 * e))); c.draw_string(f, q + Vector2(0, 30 * e), k, HORIZONTAL_ALIGNMENT_CENTER, l, int(25 * e), Color(.16, .10, .08, a)); return l
func _dessine() -> void:
	if _a < .01: return
	var e := bulle.size.y / 1080.; var f := Platine.police("sansita-gras"); var t := int(30 * e); var l := f.get_string_size(_t, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x; var souris := _t.begins_with("Maintiens"); var k := 0. if souris else 58. * e; var q := (_q - Vector2((l + k) * .5, 23 * e)).round()
	if not souris: _touche(bulle, q, "E", e, _a)
	var o := q + Vector2(k, 33 * e); bulle.draw_string_outline(f, o + Vector2(0, 2 * e), _t, HORIZONTAL_ALIGNMENT_LEFT, -1, t, int(9 * e), Color(.04, .02, .015, .42 * _a)); bulle.draw_string(f, o, _t, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color(1., .95, .84, _a))
	if jeu.au_billard and jeu.tir > 0.: var r := Rect2(Vector2(bulle.size.x * .5 - 130 * e, _q.y + 40 * e), Vector2(260, 9) * e); bulle.draw_rect(r, Color(.03, .02, .015, .6)); r.size.x *= jeu.tir; bulle.draw_rect(r, Color(1., .72, .30).lerp(Color(1., .25, .12), jeu.tir))
func _papier() -> void:
	var e := bulle.size.y / 1080.; var s := Vector2(478, 384) * e; var f := Platine.police("main-stylo"); mot.draw_rect(Rect2(Vector2(5, 9) * e, s), Color(0, 0, 0, .30)); mot.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(Vector2.ZERO, s), false, Color(.93, .88, .78)); mot.draw_multiline_string(f, Vector2(34, 66) * e, MOT, HORIZONTAL_ALIGNMENT_LEFT, -1, int(38 * e), -1, Color(.10, .12, .28))
	mot.draw_colored_polygon(PackedVector2Array([Vector2(168, -16) * e, Vector2(272, -21) * e, Vector2(274, 15) * e, Vector2(170, 20) * e]), Color(.93, .86, .62, .55))
func _process(dt: float) -> void:
	var on := actif and jeu.invite != ""; _a = move_toward(_a, 1. if on else 0., dt * 7.); var c := get_viewport().get_camera_3d()
	if on:
		if _t != jeu.invite: _t = jeu.invite; _a = minf(_a, .3)
		var but := Vector2(bulle.size.x * .5, bulle.size.y * .86)
		if jeu.invite_ou != Vector3.INF and c != null and not c.is_position_behind(jeu.invite_ou): but = c.unproject_position(jeu.invite_ou).clamp(bulle.size * Vector2(.14, .12), bulle.size * Vector2(.86, .88))
		_q = but if _a < .35 else _q.lerp(but, 1. - exp(-dt * 16.))
	bulle.queue_redraw(); _duree -= dt if actif else 0.; var montre := actif and (_duree > 0. or Input.is_action_pressed("aide")); _m = move_toward(_m, 1. if montre else 0., dt * 2.6); var e := bulle.size.y / 1080.; var u := 1. - pow(1. - _m, 3.); mot.position = Vector2(lerpf(-560. * e, 52. * e, u), bulle.size.y - 470. * e); mot.rotation = lerpf(-.22, -.035, u); mot.visible = _m > 0.; mot.queue_redraw()
