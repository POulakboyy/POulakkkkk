extends Node3D
## Scene test jetable : mesurer ce que la machine encaisse avec 8 personnages habilles dans la villa.

const BRUN := Color(.07, .06, .09, .82)
var atlas: Texture2D; var cam := Camera3D.new(); var joueur: CharacterBody3D; var moi: Perso; var bots: Array[Perso] = []; var tous: Array[Perso] = []
var lacet := 2.6; var tangage := -.18; var dist := 3.2; var dist_c := 3.2; var ombres := MultiMesh.new(); var data: Dictionary
var assis := false; var sieges: Array = []; var coucou := 0.0; var ui := CanvasLayer.new(); var hud := Label.new(); var aide := Label.new(); var vest: PanelContainer; var res: PanelContainer; var rl := RichTextLabel.new(); var etiquettes := {}
var bench := false; var btemps := 0.0; var bi := 0; var bres := []; var bfr := PackedFloat32Array(); var bgpu := 0.0; var bcpu := 0.0; var hacc := 0.0; var hn := 0; var tn := Engine.get_physics_ticks_per_second()
var rnd := RandomNumberGenerator.new(); var tactile := DisplayServer.is_touchscreen_available(); var joy := Vector2.ZERO; var jid := -1; var jo := Vector2.ZERO; var lid := -1; var veut_saut := false
var ronde := [Vector3(-3.2, 0, 2.6), Vector3(2.2, 0, 3.6), Vector3(3.0, 0, -6.6), Vector3(-6.8, 0, -7.2), Vector3(-3.4, 0, -6.4)]; var ri := 0
const MODES := [["Qualité max (100 %, lissage x4)", 1.0, Viewport.MSAA_4X], ["Équilibré (100 %, lissage x2)", 1.0, Viewport.MSAA_2X], ["Rapide (75 %, sans lissage)", .75, Viewport.MSAA_DISABLED]]
var mode := 1

func sh(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n)
	for k in p: m.set_shader_parameter(k, p[k])
	return m
func cube(n: String) -> Cubemap:
	var a: Array[Image] = []
	for i in 6: var im: Image = (load("res://data/cube_%s_%d.png" % [n, i]) as Texture2D).get_image(); im.convert(Image.FORMAT_RGB8); im.generate_mipmaps(); a.append(im)
	var c := Cubemap.new(); c.create_from_images(a); return c
func inst(m: Mesh, mt: Material, p := self) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mt; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; p.add_child(o); return o

