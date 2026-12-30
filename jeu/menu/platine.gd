class_name Platine extends Node3D
## Une platine de parlophone : des etiquettes ecrites a la main, un bouton de sonnette ou une molette par ligne.
signal choisi(i: int, sens: int)
const W := .27; const HT := .088; const RO := .058; const BA := .024
const MAINS := {"plume": "main-plume", "pinceau": "main-pinceau", "feutre": "main-feutre", "stylo": "main-stylo", "machine": "machine"}
var lignes: Array = []; var haut := 0.0; var survol := -1; var _et: Array[ShaderMaterial] = []; var _bt: Array[Node3D] = []; var _vp: Array[SubViewport] = []; var _val: Array[Label] = []; var _al := PackedFloat32Array(); var _enf := PackedFloat32Array(); var _tour := PackedFloat32Array(); var _tv := PackedFloat32Array(); var lampe := Vector3.ZERO
static var _polices := {}
static func police(n: String) -> Font:
	if not _polices.has(n): _polices[n] = load("res://polices/%s.ttf" % n)
	return _polices[n]
static func relief(nom: String, t: Vector2, ep: float, lampe_: Vector3, force := .42, brosse := 1.) -> Node3D:   # plaque a relief, avec son epaisseur et son ombre sur le mur
	var n := Node3D.new(); var q := QuadMesh.new(); q.size = t; var m := Objets.matiere("vivant", {}).duplicate() as ShaderMaterial; m.shader = load("res://menu/platine.gdshader"); m.set_shader_parameter("ta", Textures.lire(nom + "a")); m.set_shader_parameter("tb", Textures.lire(nom + "b")); m.set_shader_parameter("lampe", lampe_); m.set_shader_parameter("force", force); m.set_shader_parameter("brosse", brosse); var f := Objets.piece(q, m); f.position.z = ep; f.name = "face"; n.add_child(f)
	var b := BoxMesh.new(); b.size = Vector3(t.x, t.y, ep - .0004); var c := Objets.piece(b, Objets.matiere("vivant", {"teinte": Color("8a6530") if brosse > 0. else Color("1d2f5c"), "rug": .35, "metal": brosse})); c.position.z = ep * .5 - .0004; n.add_child(c); var o := QuadMesh.new(); o.size = t + Vector2.ONE * .12; var om := ShaderMaterial.new(); om.shader = load("res://menu/ombre.gdshader"); om.set_shader_parameter("taille", t); var op := Objets.piece(o, om); op.position.z = -.001; op.name = "ombre"; n.add_child(op); return n

func _init(l: Array, lampe_: Vector3, force := .42) -> void:   # ligne : {texte, main} ou {nom, valeurs, i}
	lignes = l; lampe = lampe_; var n := l.size(); haut = HT + RO * n + BA; add_child(relief("plat%d" % n, Vector2(W, haut), .006, lampe, force)); _al.resize(n); _enf.resize(n); _tour.resize(n); _tv.resize(n)
	var ax := 262.; for d: Dictionary in l: if d.has("nom"): ax = maxf(ax, 26. + police("machine").get_string_size(d.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x + 30.)   # les valeurs s'alignent apres le plus long nom
	for i in n:
		var d: Dictionary = l[i]; var y := haut * .5 - HT - RO * (i + .5); var v := SubViewport.new(); v.size = Vector2i(704, 184); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); _vp.append(v); var tx := Label.new(); v.add_child(tx); _val.append(tx); tx.position = Vector2(34, -6); tx.size = Vector2(640, 196); tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; tx.add_theme_color_override("font_color", d.get("encre", Color("1d2440")))
		var ma: String = d.get("main", "feutre"); tx.add_theme_font_override("font", police(MAINS[ma])); tx.add_theme_font_size_override("font_size", int(({"plume": 98, "pinceau": 124, "feutre": 120, "stylo": 150, "machine": 74}[ma] as int) * d.get("corps", .86 if d.has("nom") else 1.)))
		if d.has("nom"): var ti := Label.new(); v.add_child(ti); ti.position = Vector2(26, 0); ti.size = Vector2(ax - 26., 184); ti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ti.add_theme_font_override("font", police("machine")); ti.add_theme_font_size_override("font_size", 54); ti.add_theme_color_override("font_color", Color("2a231d")); ti.text = d.nom; tx.position.x = ax; tx.size.x = 698. - ax
		var q := QuadMesh.new(); q.size = Vector2(.1755, .0455); var m := Objets.matiere("vivant", {}).duplicate() as ShaderMaterial; m.shader = load("res://menu/etiquette.gdshader"); m.set_shader_parameter("papier", Textures.lire("papier")); m.set_shader_parameter("encre", v.get_texture()); m.set_shader_parameter("decale", fmod(i * .37, .04)); m.set_shader_parameter("lampe", lampe); m.set_shader_parameter("force", force); var e := Objets.piece(q, m); e.position = Vector3(-.031, y, .0063); add_child(e); _et.append(m)
		var b := Node3D.new(); b.position = Vector3(.098, y, .006); b.rotation.x = PI / 2; add_child(b); _bt.append(b)
		if d.has("valeurs"):
			b.add_child(Objets.piece(Objets.tourner(Objets.V([[.0195, 0], [.0190, .004], [.0165, .0045], [.0160, .015], [.0148, .0170], [.0148, .0170], [0, .0172]]), 40), Objets.matiere("vivant", {"teinte": Color("241610"), "rug": .24}))); var r := BoxMesh.new(); r.size = Vector3(.0016, .0012, .0125); var re := Objets.piece(r, Objets.matiere("vivant", {"teinte": Color("efe2c2"), "rug": .5, "emission": .1})); re.position = Vector3(0, .0172, -.0072); b.add_child(re)
			for k in 18: var c := BoxMesh.new(); c.size = Vector3(.0022, .0095, .0022); var s := Objets.piece(c, Objets.matiere("vivant", {"teinte": Color("1a100b"), "rug": .3})); var w := TAU * k / 18.; s.position = Vector3(sin(w) * .0162, .0098, cos(w) * .0162); s.rotation.y = w; b.add_child(s)
		else:
			b.add_child(Objets.piece(Objets.tourner(Objets.V([[.0200, 0], [.0200, .0022], [.0186, .0042], [.0150, .0046], [.0138, .0030]]), 44), Objets.matiere("vivant", {"teinte": Color("c9953f"), "rug": .22, "metal": 1.}))); var p := Objets.piece(Objets.tourner(Objets.V([[.0134, -.003], [.0134, .0050], [.0128, .0066], [.0108, .0078], [.006, .0082], [0, .0083]]), 40), Objets.matiere("vivant", {"teinte": Color("ece3cf"), "rug": .12})); p.name = "poussoir"; b.add_child(p)
		_ecrire(i)

