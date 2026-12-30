extends Node3D
## Les personnages seuls, de pres : gestes, danses, objets en main. -- --sortie=dossier --quoi=g8,g9,d0,f1,... --qui=ours,chat --plan=buste|pied --t=.8
var o := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	RenderingServer.render_loop_enabled = false; var we := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color("6a5a4c"); we.environment = en; add_child(we)
	var sol := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(14, 8); sol.mesh = pl; var ma := StandardMaterial3D.new(); ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ma.albedo_color = Color("8d6f52"); sol.material_override = ma; add_child(sol)
	var corps := StaticBody3D.new(); var fo := CollisionShape3D.new(); fo.shape = WorldBoundaryShape3D.new(); corps.add_child(fo); add_child(corps)
	var especes: PackedStringArray = o.get("qui", "ours,chat,lapin,cochon,canard").split(","); var gens := []; var fumee := Fumee.new(); add_child(fumee); var x := 0.; var pied: bool = o.get("plan", "buste") == "pied"
	for e: String in especes: var g := Marcheur.new(e); add_child(g); x += g.large + .30; g.aller(Transform3D(Basis(Vector3.UP, float(o.get("cap", "0"))), Vector3(x, 0, 0))); x += g.large + .30; var m := Mains.new(g, fumee); g.add_child(m); g.p.qualite(3); gens.append([g, m])
	var c := Camera3D.new(); add_child(c); c.fov = 30.; var vers := Vector3(x * .5, .98 if pied else 1.22, 0); c.look_at_from_position(vers + Vector3(0, .12, x * 1.02 if not pied else x * 1.12 + .6), vers); c.make_current()
	if o.has("gros"): c.fov = 26.; vers = Vector3(x * .5, float(o.gros), 0); c.look_at_from_position(vers + Vector3(0, .10, float(o.get("loin", "3.1"))), vers); sol.visible = false; en.background_color = Color(0, 1, 0)
	for g: Array in gens: g[0].p.regard = c.global_position
	await att(.8); print("pret ", Time.get_ticks_msec())
	for q: String in o.quoi.split(","):
		var n := int(q.substr(1)); var ts: PackedStringArray = o.get("t", ".8").split("+")
		for g: Array in gens:
			match q[0]:
				"g": g[0].p.gesticuler(n)
				"d": g[0].p.gesticuler(24 + n)
				"f": g[1].allumer(n == 2)
				"t": g[1].tirer()
				"v": g[1].servir(n == 2)
				"p": g[1].poser()
				"a": g[1].armer("batte" if n == 1 else "revolver", 0)
				"x": g[1].desarmer()
		if q[0] in "xp": continue
		var av := 0.
		for i in ts.size():
			await att(float(ts[i]) - av); av = float(ts[i]); RenderingServer.render_loop_enabled = true; await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/st_%s_%d.jpg" % [o.sortie, q, i], .92); RenderingServer.render_loop_enabled = false
		print(q, " ", Time.get_ticks_msec())
		if q[0] == "d": for g: Array in gens: g[0].p.gesticuler(0)
	get_tree().quit()
var _tb := 0.0
func _process(dt: float) -> void: _tb += dt; Perso.cadence = 2.; Perso.mesure = _tb * 2.
func att(s: float) -> void: if s > 0.: await get_tree().create_timer(s).timeout