func _ready() -> void:
	rnd.seed = 12; atlas = load("res://data/atlas.webp"); data = JSON.parse_string(FileAccess.get_file_as_string("res://data/villa.json"))
	var ci := cube("in"); var co := cube("out"); var b := FileAccess.get_file_as_bytes("res://data/villa.bin"); var n := b.decode_s32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	var mats := {"mat": sh("decor", {"atlas": atlas}), "leaf": sh("feuille", {"atlas": atlas}),
		"gloss_in": sh("brillant", {"atlas": atlas, "reflet": ci, "centre": Vector3(.5, 1.5, -1.2), "bmin": Vector3(-8, 0, -5.2), "bmax": Vector3(8, 3.5, 5)}),
		"gloss_out": sh("brillant", {"atlas": atlas, "reflet": co, "centre": Vector3(0, 1.7, -7.2), "bmin": Vector3(-60, -2, -60), "bmax": Vector3(60, 30, -5), "flou": 2.2})}
	for k in h:
		var o := 4 + n + int(h[k][0]); var nv := int(h[k][1]); var ni := int(h[k][2]); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array(); o += nv * 12
		a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array(); o += nv * 8; var g := b.slice(o, o + nv * 4).to_float32_array(); o += nv * 4
		if k.begins_with("gloss"):
			var c := PackedColorArray(); c.resize(nv)
			for i in nv: c[i] = Color(g[i], 0, 0)
			a[Mesh.ARRAY_COLOR] = c
		else: a[Mesh.ARRAY_NORMAL] = null
		a[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); inst(m, mats[k])
	# eau, vitres, ciel, halos, ombres
	var pm := PlaneMesh.new(); pm.size = Vector2(9.9, 4.7); inst(pm, sh("eau", {"caustique": load("res://data/caustique.png"), "reflet": co})).position = Vector3(0, -.13, -11.4)
	var vm := sh("vitre", {"reflet": co}); for s in [-1, 1]: var q := QuadMesh.new(); q.size = Vector2(3.8, 3.1); inst(q, vm).position = Vector3(s * 6.05, 1.65, -5)
	inst(dome(), sh("ciel", {"ciel": load("res://data/ciel.png")}))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var qm := QuadMesh.new(); qm.size = Vector2(2, 2); mm.mesh = qm; mm.instance_count = data.glow.size()
	for i in data.glow.size(): var g = data.glow[i]; mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(g[1])), Vector3(g[0][0], g[0][2], -g[0][1]))); mm.set_instance_color(i, Color(g[2]).srgb_to_linear())
	mminst(mm, sh("halo"))
	# collisions : couche 1 = joueur, couche 2 = camera
	for c in data.col: caisse(Vector3(c[0][0], c[0][2], -c[0][1]), Vector3(c[1][0], c[1][2], c[1][1]), c[2], 3 if c[0][2] + c[1][2] > 2.4 else 1)
	caisse(Vector3(0, -.5, -6), Vector3(14, .5, 14), 0, 3); caisse(Vector3(0, 3.65, 0), Vector3(8.4, .15, 5.4), 0, 2); caisse(Vector3(0, 1, -11.4), Vector3(4.95, 1.2, 2.35), 0, 1)
	Perso.charger(); Perso.mat = sh("perso", {"haut": load("res://data/grille_up.png"), "bas": load("res://data/grille_down.png")})
	joueur = CharacterBody3D.new(); var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = .24; cap.height = 1.75; cs.shape = cap; cs.position.y = .875; joueur.add_child(cs); add_child(joueur); joueur.position = Vector3(-1.6, .02, -3.4)
	moi = Perso.new({"tete": 0, "gabarit": 4, "nez": 1, "peau": 1, "coupe": 1, "ccheveux": 1, "poils": 2, "chapeau": 1, "cchapeau": 2, "lunettes": 3, "haut": 1, "chaut": 4, "bas": 0, "cbas": 1, "cshoes": 0, "extra": 2}); joueur.add_child(moi); tous.append(moi)
	var L := [   # tete gabarit peau nez coupe ccheveux poils chapeau cchapeau lunettes haut chaut bas cbas cshoes extra
		[1, 0, 0, 0, 0, 0, 2, 6, 1, 0, 2, 1, 0, 1, 1, 0], [0, 2, 4, 2, 3, 0, 3, 0, 7, 2, 1, 3, 0, 5, 0, 1], [3, 3, 0, 0, 0, 0, 0, 5, 9, 0, 2, 9, 0, 5, 9, 0], [2, 1, 0, 0, 0, 0, 0, 3, 3, 1, 0, 7, 1, 5, 0, 2],
		[5, 4, 0, 0, 0, 3, 0, 2, 4, 2, 0, 2, 1, 0, 2, 2], [4, 2, 0, 0, 0, 1, 0, 7, 6, 3, 2, 6, 0, 1, 1, 2], [0, 5, 1, 0, 2, 6, 1, 0, 0, 4, 1, 5, 0, 8, 3, 0]]
	for i in 7:
		var l := {}; var ks := Perso.MENU.keys()
		for j in ks.size(): l[ks[j]] = L[i][j]
		var p := Perso.new(l); add_child(p); bots.append(p); tous.append(p); p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var S: Array = data.seats; for k in [[0, 1], [1, 2], [2, 4], [3, 5]]: var s = S[k[1]]; bots[k[0]].position = Vector3(s[0], 0, -s[1]); bots[k[0]].rotation.y = PI / 2 + s[2]; bots[k[0]].etat = "poker"
	bots[4].position = Vector3(-2.2, 0, 2.9); bots[4].rotation.y = .5; bots[4].etat = "danse"; bots[5].position = Vector3(-4.55, 0, .1); bots[5].rotation.y = -PI / 2; bots[5].etat = "tabouret"; bots[6].position = ronde[0]; bots[6].etat = "marche"; bots[6].vitesse = 1.35
	for i in [0, 3]: var s = S[i]; sieges.append([Vector3(s[0], 0, -s[1]), PI / 2 + s[2], "poker"])
	for y in [-3.3, -2.3, -1.2, .9]: sieges.append([Vector3(-4.55, 0, -y), -PI / 2, "tabouret"])
	for y in [1.35, 2.2, 3.05]: sieges.append([Vector3(6.75, 0, -y), -PI / 2, "assis"])
	ombres.transform_format = MultiMesh.TRANSFORM_3D; ombres.use_colors = true; var op := PlaneMesh.new(); op.size = Vector2(1, 1); ombres.mesh = op; ombres.instance_count = 8; var oi := mminst(ombres, sh("ombre")); oi.custom_aabb = AABB(Vector3(-12, 0, -18), Vector3(24, 1, 24))
	cam.fov = 62; cam.near = .08; cam.far = 140; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.make_current(); cam.cull_mask = 0xFFFFF
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); appliquer(1); interface()
	if not tactile: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if "--shots" in OS.get_cmdline_user_args(): photos()
	if "--bench" in OS.get_cmdline_user_args(): lancer_bench()
	if "--play" in OS.get_cmdline_user_args(): jouer()

