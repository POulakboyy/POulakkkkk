class_name Quartier extends Node3D
## La rue autour de la villa : route en boucle, voisins, station et night shop. Decoupe en morceaux pour ne dessiner que ce qui est devant soi. La porte d'entree s'ouvre toute seule.
const BORD := 135.; const PORTE := Vector3(-1.1, 0, 5.1)
var jeu: Jeu; var decor: Decor; var infos := {}; var morceaux: Array[MeshInstance3D] = []; var battant := Node3D.new(); var ouvert := 0.; var _v := 0.; var _bloc: CollisionShape3D; var _veut := false; var halos: MultiMeshInstance3D; var plaque: Label3D; var jardin: Jardin; var rue := Node3D.new(); var solide: StaticBody3D; var matieres := {}
func _init(j: Jeu) -> void:
	jeu = j; decor = j.decor; name = "Quartier"; infos = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/quartier.json"))
	var b := FileAccess.get_file_as_bytes("res://donnees/quartier.bin"); var n := b.decode_s32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); var ms := _matiere("mur", "mat"); var mo := _matiere("objet", "mat"); var mp: ShaderMaterial = null
	ms.set_shader_parameter("lum", Textures.lire("lumq")); ms.set_shader_parameter("dir", Textures.lire("dirq"))
	for k: String in h:
		if int(h[k].ni) == 0: continue
		var m := ms if k == "surf" else mo; if k.begins_with("obj_mod"): mp = _matiere("objet", "mod") if mp == null else mp; m = mp
		var i := Objets.piece(decor.maille(b, 4 + n + int(h[k].o), int(h[k].nv), int(h[k].ni), k == "surf", false, Allege.niveaux("quartier", k)), m); add_child(i); morceaux.append(i); matieres["mod" if m == mp else k.left(4).trim_suffix("_")] = m
	jardin = Jardin.new(infos.vert); add_child(jardin); _solide(); _porte(); _halos(); _emballages(); Ambiance.poser(self)
	var reste := [battant, plaque, solide, _bloc.get_parent(), plaque.get_meta("plaque")]; add_child(rue)   # la porte et la plaque sont a la villa ; tout le reste est la rue de l'hote
	for c in get_children(): if not c in reste and c != rue: remove_child(c); rue.add_child(c)
func _matiere(sh: String, t: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://decor/%s.gdshader" % sh); m.set_shader_parameter("ta", Textures.lire(t + "_a")); m.set_shader_parameter("tb", Textures.lire(t + "_b")); m.set_shader_parameter("nuance", Decor.NUANCES); Decor.reflets(m); decor.materiaux.append(m); return m
func _solide() -> void:
	var s := StaticBody3D.new(); add_child(s); solide = s; var v := PackedVector3Array()
	for q: Array in infos.sol: v.append(Vector3(q[0], q[2], -q[1]))
	var c := ConcavePolygonShape3D.new(); c.set_faces(v); c.backface_collision = true; var f := CollisionShape3D.new(); f.shape = c; s.add_child(f)
	for q: Array in infos.col: var x := BoxShape3D.new(); x.size = Vector3(q[1][0], q[1][2], q[1][1]) * 2.; var g := CollisionShape3D.new(); g.shape = x; g.position = Vector3(q[0][0], q[0][2], -q[0][1]); g.rotation.y = q[2]; s.add_child(g)
	var r: Array = infos.rampe; var x := BoxShape3D.new(); x.size = Vector3(r[1][0], r[1][2], r[1][1]) * 2.; var g := CollisionShape3D.new(); g.shape = x; g.position = Vector3(r[0][0], r[0][2], -r[0][1]); g.rotation.z = -float(r[2]); s.add_child(g)
	for w: Array in [[Vector3(0, 8, 83), Vector3(180, 20, 1)], [Vector3(87, 8, -5.7), Vector3(1, 20, 23)], [Vector3(87, 8, 49), Vector3(1, 20, 69)], [Vector3(-87, 8, 24), Vector3(1, 20, 83)], [Vector3(-87, 8, 79), Vector3(1, 20, 9)], [Vector3(50, 8, -17), Vector3(76, 20, 1)], [Vector3(-50, 8, -17), Vector3(76, 20, 1)]]: var y := BoxShape3D.new(); y.size = w[1]; var e := CollisionShape3D.new(); e.shape = y; e.position = w[0]; s.add_child(e)   # au bout du monde, meme en sautant
func _porte() -> void:   # vernie, a hublot : elle vit de son cote, sans reseau, puisque chacun voit les memes gens s'approcher
	var mt: ShaderMaterial = Objets.matiere("vehicule", {}).duplicate(); mt.set_shader_parameter("peinture", Color("1f5d57")); battant.position = PORTE + Vector3(-.50, 0, .02); add_child(battant); var m := Vehicule.maille("porte"); battant.add_child(Objets.piece(m.m.battant, mt)); var v := Objets.piece(m.m.hublot, Objets.matiere("vitre")); battant.add_child(v)
	var s := StaticBody3D.new(); _bloc = CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.02, 2.14, .08); _bloc.shape = x; s.position = PORTE + Vector3(0, 1.07, .02); s.add_child(_bloc); add_child(s)
	plaque = Label3D.new(); plaque.font = load("res://polices/sansita-noir-italique.ttf") if ResourceLoader.exists("res://polices/sansita-noir-italique.ttf") else null; plaque.font_size = 72; plaque.pixel_size = .0011; plaque.modulate = Color("3a2413"); plaque.outline_size = 0; plaque.position = Vector3(PORTE.x + 1.0, 1.62, 5.415); add_child(plaque); nommer("")
	var pl := Objets.piece(BoxMesh.new(), Objets.matiere("vivant", {"teinte": Color("d8a846"), "rug": .3, "metal": 1.})); (pl.mesh as BoxMesh).size = Vector3(.68, .20, .014); pl.position = plaque.position - Vector3(0, 0, .009); add_child(pl); plaque.set_meta("plaque", pl)
