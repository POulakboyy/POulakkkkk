class_name Chargement extends CanvasLayer
## Plein cadre : une vraie scene du jeu. La guirlande s'allume ampoule par ampoule a mesure que tout arrive.
const SCENES := {"comptoir": "On sort les verres du congélateur", "plongeon": "On remplit la piscine", "poker": "On bat les cartes", "bousculade": "On ramasse l'ours", "canape": "On garde la place du fond"}
const N := 15
var part := 0.0; var _vu := 0.0; var im := TextureRect.new(); var fil := Control.new(); var halo := Control.new(); var mot := Label.new(); var t := 0.0; var fin := false; var on: Texture2D; var off: Texture2D; var _lum := PackedFloat32Array(); var fond := Control.new()
func _init(scene := "") -> void:
	layer = 20; var cles := SCENES.keys(); var n: String = scene if scene != "" else cles[randi() % cles.size()]; fond.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(fond); im.texture = load("res://menu/ecrans/%s.jpg" % n); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.set_anchors_preset(Control.PRESET_FULL_RECT); fond.add_child(im)
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.02, .01, .01, 0)); gr.set_color(1, Color(.02, .01, .01, .82)); g.gradient = gr; g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 1); var v := TextureRect.new(); v.texture = g; v.set_anchors_preset(Control.PRESET_FULL_RECT); v.anchor_top = .62; fond.add_child(v)
	on = load("res://menu/ecrans/ampoule_on.png"); off = load("res://menu/ecrans/ampoule_off.png"); fil.set_anchors_preset(Control.PRESET_FULL_RECT); fil.draw.connect(_dessine); fond.add_child(fil); halo.set_anchors_preset(Control.PRESET_FULL_RECT); var ad := CanvasItemMaterial.new(); ad.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; halo.material = ad; halo.draw.connect(_halos); fond.add_child(halo); _lum.resize(N); var hg := Gradient.new(); hg.set_color(0, Color(1., .62, .26, .46)); hg.add_point(.18, Color(1., .48, .16, .13)); hg.set_color(hg.get_point_count() - 1, Color(1., .4, .1, 0)); lueur.gradient = hg; lueur.fill = GradientTexture2D.FILL_RADIAL; lueur.fill_from = Vector2(.5, .5); lueur.fill_to = Vector2(1., .5); lueur.width = 256; lueur.height = 256
	mot.text = SCENES[n]; mot.add_theme_font_override("font", Platine.police("sansita")); mot.add_theme_color_override("font_color", Color("f3e4c8")); fond.add_child(mot)
var lueur := GradientTexture2D.new()
func _halos() -> void:
	var s := halo.size; var e := s.y / 1080.
	for i in N: if _lum[i] > .01: var q := _pt((i + .5) / N, s) + Vector2(0, 88. * e); var r := 235. * e; halo.draw_texture_rect(lueur, Rect2(q - Vector2(r, r), Vector2(r, r) * 2.), false, Color(1, 1, 1, _lum[i]))
func _pt(u: float, s: Vector2) -> Vector2: var w := fposmod(u * 3., 1.) if u < 1. else 1.; return Vector2(lerpf(-.01, 1.01, u) * s.x, s.y * (.745 + .062 * 4. * w * (1. - w)))   # trois arceaux de cable
func _dessine() -> void:
	var s := fil.size; var l := PackedVector2Array(); var e := s.y / 1080.
	for i in 97: l.append(_pt(i / 96., s))
	fil.draw_polyline(l, Color(.02, .015, .015), 4.5 * e, true)
	for i in N:
		var q := _pt((i + .5) / N, s); var h := 150. * e; var a := sin(t * .9 + i * 1.7) * .05; fil.draw_set_transform(q, a); var r := Rect2(-h * .36, -h * .04, h * .72, h); fil.draw_texture_rect(off, r, false)
		if _lum[i] > .01: fil.draw_texture_rect(on, r, false, Color(1, 1, 1, _lum[i]))
	fil.draw_set_transform(Vector2.ZERO)
func _process(dt: float) -> void:
	t += dt; _vu = move_toward(_vu, part, dt * 1.6); var s := fond.size; mot.add_theme_font_size_override("font_size", int(s.y * .034)); mot.position = Vector2(s.x * .045, s.y * .925); im.pivot_offset = s * .5; im.scale = Vector2.ONE * (1.05 + .012 * t); im.position = Vector2(-t * s.x * .0016, 0); fil.queue_redraw(); halo.queue_redraw()
	for i in N: var b := _vu * N > i + .3; _lum[i] = move_toward(_lum[i], (.93 + .07 * sin(t * 11. + i * 5.)) if b else 0., dt * 7.)
	if fin and _vu >= 1. and _lum[N - 1] > .8: fond.modulate.a -= dt * 2.2; if fond.modulate.a <= 0.: queue_free()