func mminst(m: MultiMesh, mt: Material) -> MultiMeshInstance3D:
	var o := MultiMeshInstance3D.new(); o.multimesh = m; o.material_override = mt; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(o); return o
func caisse(c: Vector3, h: Vector3, a: float, couche: int) -> void:
	var s := StaticBody3D.new(); s.collision_layer = couche; s.collision_mask = 0; var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = h * 2; q.shape = x; s.add_child(q); add_child(s); s.position = c; s.rotation.y = a
func dome() -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var A := 48; var E := 14
	for j in E + 1:
		var e := deg_to_rad(lerpf(75, -15, float(j) / E))
		for i in A + 1: var a := TAU * i / A; v.append(Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * 100.0); u.append(Vector2(float(i) / A, clampf(float(j) / E, .002, .998)))
	for j in E:
		for i in A: var k := j * (A + 1) + i; ix.append_array([k, k + 1, k + A + 1, k + 1, k + A + 2, k + A + 1])
	v.append(Vector3(0, 100, 0)); u.append(Vector2(.5, .002)); for i in A: ix.append_array([v.size() - 1, i + 1, i])
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_TEX_UV] = u; r[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r); return m

# ------------------------------------------------------------------ interface
func style(p: PanelContainer) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = BRUN; s.set_corner_radius_all(10); s.set_content_margin_all(16); p.add_theme_stylebox_override("panel", s)
func interface() -> void:
	add_child(ui); var e := clampf(get_window().size.y / 820.0, 1.0, 2.0); ui.scale = Vector2.ONE * e
	hud.position = Vector2(16, 12); hud.add_theme_font_size_override("font_size", 16); hud.add_theme_constant_override("outline_size", 5); hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); ui.add_child(hud)
	aide.text = "ZQSD ou WASD bouger · Maj courir · Espace sauter · E s'asseoir · F coucou · C vestiaire · M qualité · B TEST DE PERFORMANCE · F11 fenêtre · Échap souris / quitter"; aide.add_theme_font_size_override("font_size", 14); aide.add_theme_constant_override("outline_size", 5); aide.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); ui.add_child(aide)
	vest = PanelContainer.new(); style(vest); vest.visible = false; ui.add_child(vest); var v := VBoxContainer.new(); vest.add_child(v); var ti := Label.new(); ti.text = "Vestiaire"; ti.add_theme_font_size_override("font_size", 22); v.add_child(ti)
	for k in Perso.MENU:
		var r := HBoxContainer.new(); v.add_child(r); var n := Label.new(); n.text = Perso.MENU[k][0]; n.custom_minimum_size.x = 150; r.add_child(n)
		for s in [-1, 0, 1]:
			if s == 0: var l := Label.new(); l.custom_minimum_size.x = 165; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(l); etiquettes[k] = l
			else: var bt := Button.new(); bt.text = "◀" if s < 0 else "▶"; bt.focus_mode = Control.FOCUS_NONE; bt.pressed.connect(changer.bind(k, s)); r.add_child(bt)
	var bh := Button.new(); bh.text = "Au hasard"; bh.focus_mode = Control.FOCUS_NONE; bh.pressed.connect(func(): rnd.randomize(); moi.habiller(Perso.hasard(rnd)); noms()); v.add_child(bh); noms()
	res = PanelContainer.new(); style(res); res.visible = false; ui.add_child(res); rl.bbcode_enabled = true; rl.fit_content = true; rl.custom_minimum_size = Vector2(640, 0); rl.scroll_active = false; res.add_child(rl)
	if tactile:
		aide.text = ""; var i := 0
		for b in [["Saut", func(): veut_saut = true], ["S'asseoir", asseoir], ["Vestiaire", vestiaire], ["Test perf", lancer_bench]]: var bt := Button.new(); bt.text = b[0]; bt.custom_minimum_size = Vector2(120, 56); bt.pressed.connect(b[1]); ui.add_child(bt); bt.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT); bt.position = Vector2(get_window().size.x / e - 140, 20 + 66 * i); i += 1