func nommer(n: String, vide := false) -> void: plaque.text = "À vendre" if vide else "Chez %s" % n if n != "" else "Chez toi"; plaque.pixel_size = minf(.0019, .58 / maxf(float(plaque.text.length()) * 36., 1.))
func _emballages() -> void:   # a plat sur les boites, enroules sur les bouteilles et les bocaux
	var mt := ShaderMaterial.new(); mt.shader = load("res://decor/etiquette.gdshader"); mt.set_shader_parameter("planche", Textures.lire("etiq")); Decor.reflets(mt); decor.materiaux.append(mt)
	for rond in [false, true]:
		var l: Array = infos.etiq.filter(func(q: Array) -> bool: return (float(q[8]) > 0.) == rond); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = _enroulee() if rond else QuadMesh.new(); m.instance_count = l.size()
		for i in l.size():
			var q: Array = l[i]; var e := Vector3(q[8], q[5], q[8]) if rond else Vector3(q[4], q[5], 1.)
			m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(q[3])) * Basis.from_scale(e), Vector3(q[0], q[2], -float(q[1])))); m.set_instance_color(i, Color(str(q[7]))); m.set_instance_custom_data(i, Color(float(q[6]), clampf(.66 + float(q[2]) * .16, .66, .98), 0, 0))
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = 34.; add_child(n)
	var c := Label3D.new(); c.text = "BONSOIR\nmerci de ne\nrien voler"; c.font = load("res://polices/machine.ttf"); c.font_size = 40; c.pixel_size = .00085; c.modulate = Color("173a4a"); c.outline_size = 0; c.shaded = false; var u := Vector3(-.247, .969, 0); var f := Vector3(-.969, -.247, 0); c.transform = Transform3D(Basis(u.cross(f), u, f), Vector3(-22.52, 1.36, 40.3) + f * .014); add_child(c)
static func _enroulee() -> ArrayMesh:   # demi-cylindre de rayon 1, l'image face a soi
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var p := func(k: int, h: float) -> void: var a := lerpf(-1.45, 1.45, k / 8.); s.set_normal(Vector3(sin(a), 0, cos(a))); s.set_uv(Vector2(k / 8., .5 - h)); s.add_vertex(Vector3(sin(a), h, cos(a)))
	for k in 8: for c: Array in [[k, .5], [k + 1, .5], [k + 1, -.5], [k, .5], [k + 1, -.5], [k, -.5]]: p.call(c[0], c[1])
	return s.commit()