func _ecrire(i: int) -> void:
	var d: Dictionary = lignes[i]; _val[i].text = d.valeurs[d.i] if d.has("valeurs") else (d.saisie if d.saisie != "" or d.get("edite", false) else d.get("vide", "")) + ("|" if d.get("edite", false) else "") if d.has("saisie") else d.texte
	if d.has("valeurs"): _tv[i] = -(float(d.i) - (d.valeurs.size() - 1) * .5) * minf(.55, 4.6 / maxf(d.valeurs.size() - 1, 1))
	var l := _val[i]; var f: Font = l.get_theme_font("font"); if not d.has("_t"): d._t = l.get_theme_font_size("font_size")
	var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, d._t).x; l.add_theme_font_size_override("font_size", int(d._t * minf(1., (l.size.x - 24.) / maxf(w, 1.))))
	_vp[i].render_target_update_mode = SubViewport.UPDATE_ONCE
func mettre(i: int, k: int) -> void: lignes[i].i = clampi(k, 0, lignes[i].valeurs.size() - 1); _ecrire(i)
func saisir(i: int, t: String, edite := true) -> void: lignes[i].saisie = t; lignes[i].edite = edite; _ecrire(i)
func texte(i: int, t: String) -> void: lignes[i].texte = t; _ecrire(i)

func activer(i: int, sens := 1) -> void:
	if i < 0 or i >= lignes.size(): return
	var d: Dictionary = lignes[i]; _enf[i] = 1.
	if d.has("valeurs"): d.i = posmod(d.i + sens, d.valeurs.size()); _ecrire(i)
	choisi.emit(i, sens)

func sous(cam: Camera3D, souris: Vector2) -> int:   # quelle ligne est sous le curseur
	var o := cam.project_ray_origin(souris); var r := cam.project_ray_normal(souris); var t := global_transform.affine_inverse(); o = t * o; r = t.basis * r
	if absf(r.z) < 1e-4: return -1
	var p := o - r * ((o.z - .006) / r.z); var y := haut * .5 - HT - p.y; return int(y / RO) if absf(p.x) < W * .5 and y > 0. and y < RO * lignes.size() else -1

func ambiance(a: float) -> void: for m: ShaderMaterial in _et + [((get_child(0).get_node("face") as MeshInstance3D).material_override as ShaderMaterial)]: m.set_shader_parameter("ambiance", a)
func eclairer(q: Vector3) -> void: lampe = q; for m: ShaderMaterial in _et + [((get_child(0).get_node("face") as MeshInstance3D).material_override as ShaderMaterial)]: m.set_shader_parameter("lampe", q)

func _process(dt: float) -> void:
	for i in lignes.size():
		_al[i] = lerpf(_al[i], 1. if i == survol else 0., 1. - exp(-dt * 14.)); _enf[i] = maxf(_enf[i] - dt * 4.5, 0.); _et[i].set_shader_parameter("allume", _al[i] * (1. if _enf[i] <= 0. else .55 + .45 * signf(sin(_enf[i] * 34.)))); var b := _bt[i]
		if b.has_node("poussoir"): b.get_node("poussoir").position.y = -.0042 * smoothstep(0., .5, _enf[i])
		else: _tour[i] = lerpf(_tour[i], _tv[i], 1. - exp(-dt * 16.)); b.basis = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, _tour[i])