func placer() -> void:
	ui.scale = Vector2.ONE * clampf(minf(get_window().size.y / 820.0, get_window().size.x / 1240.0), .55, 2.2); var s := Vector2(get_window().size) / ui.scale; aide.position = Vector2(16, s.y - 30); vest.position = Vector2(s.x - vest.size.x - 24, (s.y - vest.size.y) / 2); res.position = (s - res.size) / 2
func noms() -> void:
	for k in etiquettes:
		var i: int = moi.look[k]; etiquettes[k].text = Perso.NOMS[k][i] if k in Perso.NOMS else "■  %d" % (i + 1)
		if k not in Perso.NOMS: etiquettes[k].add_theme_color_override("font_color", Color((Perso.PELAGES[moi.look.tete] if k == "peau" and moi.look.tete > 0 else Perso.PEAUX if k == "peau" else Perso.CHEVEUX if k == "ccheveux" else Perso.TISSUS)[i]).lightened(.25))
func changer(k: String, s: int) -> void: var l := moi.look.duplicate(); l[k] = posmod(l[k] + s, int(Perso.MENU[k][1])); moi.habiller(l); noms()
func vestiaire() -> void:
	if bench: return
	vest.visible = not vest.visible; if assis: asseoir()
	if not tactile: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if vest.visible else Input.MOUSE_MODE_CAPTURED
func appliquer(m: int) -> void: mode = m; get_viewport().scaling_3d_scale = MODES[m][1]; get_viewport().msaa_3d = MODES[m][2]
func asseoir() -> void:
	if assis: assis = false; joueur.position += Vector3(sin(moi.rotation.y), 0, cos(moi.rotation.y)) * -.0 + Vector3(0, .05, 0); joueur.global_position = sortie; joueur.reset_physics_interpolation(); return
	var b = null; var bd := 1.6
	for s in sieges: var dd: float = s[0].distance_to(joueur.position); if dd < bd: bd = dd; b = s
	if b: assis = true; sortie = joueur.global_position; joueur.position = b[0]; joueur.velocity = Vector3.ZERO; joueur.reset_physics_interpolation(); moi.rotation.y = b[1]; moi.etat = b[2]
