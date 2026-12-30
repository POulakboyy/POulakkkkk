class_name Chauffe extends Node3D
## Derriere l'ecran de chargement : chaque matiere du jeu est dessinee une fois, en tout petit, meme celles de l'autre bout de la carte.
## Le moteur prepare les shaders au premier dessin ; sans ca, c'est en roulant que l'image se fige.
const PX := 260.   # au-dela de 260 fois sa taille, un objet fait moins de 2 pixels : on ne le dessine plus
var liste := []; var vus := {}; var _n := 0
func _init(racine: Node) -> void:
	name = "Chauffe"; _voir(racine)
func _voir(n: Node) -> void:
	for x in n.get_children(true): _voir(x)
	if not n is GeometryInstance3D: return
	var g := n as GeometryInstance3D; var m: Mesh = null; var multi := 0; var os := false
	if g is MeshInstance3D: m = g.mesh; os = g.skin != null
	elif g is MultiMeshInstance3D and g.multimesh != null: m = g.multimesh.mesh; multi = 1 + (2 if g.multimesh.use_colors else 0) + (4 if g.multimesh.use_custom_data else 0)
	if m == null: return
	for s in m.get_surface_count():
		var mt: Material = g.material_override
		if mt == null and g is MeshInstance3D: mt = g.get_active_material(s)
		if mt == null: mt = m.surface_get_material(s)
		if mt == null: continue
		for t: Material in [mt, mt.next_pass, g.material_overlay]:
			if t == null: continue
			var k := [t.shader.get_rid() if t is ShaderMaterial and t.shader != null else t.get_class(), RenderingServer.mesh_get_surface(m.get_rid(), s).format, multi]
			if not vus.has(k): vus[k] = true; liste.append([m, t, multi])
func reste() -> int: return liste.size() - _n
func suite(cam: Camera3D, combien: int) -> void:   # les prochaines, posees devant la camera ; les precedentes s'en vont
	for c in get_children(): c.queue_free()
	global_transform = cam.global_transform
	for i in mini(combien, reste()):
		var q: Array = liste[_n]; _n += 1; var g: GeometryInstance3D
		if q[2] == 0: g = MeshInstance3D.new(); g.mesh = q[0]
		else:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = (q[2] - 1) & 2 != 0; mm.use_custom_data = (q[2] - 1) & 4 != 0; mm.mesh = q[0]; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); g = MultiMeshInstance3D.new(); g.multimesh = mm
		var bo: AABB = (q[0] as Mesh).get_aabb(); var e := .06 / maxf(bo.get_longest_axis_size(), .01); g.material_override = q[1]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3.ONE * -9e3, Vector3.ONE * 18e3); g.transform = Transform3D(Basis().scaled(Vector3.ONE * e), Vector3((i % 6) * .1 - .25, .1 - (i / 6) * .1, -1.) - bo.get_center() * e); add_child(g)
static func portee(n: Node) -> void:   # au-dela de la distance ou il ne fait plus que deux pixels, un objet n'est plus envoye a la carte graphique
	if n is MeshInstance3D and n.mesh != null and n.visibility_range_end == 0. and n.custom_aabb.size == Vector3.ZERO:
		var b: Basis = n.global_basis if n.is_inside_tree() else Basis(); n.visibility_range_end = maxf(n.get_aabb().get_longest_axis_size() * maxf(b.x.length(), maxf(b.y.length(), b.z.length())) * PX, 25.)
	for x in n.get_children(true): portee(x)
