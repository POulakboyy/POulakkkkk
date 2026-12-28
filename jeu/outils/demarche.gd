extends Node3D
## Planche de demarche : chaque animal, un cycle complet vu de cote et de face, avec les mesures. -- --sortie=dossier --allure=marche|course|v=1.2 --vue=cote|face|dos --qui=ours,chat
var o := {}; const TOUS := ["ours", "chat", "lapin", "cochon", "canard"]; const COL := 10
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.substr(2, i - 2)] = a.substr(i + 1)
	RenderingServer.render_loop_enabled = false; var sol := StaticBody3D.new(); var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(60, 1, 60); f.shape = b; f.position.y = -.5; sol.add_child(f); add_child(sol); sol.collision_layer = 1
	var pl := PlaneMesh.new(); pl.size = Vector2(60, 60); var mi := MeshInstance3D.new(); mi.mesh = pl; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var im := Image.create(2, 2, false, Image.FORMAT_RGB8); im.fill(Color(.33, .34, .36)); im.set_pixel(0, 0, Color(.28, .29, .31)); im.set_pixel(1, 1, Color(.28, .29, .31)); m.albedo_texture = ImageTexture.create_from_image(im); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.uv1_scale = Vector3(150, 150, 1); mi.material_override = m; add_child(mi)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(.45, .47, .5); var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var qui: Array = Array(o.get("qui", ",".join(TOUS)).split(",")); var t := get_viewport().get_visible_rect().size; var feuille := Image.create(int(t.x) * COL, int(t.y) * qui.size(), false, Image.FORMAT_RGB8); var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.make_current(); var vue: String = o.get("vue", "cote"); var al: String = o.get("allure", "marche"); var l := 0
	for e: String in qui:
		var g := Marcheur.new(e); add_child(g); g.aller(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-7, .02, -7))); g.courir = al == "course"; g.envie = Vector3(1, 0, 0)
		if al.begins_with("v"): g.envie *= float(al.substr(1)) / float(g.t.marche)
		if al == "tourne": g.envie = Vector3(1, 0, 0)
		for m2: ShaderMaterial in [g.p.mc, g.p.mp]: m2.set_shader_parameter("projecteur", Vector3(1.6, 1.5, 1.4)); m2.set_shader_parameter("projecteur_dir", Vector3(.3, .8, .9))
		for i in 100: await get_tree().process_frame
		var T := 2. * g.p.pas / maxf(g.velocity.length(), .1); var N := 40; var mes := {"bas": 9., "haut": -9., "gen": [], "han": [], "glisse": 0., "bras": []}; var img := 0; var an := {}; var h: float = float(g.p.modele.infos.mesures.ty) * g.p.ech
		cam.size = h * 1.42
		for i in N * 2:
			var but := g.p.global_position + Vector3(0, h * .56, 0); cam.look_at_from_position(but + {"cote": Vector3(0, .15, 4), "face": Vector3(4, .3, 0), "dos": Vector3(-4, .3, 0), "trois": Vector3(2.4, .8, 3)}[vue], but)
			if i * COL >= img * N and img < COL:
				RenderingServer.render_loop_enabled = true; RenderingServer.force_draw(false); var x := get_viewport().get_texture().get_image(); x.convert(Image.FORMAT_RGB8); feuille.blit_rect(x, Rect2i(Vector2i.ZERO, x.get_size()), Vector2i(img * int(t.x), l * int(t.y))); RenderingServer.render_loop_enabled = false; img += 1
			var n := maxi(1, roundi(T * 60. / N))
			for k in n: await get_tree().process_frame
			var P := g.p.P; var R: Dictionary = g.p.N; mes.bas = minf(mes.bas, P[0].y); mes.haut = maxf(mes.haut, P[0].y); var a: Vector3 = P[R.cuisseG]; var c: Vector3 = P[R.tibiaG]; var d: Vector3 = P[R.piedG]; mes.gen.append(rad_to_deg((c - a).angle_to(d - c))); mes.han.append(rad_to_deg(atan2(c.z - a.z, a.y - c.y))); var bb: Vector3 = P[R.avantG] - P[R.brasG]; mes.bras.append(rad_to_deg(atan2(bb.z, -bb.y)))
			for q: String in ["G", "D"]:
				var f2: Pied = g.p.pieds[q]; if f2.pose: mes.glisse = maxf(mes.glisse, g.p._cheville(f2).distance_to(P[R["pied" + q]]))
		print("%-7s v %.2f  cycle %.2f s  pas %.2f m (%.2f jambe)  bassin %.1f cm  genou %d..%d  cuisse %d..%d  bras %d..%d  pied decale %.1f cm" % [e, g.velocity.length(), T, g.p.pas, g.p.pas / ((g.p.lc + g.p.lt) * g.p.ech), (mes.haut - mes.bas) * 100. * g.p.ech, mes.gen.min(), mes.gen.max(), mes.han.min(), mes.han.max(), mes.bras.min(), mes.bras.max(), mes.glisse * 100.]); g.queue_free(); l += 1
	feuille.save_jpg("%s/dem_%s_%s.jpg" % [o.sortie, al, vue], .93); get_tree().quit()