var sortie := Vector3.ZERO

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: lacet -= e.relative.x * .0028; tangage = clampf(tangage - e.relative.y * .0028, -1.1, .75)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(1.2, dist - .3)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(6., dist + .3)
		elif res.visible: res.visible = false
		elif not vest.visible and not tactile: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventScreenTouch:
		if e.pressed: res.visible = false
		if e.pressed and e.position.x < get_window().size.x * .4 and jid < 0: jid = e.index; jo = e.position
		elif e.pressed: lid = e.index
		elif e.index == jid: jid = -1; joy = Vector2.ZERO
		elif e.index == lid: lid = -1
	elif e is InputEventScreenDrag:
		if e.index == jid: joy = ((e.position - jo) / (get_window().size.y * .12)).limit_length(1)
		elif e.index == lid: lacet -= e.relative.x * .005; tangage = clampf(tangage - e.relative.y * .005, -1.1, .75)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if bench: bench = false; fin_bench()
				elif res.visible: res.visible = false
				elif vest.visible: vestiaire()
				elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				else: get_tree().quit()
			KEY_E: asseoir()
			KEY_F: coucou = 2.2
			KEY_C: vestiaire()
			KEY_M: if not bench: appliquer((mode + 1) % 3)
			KEY_B: lancer_bench()
			KEY_SPACE: veut_saut = true
			KEY_F11: get_window().mode = Window.MODE_WINDOWED if get_window().mode != Window.MODE_WINDOWED else Window.MODE_FULLSCREEN

func _physics_process(dt: float) -> void:
	if bench: return
	var k := func(a: Key, b: Key) -> float: return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))
	var v := Vector2(k.call(KEY_D, KEY_RIGHT) - k.call(KEY_A, KEY_LEFT), k.call(KEY_S, KEY_DOWN) - k.call(KEY_W, KEY_UP)).limit_length(1) + joy   # touches physiques : ZQSD en azerty, WASD en qwerty
	if vest.visible: v = Vector2.ZERO
	if assis:
		if v.length() > .3 or veut_saut: asseoir()
		veut_saut = false; return
	var w := Vector3(v.x, 0, v.y).rotated(Vector3.UP, lacet); var s := 4.6 if Input.is_key_pressed(KEY_SHIFT) or joy.length() > .92 else 1.75; var h := Vector3(joueur.velocity.x, 0, joueur.velocity.z).move_toward(w * s, dt * 18)
	joueur.velocity = Vector3(h.x, joueur.velocity.y - 14 * dt, h.z)
	if joueur.is_on_floor() and veut_saut and not vest.visible: joueur.velocity.y = 4.6
	veut_saut = false; joueur.move_and_slide()
	if w.length() > .1: moi.rotation.y = lerp_angle(moi.rotation.y, atan2(w.x, w.z), 1 - exp(-dt * 12))
	coucou -= dt; moi.vitesse = h.length(); moi.etat = "saut" if not joueur.is_on_floor() else "marche" if moi.vitesse > .25 else "coucou" if coucou > 0 else "idle"

func _process(dt: float) -> void:
	var c := ronde[ri] as Vector3; var b := bots[6]; var dl := c - b.position; b.position += dl.normalized() * minf(dl.length(), dt * b.vitesse); b.rotation.y = lerp_angle(b.rotation.y, atan2(dl.x, dl.z), 1 - exp(-dt * 6)); if dl.length() < .1: ri = (ri + 1) % ronde.size()
	for i in tous.size():
		var p := tous[i]; p.animer(dt); var o := p.global_position if p != moi else joueur.get_global_transform_interpolated().origin; var z: float = 1.0 if p.etat not in ["poker", "assis"] else 1.25
		ombres.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * z), Vector3(o.x, .036, o.z))); ombres.set_instance_color(i, Color(1, 1, 1, clampf(1 - (o.y) * .7, .2, 1)))
	if bench: pas_bench(dt)
	elif not photo: camera(dt)
	hacc += dt; hn += 1
	if hacc > .4:
		var v := get_viewport().get_viewport_rid(); var g := RenderingServer.viewport_get_measured_render_time_gpu(v); var q := RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu()
		hud.text = "%d FPS   (%.2f ms par image)\nCarte graphique %s ms · %s\n%s" % [roundi(hn / hacc), hacc / hn * 1000, "%.2f" % g if g > 0 else "?", RenderingServer.get_video_adapter_name(), MODES[mode][0]]; hacc = 0; hn = 0; placer()

