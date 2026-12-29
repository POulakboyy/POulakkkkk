class_name Nettete extends CanvasLayer
## La finesse de l'image : choisit combien de pixels la 3D calcule pour rester fluide, sans jamais descendre sous un plancher net, puis raffermit le resultat.
const LIGNES := 900.   # jamais moins de lignes calculees que ca tant qu'il reste autre chose a baisser
var vue: Viewport; var jeu: Jeu; var pan := ColorRect.new(); var mt := ShaderMaterial.new(); var compte := Label.new(); var actif := true; var _lent := 0.; var _bon := 0.; var _t := 0.; var _n := 0; var _pause := 3.; var ips := 60.
signal baisse(q: int)
func _init(v: Viewport, j: Jeu) -> void:
	vue = v; jeu = j; layer = -20; mt.shader = load("res://decor/nettete.gdshader"); pan.material = mt; pan.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(pan); pan.set_anchors_preset(Control.PRESET_FULL_RECT)
	var h := CanvasLayer.new(); h.layer = 90; add_child(h); h.add_child(compte); compte.position = Vector2(14, 10); compte.add_theme_font_override("font", load("res://polices/machine.ttf")); compte.add_theme_font_size_override("font_size", 15); compte.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); compte.add_theme_constant_override("outline_size", 5); compte.visible = false
func plancher() -> float: return clampf(LIGNES / maxf(float(DisplayServer.window_get_size().y), 1.), .6, 1.)
func _process(dt: float) -> void:
	var s := vue.scaling_3d_scale; mt.set_shader_parameter("pas", 1. / maxf(s, .4)); mt.set_shader_parameter("force", lerpf(.95, .30, clampf((s - .6) / .4, 0., 1.)))
	_t += dt; _n += 1
	if _t > .5:
		ips = _n / _t; _t = 0.; _n = 0; compte.visible = bool(Reglages.d.get("ips", 0))
		if compte.visible: var w := Vector2(DisplayServer.window_get_size()); compte.text = "%d images/s   3D %d x %d sur %d x %d   qualite %d   %s" % [roundi(ips), int(w.x * s), int(w.y * s), int(w.x), int(w.y), Reglages.niveau(), RenderingServer.get_video_adapter_name()]
	if actif and Reglages.d.auto: _tenir(dt)
func _tenir(dt: float) -> void:   # sous 50 images par seconde : d'abord le lissage couteux, puis un peu de finesse, puis les effets ; la nettete part en dernier
	if dt > .25: return
	_pause -= dt; if _pause > 0.: return
	var lim: int = Reglages.LIMITES[Reglages.d.limite]   # limite a 30 par le joueur : 30, c'est normal
	_lent = lerpf(_lent, 1. if dt > 1. / minf(49., 60. if lim == 0 else lim * .8) else 0., .03); _bon = _bon + dt if _lent < .05 else 0.
	if _lent > .55:
		_lent = .1; _pause = 1.2; var p := plancher()
		if vue.msaa_3d > Viewport.MSAA_2X: vue.msaa_3d = Viewport.MSAA_2X
		elif vue.scaling_3d_scale > p + .01: vue.scaling_3d_scale = maxf(vue.scaling_3d_scale - .08, p); _plafond = vue.scaling_3d_scale + .04
		elif Reglages.niveau() > 0: var g := vue.scaling_3d_scale; Reglages.allege += 1; Reglages.appliquer(vue, jeu); vue.scaling_3d_scale = g; baisse.emit(Reglages.niveau())
		elif vue.msaa_3d != Viewport.MSAA_DISABLED: vue.msaa_3d = Viewport.MSAA_DISABLED
		elif ips < 34. and vue.scaling_3d_scale > .56: vue.scaling_3d_scale = maxf(vue.scaling_3d_scale - .05, .55)   # en dernier recours seulement
	elif _bon > 8. and vue.scaling_3d_scale < minf(_plafond, 1.): vue.scaling_3d_scale = minf(vue.scaling_3d_scale + .04, 1.); _bon = 0.
var _plafond := 1.
