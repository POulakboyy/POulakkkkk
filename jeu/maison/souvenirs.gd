class_name Souvenirs extends Node3D
## La photo de groupe et le palmares : ils restent punaises au tableau de liege, chez chacun, d'une soiree a l'autre.
const DOSSIER := "user://photos"; const OEIL := Vector3(.2, 1.62, -4.75); const VERS := Vector3(-.1, .92, -8.6); const ATTENTE := 10000; const MAX := 24
const COINS := [[Vector3(-.35, .10, .034), .62, -.035], [Vector3(-.50, -.27, .034), .29, .05], [Vector3(-.175, -.275, .034), .29, -.03], [Vector3(.60, -.285, .034), .22, .06]]
var jeu: Jeu; var fin := 0; var palm := {}; var _bip := 0; var _n: Node3D; var eclair := 0.
func _init(j: Jeu) -> void: jeu = j; name = "Souvenirs"
func _ready() -> void: _n = Node3D.new(); _n.position = Maison.TABLEAU; _n.rotation.y = PI; add_child(_n); afficher()

# ------------------------------------------------------------------ la photo
@rpc("any_peer", "call_local", "reliable") func demande() -> void: if Reseau.maitre() and fin == 0: prete.rpc(Reseau.horloge() + ATTENTE)
@rpc("authority", "call_local", "reliable") func prete(h: int) -> void: fin = h; _bip = 11; Son.bruit("sonnette", OEIL, .6)
func reste() -> float: return maxf((fin - Reseau.horloge()) / 1000., 0.) if fin != 0 else 0.
func _process(dt: float) -> void:
	eclair = maxf(eclair - dt * 2.2, 0.); if not palm.is_empty(): palm.t += dt; if palm.t > 16.: palm = {}
	if fin == 0: return
	var r := reste(); if ceili(r) < _bip and ceili(r) <= 5 and r > 0.: Son.bruit("cran", OEIL, .8)
	_bip = ceili(r); if r > 0.: return
	fin = 0; eclair = 1.; Son.bruit("allumette", OEIL, .5); Son.bruit("cran", OEIL, 1.); prendre()
	if Reseau.maitre(): var l: Array = jeu.defis.palmares(); if not l.is_empty(): resultat.rpc(l)
@rpc("authority", "call_local", "reliable") func resultat(l: Array) -> void:
	var b := []; for x: Variant in l: if x is Array and x.size() == 3 and b.size() < 5: b.append([str(x[0]).left(40), str(x[1]).left(20), str(x[2]).left(40)])
	palm = {"l": b, "t": 0.}; Son.bruit("bravo", jeu.joueur.global_position + Vector3.UP * 1.6, .7)
	if not (Carnet.d.photos as Array).is_empty() and _jour() == Carnet.d.photos[-1].j and (Carnet.d.photos[-1].l as Array).is_empty(): Carnet.d.photos[-1].l = b
	else: Carnet.d.photos.append({"f": "", "j": _jour(), "l": b, "q": _qui()})
	_ranger(); afficher()
static func _jour() -> String: var h := Time.get_datetime_dict_from_system(); return "%d %s" % [h.day, ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"][h.month - 1]]
static func _qui() -> Array: return Reseau.ici.membres.keys().map(func(id: int) -> String: return Reseau.nom(id)) if Reseau.ici.en_ligne else [Reseau.nom(1)]
func prendre() -> void:
	var v := SubViewport.new(); v.size = Vector2i(960, 600); v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); v.world_3d = get_viewport().world_3d; var c := Camera3D.new(); c.fov = 52.; c.far = 900.; v.add_child(c); c.look_at_from_position(OEIL, VERS); c.make_current()
	for k in 3: await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); v.queue_free(); if im == null: return
	DirAccess.make_dir_recursive_absolute(DOSSIER); var f := "%s/%s.jpg" % [DOSSIER, Time.get_datetime_string_from_system().replace(":", "-")]; im.convert(Image.FORMAT_RGB8); im.save_jpg(f, .92)
	var p: Array = Carnet.d.photos; if not p.is_empty() and p[-1].f == "" and p[-1].j == _jour(): p[-1].f = f
	else: p.append({"f": f, "j": _jour(), "l": [], "q": _qui()})
	_ranger(); afficher(); Reseau.ici.dit.emit("La photo est au tableau, à côté de la porte.")