func camera(dt: float) -> void:
	var pp := joueur.get_global_transform_interpolated().origin; var dv := dist; var cible := pp + Vector3(0, (1.5 if not assis else 1.2) * lerpf(1.0, moi.taille, .7), 0); var tg := tangage; var la := lacet; var dec := .32
	if vest.visible: dv = 2.3 * maxf(moi.taille, .8); cible = pp + Vector3(0, 1.22 * moi.taille, 0); tg = -.06; la = moi.rotation.y + .25; dec = .42
	var bs := Basis.from_euler(Vector3(tg, la, 0)); cible += bs.x * dec; var f := cible + bs.z * dv
	var q := PhysicsRayQueryParameters3D.create(pp + Vector3(0, 1.4, 0), f, 2); var r := get_world_3d().direct_space_state.intersect_ray(q); var dm := dv
	if r: dm = maxf(.35, cible.distance_to(r.position) - .18)
	dist_c = minf(dm, lerpf(dist_c, dm, 1 - exp(-dt * 8))); cam.global_transform = Transform3D(bs, cible + bs.z * dist_c)

# ------------------------------------------------------------------ test de performance
const TRAJET := [[Vector3(-3.4, 1.7, -4.3), Vector3(2, 1.0, 2)], [Vector3(-2.6, 1.6, -1.5), Vector3(1, .9, 1.7)], [Vector3(-.6, 1.55, -.4), Vector3(1.4, .9, 2.2)], [Vector3(3.6, 1.6, -.9), Vector3(-1.5, 1.0, 1.6)], [Vector3(4.4, 1.7, -4.4), Vector3(-4, 1.1, 1)], [Vector3(.5, 1.7, -7.6), Vector3(-2, .3, -13)], [Vector3(6.2, 1.9, -15.4), Vector3(-1, 1.0, -3)], [Vector3(-3.4, 1.7, -8.2), Vector3(1, 1.1, 1)]]
const DUREE := 8.0
func lancer_bench() -> void:
	if bench: return
	if vest.visible: vestiaire()
	if assis: asseoir()
	bench = true; bres = []; bi = 0; btemps = -1.0; bfr.clear(); bgpu = 0; bcpu = 0; res.visible = false; appliquer(0); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); aide.visible = false
func pas_bench(dt: float) -> void:
	btemps += dt; var u := clampf(btemps / DUREE, 0, .9999) * (TRAJET.size() - 1); var i := int(u); var f := smoothstep(0, 1, u - i); var a: Array = TRAJET[i]; var z: Array = TRAJET[i + 1]; cam.look_at_from_position(a[0].lerp(z[0], f), a[1].lerp(z[1], f))
	if btemps > 0: bfr.append(dt); var v := get_viewport().get_viewport_rid(); bgpu += RenderingServer.viewport_get_measured_render_time_gpu(v); bcpu += RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu()
	if btemps >= DUREE:
		var s := 0.0; for x in bfr: s += x
		var t := bfr.duplicate(); t.sort(); var n := t.size(); var pire := 0.0; var k := maxi(1, n / 100); for j in k: pire += t[n - 1 - j]
		bres.append([MODES[bi][0], n / s, k / pire, bgpu / n, bcpu / n]); bi += 1; btemps = -1.0; bfr.clear(); bgpu = 0; bcpu = 0
		if bi >= 3: bench = false; fin_bench()
		else: appliquer(bi)
func fin_bench() -> void:
	aide.visible = true; appliquer(1); if bres.is_empty(): return
	var w := get_window().size; var hz := DisplayServer.screen_get_refresh_rate(); var tx := "Machine : %s\nCarte graphique : %s\nImage : %d x %d, écran %d Hz\n\n" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name(), w.x, w.y, maxi(0, roundi(hz))]; var bb := "[font_size=24]Résultat du test[/font_size]\n\n"; var ok := ""
	for r in bres:
		tx += "%s : %d FPS en moyenne, %d dans les pires moments (carte graphique %s ms)\n" % [r[0], roundi(r[1]), roundi(r[2]), "%.2f" % r[3] if r[3] > 0 else "?"]
		if r[1] >= 250 and ok == "": ok = r[0]
	tx += "\nObjectif 250 FPS : %s\n" % ("atteint en « %s »" % ok if ok != "" else "pas atteint"); if hz > 0 and absf(bres[2][1] - hz) < 3: tx += "Attention : ton pilote bloque sur la fréquence de l'écran, le résultat n'est pas représentatif.\n"
	bb += tx + "\n[color=#ffb877]Résultat copié : tu peux le coller dans la conversation.[/color]\nÉchap ou clic pour fermer."; rl.text = bb; res.visible = true; DisplayServer.clipboard_set(tx); print(tx); var fa := FileAccess.open("user://resultat.txt", FileAccess.WRITE); if fa: fa.store_string(tx)
	if "--bench" in OS.get_cmdline_user_args(): get_tree().quit()