func _halos() -> void:
	var l: Array = infos.glow; halos = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = QuadMesh.new(); m.instance_count = l.size()
	for i in l.size(): var g: Array = l[i]; m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(g[1])), Vector3(g[0][0], g[0][2], -g[0][1]))); m.set_instance_color(i, Color(g[2]).srgb_to_linear())
	halos.multimesh = m; var s := ShaderMaterial.new(); s.shader = load("res://objets/halo.gdshader"); s.set_shader_parameter("solaire", 1.); halos.material_override = s; halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; halos.custom_aabb = AABB(Vector3(-90, -1, -20), Vector3(180, 20, 110)); add_child(halos)

static func _ecart_route(x: float, z: float) -> float:   # distance a l'axe de la rue, un rectangle aux coins ronds
	var q := Vector2(absf(x) - 48., absf(z - 38.5) - 6.); return absf(Vector2(maxf(q.x, 0.), maxf(q.y, 0.)).length() + minf(maxf(q.x, q.y), 0.) - 14.)
func zone(o: Vector3) -> String:   # sur quoi on roule, sur quoi on marche
	if o.z < 5.1 and absf(o.x) < 11. and o.z > -17.2: return "route"
	var d := _ecart_route(o.x, o.z); if d < 5.4: return "route"
	if o.x > -46. and o.x < -10. and o.z > 23.5 and o.z < 45.7: return "route"
	if absf(o.x + 1.2) < 2.1 and absf(o.z - 38.6) < 6.35 or absf(o.x + 4.6) < 4.9 and o.z > 23.6 and o.z < 28.8: return "gravier"
	if o.x > 8. and o.x < 17.3 and o.z > -14.6 and o.z < 14. or absf(o.x + 1.1) < 1.3 and o.z < 14.: return "gravier"
	return "route" if absf(o.x) > 57. and Monde.en_sortie(o.x, o.z) else "herbe"
func _process(dt: float) -> void:
	var v := false; var q := 1e9
	for g in jeu.gens: var d := Vector2((g.global_position.x - PORTE.x) * 1.8, g.global_position.z - PORTE.z).length(); if g.monture == null: q = minf(q, d)   # devant la porte, pas a cote
	v = q < (1.75 if not _veut else 2.3)
	if v != _veut: _veut = v; Son.bruit("porte" if v else "portiere", PORTE + Vector3(0, 1, 0), .7)
	_v += ((1. if _veut else 0.) - ouvert) * 60. * dt; _v *= exp(-dt * 11.); ouvert = clampf(ouvert + _v * dt, -.01, 1.06); battant.rotation.y = ouvert * 1.75; _bloc.disabled = ouvert > .35
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var c := cam.global_position; var dedans := absf(c.x) < 8.1 and absf(c.z) < 5.05 and ouvert < .02
	for i in range(0, morceaux.size()): var m := morceaux[i]; m.visible = not dedans or m.get_aabb().position.z < 3.   # porte fermee, la rue ne se voit pas du salon
	halos.visible = not dedans; jardin.voir(dedans); _facade(cam, c.z > 5.6 and ouvert < .02 and c.distance_to(PORTE) > 4.)
const CACHE := 1 << 9; var _cachee := false
func _facade(cam: Camera3D, oui: bool) -> void:   # vu de la rue, porte fermee, un rayon ne peut pas entrer dans la villa : on ne dessine pas ce qu'elle contient
	if oui and not _cachee:
		_marquer(decor, false); _marquer(jeu.maison, false)
		for r: Node in jeu.tables: _marquer(r, true)
		for r: Node in jeu.stands: _marquer(r, false)
	_cachee = oui; cam.cull_mask = cam.cull_mask & ~CACHE if oui else cam.cull_mask | CACHE
func _marquer(n: Node, table: bool) -> void:
	if n is CharacterBody3D or n is Monde or n is Ciel: return
	if n is GeometryInstance3D and (table or not n is MultiMeshInstance3D):
		var g := n as GeometryInstance3D; var b := g.global_transform * g.get_aabb(); var e := b.end; g.layers = CACHE if b.position.x > -7.95 and e.x < 7.95 and b.position.z > -4.9 and e.z < 5.02 and e.y < 3.7 else 1
	for q in n.get_children(): _marquer(q, table)