func _ranger() -> void:
	while Carnet.d.photos.size() > MAX: Carnet.d.photos.pop_front()
	Carnet.ecrire()

# ------------------------------------------------------------------ le tableau
func afficher() -> void:
	for x in _n.get_children(): x.queue_free()
	var l: Array = Carnet.d.photos.filter(func(x: Dictionary) -> bool: return x.f != "" and FileAccess.file_exists(x.f)); l.reverse()
	for i in mini(l.size(), COINS.size()): _tirage(l[i], COINS[i])
	var s: Array = Carnet.d.photos.filter(func(x: Dictionary) -> bool: return not (x.l as Array).is_empty()); if not s.is_empty(): _feuille(s[-1])
	elif l.is_empty(): _feuille({"j": "", "l": [["Rien au tableau", "", "Prends une photo avec tes amis."]]})
func _papier(t: Texture2D, o: Vector3, l: float, h: float, a: float) -> void:
	var q := QuadMesh.new(); q.size = Vector2(l, h); var m := Objets.matiere("vivant", {}).duplicate() as ShaderMaterial; m.shader = load("res://decor/tableau.gdshader"); m.set_shader_parameter("image", t); m.set_shader_parameter("gain", 1.25); m.set_shader_parameter("mat", 1.); var i := Objets.piece(q, m); i.position = o; i.rotation.z = a; _n.add_child(i)
	var b := SphereMesh.new(); b.radius = .009; b.height = .016; b.radial_segments = 12; b.rings = 6; var e := Objets.piece(b, Objets.matiere("vivant", {"teinte": Color("c23a34"), "rug": .3})); e.position = o + Vector3(-sin(a), cos(a), 0) * (h * .5 - .018) + Vector3(0, 0, .006); _n.add_child(e)
func _tirage(x: Dictionary, c: Array) -> void:   # une vraie photo, avec sa marge blanche et la date ecrite dessous
	var im := Image.load_from_file(x.f); if im == null: return
	var ph := ImageTexture.create_from_image(im); var t := await _dessin(Vector2i(1000, 760), func(z: Control) -> void: z.draw_rect(Rect2(0, 0, 1000, 760), Color("f4efe2")); z.draw_texture_rect(ph, Rect2(20, 20, 960, 600), false); z.draw_string(Platine.police("main-stylo"), Vector2(30, 712), "%s   %s" % [x.j, ", ".join(x.q)], HORIZONTAL_ALIGNMENT_LEFT, 940, 84, Color(.10, .12, .28)))
	_papier(t, c[0], c[1], c[1] * .76, c[2]); ph = null
func _feuille(x: Dictionary) -> void: var t := await _dessin(Vector2i(760, 900), func(z: Control) -> void: dessiner(z, x, 760., 900., 1.)); _papier(t, Vector3(.33, .065, .034), .50, .592, .025)
static func dessiner(z: Control, x: Dictionary, l: float, h: float, e: float) -> void:   # la feuille du palmares ; la meme au tableau et a l'ecran
	z.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(0, 0, l, h), false, Color(.97, .93, .83)); z.draw_string(Platine.police("main-pinceau"), Vector2(40, 92) * e, "Ce soir" if x.j == "" else "Le " + x.j, HORIZONTAL_ALIGNMENT_LEFT, l - 80 * e, int(76 * e), Color(.60, .12, .09)); var y := 176. * e
	for r: Array in x.l:
		var f := Platine.police("main-stylo"); var n := int(76 * e); var ln := f.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, n).x; var reste := l - 84 * e - ln - (30 * e if r[1] != "" else 0.); var m := int(62 * e); var ld := f.get_string_size(r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, m).x; if ld > reste: m = int(m * reste / ld); ld = reste
		z.draw_string(Platine.police("sansita-gras"), Vector2(42 * e, y), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(33 * e), Color(.36, .22, .14)); z.draw_string(f, Vector2(42 * e, y + 68 * e), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(.10, .12, .28)); z.draw_string(f, Vector2(l - 42 * e - ld if r[1] != "" else 42 * e, y + 66 * e), r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, m, Color(.10, .12, .28)); y += 140. * e
func _dessin(t: Vector2i, f: Callable) -> Texture2D:
	var v := SubViewport.new(); v.size = t; v.disable_3d = true; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; var z := Control.new(); z.size = t; z.draw.connect(f.bind(z)); v.add_child(z); add_child(v); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); v.queue_free(); if im == null: return null
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