# ------------------------------------------------------------------ captures (verification)
var photo := false
func photos() -> void:
	photo = true; ui.visible = false; var V := {"salon": [Vector3(-3.2, 1.9, -4.4), Vector3(2.2, 1.1, 3)], "poker": [Vector3(-.9, 1.75, -.7), Vector3(1.3, .85, 2.1)], "bar": [Vector3(-2.6, 1.6, -1.6), Vector3(-5.6, 1.15, .9)], "piscine": [Vector3(-6.5, 2.1, -6.6), Vector3(2.5, .3, -14)], "dehors": [Vector3(3, 2.1, -16), Vector3(-1, 1.2, -2)], "sol": [Vector3(4.0, 1.5, -4.6), Vector3(-2, .6, 1.5)]}
	await get_tree().create_timer(1.0).timeout
	for k in V: cam.look_at_from_position(V[k][0], V[k][1]); await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://%s.png" % k)
	for i in 8:
		var p := tous[i]; p.global_position = Vector3(-3.15 + i * .9 - 1.0, 0, -1.6); p.rotation.y = PI + .15; p.etat = "idle" if i != 6 else "coucou"
	bots[6].vitesse = 0; await get_tree().create_timer(.8).timeout; cam.look_at_from_position(Vector3(-1, 1.35, -6.4), Vector3(-1, .95, -1.6)); cam.fov = 48; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://groupe.png")
	for i in [0, 1, 2, 3, 4, 5, 6, 7]: var h := tous[i].global_position + Vector3(0, 1.52 * tous[i].taille, 0); cam.look_at_from_position(h + Vector3(.45, .02, -1.25), h - Vector3(-.0, .12, 0)); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://visage%d.png" % i)
	photo = false; ui.visible = true; cam.fov = 62; vestiaire(); await get_tree().create_timer(1.2).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://vestiaire.png"); get_tree().quit()

func touche(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e)
func jouer() -> void:   # session automatique : marche, saut, assise, vestiaire
	var cap := func(n: String): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://j_%s.png" % n); print(n, " pos=", joueur.position.snappedf(.01), " etat=", moi.etat, " sol=", joueur.is_on_floor())
	var att := func(s: float): RenderingServer.render_loop_enabled = false; await get_tree().create_timer(s).timeout; RenderingServer.render_loop_enabled = true; await get_tree().process_frame; await get_tree().process_frame   # lancer avec --fixed-fps 60
	await att.call(.6); await cap.call("debut"); touche(KEY_W, true); await att.call(.9); await cap.call("marche"); touche(KEY_SHIFT, true); await att.call(.8); await cap.call("course"); touche(KEY_SPACE, true); await att.call(.2); await cap.call("saut"); touche(KEY_SPACE, false); touche(KEY_SHIFT, false); await att.call(3.0); touche(KEY_W, false); await att.call(.6); await cap.call("mur")
	joueur.position = Vector3(-3.7, .05, 1.2); joueur.reset_physics_interpolation(); lacet = 1.2; await att.call(.4); touche(KEY_E, true); touche(KEY_E, false); await att.call(1.0); await cap.call("tabouret"); touche(KEY_E, true); touche(KEY_E, false); await att.call(.5); await cap.call("debout")
	changer("tete", 1); changer("chapeau", 4); touche(KEY_C, true); touche(KEY_C, false); await att.call(1.2); await cap.call("vestiaire"); get_tree().quit()
