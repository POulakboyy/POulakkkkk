extends Control
## Roue et signes de manette dessines sans la villa. -- --sortie=dossier
func _ready() -> void:
	Reglages.lire(); Jeu.touches(); var o := {}
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	await get_tree().process_frame; position = Vector2.ZERO; size = get_viewport_rect().size; var f := TextureRect.new(); f.texture = ImageTexture.create_from_image(Image.load_from_file(o.fond)) if o.has("fond") else null; f.set_anchors_preset(PRESET_FULL_RECT); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(f); f.size = size
	var j := Jeu.new(); var h := Hud.new(j); j.hud_touche = h._touche; var r := Roue.new(j); r.set_process(false); add_child(r); r.size = size; await get_tree().process_frame
	for k in 3:
		r._a = 1.; r.serie = k; r.vise = [-1, 0, 1][k]; for i in 8: r._g[i] = 1. if i == r.vise else 0.
		r.visible = true; r.queue_redraw(); await photo("%s/roue_%d.jpg" % [o.sortie, k])
	r.visible = false; var s := Control.new(); s.set_anchors_preset(PRESET_FULL_RECT); add_child(s); s.size = size; Manette.active = true
	s.draw.connect(func() -> void:
		var y := 60.
		for m: String in ["xbox", "playstation", "nintendo", "neutre"]:
			Manette.marque = m; var x := 50.
			for n: String in ["sauter", "utiliser", "choix2", "choix3", "roue", "gifler", "agir", "pousser", "avancer", "gauche", "tomber", "n1", "courir", "aide", "pause", "parler"]: x += Manette.dessiner(s, Vector2(x, y), Manette.signe(n), 1.3, 1.) + 14.
			y += 120.)
	s.queue_redraw(); await photo("%s/signes.jpg" % o.sortie); get_tree().quit()
func photo(n: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(n, .92)
