class_name Mains extends Node
## Ce qu'un personnage tient : verre dans la main droite, cigarette ou cigare dans la gauche.
var q: Marcheur; var p: Perso; var verre: Node3D = null; var fume: Node3D = null; var niveau := 1.0; var t_boire := -1.0; var t_fume := -1.0; var fumee: Fumee; var cigare := false; var _f := 0.0; var auto := false; var _auto_b := 4.0; var _auto_f := 2.5; var braise: ShaderMaterial; var reste := 1.0; var mojito := false; var ivresse := 0.0
signal gorgee(ou: Vector3)
func _init(m: Marcheur, f: Fumee) -> void: q = m; p = m.p; fumee = f; process_priority = -1
func _tenir(o: Node3D, c: String, pos: Vector3, y: Vector3) -> void: var a := BoneAttachment3D.new(); p.sk.add_child(a); a.bone_name = "main" + c; a.add_child(o); o.scale = Vector3.ONE / p.ech; o.position = pos; o.quaternion = Quaternion(Vector3.UP, y.normalized())
func _prise(c: String, fin: bool) -> Vector3: var r := p.main_repos(c); return (p.R[p.N["doigts" + c]] - p.R[p.N["main" + c]]) + (r[0] as Vector3) * .03 + (r[2] as Vector3) * .014 if fin else p.creux(c) + (r[2] as Vector3) * (.035 / p.ech + .03)
func servir(cocktail := false) -> void:
	if verre != null: verre.get_parent().queue_free()
	mojito = cocktail; verre = Objets.mojito() if cocktail else Objets.biere(); niveau = 1.; _tenir(verre, "D", _prise("D", false), p.main_repos("D")[1]); _niveau(); Son.bruit("glacon" if cocktail else "verse", q.global_position + Vector3.UP, .7 if q.is_inside_tree() and not auto else 0.)
func poser() -> void:
	if verre != null: verre.get_parent().queue_free(); verre = null; p.buts.D = null; Son.bruit("verre_pose", q.global_position + Vector3.UP * .8, 0. if auto else .5)
func allumer(gros := false) -> void:
	if fume != null: fume.get_parent().queue_free(); fume = null; p.buts.G = null; return
	cigare = gros; fume = Objets.cigare() if gros else Objets.cigarette(); _tenir(fume, "G", _prise("G", true), -(p.main_repos("G")[2] as Vector3)); var b: MeshInstance3D = fume.get_node("braise"); braise = b.material_override.duplicate(); b.material_override = braise; t_fume = 0.; Son.bruit("briquet", q.global_position + Vector3.UP, 0. if auto else .8)
func boire() -> void:
	if verre != null and t_boire < 0. and niveau > .05: t_boire = 0.; await q.get_tree().create_timer(.75).timeout; Son.bruit("gorgee", p.levres(), .35 if auto else .7); ivresse = minf(ivresse + .055, 1.); if not auto and randf() < .10: await q.get_tree().create_timer(2.6).timeout; Son.bruit("rot", p.levres(), .7)
func trinquer_seul() -> void:   # un gobelet a boire : il arrive dans la main et descend
	if verre == null: servir()
	boire()
func tirer() -> void:
	if fume != null and t_fume < 0.: t_fume = 0.; await q.get_tree().create_timer(2.).timeout; Son.bruit("souffle", p.levres(), .3 if auto else .6)
func _niveau() -> void:
	var h := maxf(niveau, .02); (verre.get_node("liquide") as Node3D).scale = Vector3(lerpf(.80, 1., h), h, lerpf(.80, 1., h)); var m: Node3D = verre.get_node_or_null("mousse"); if m == null: return
	m.position.y = -.0565 + .108 * h; m.scale = Vector3(lerpf(.80, 1., h), 1. if niveau > .05 else .1, lerpf(.80, 1., h))

func _process(dt: float) -> void:
	ivresse = maxf(ivresse - dt * .006, 0.)
	if p.chute != null: p.buts = {"G": null, "D": null}; return
	var b := p.global_basis.orthonormalized(); var av := b.z; var ga := b.x; var po := p.os_monde("poitrine"); var L := (p.la + p.lb) * p.ech; var ventre := float(p.modele.infos.mesures.v[0]) * p.ech
	if auto:
		_auto_b -= dt; _auto_f -= dt
		if _auto_b < 0. and t_fume < 0.: _auto_b = randf_range(6, 13); boire(); if niveau < .1 and verre != null: niveau = 1.; _niveau()
		if _auto_f < 0. and t_boire < 0.: _auto_f = randf_range(6, 12); tirer()
	if verre != null:
		var u := 0.
		if t_boire >= 0.:
			t_boire += dt; u = smoothstep(0., .55, t_boire) * (1. - smoothstep(1.7, 2.3, t_boire))
			if t_boire > .6 and t_boire < 1.7: niveau = maxf(niveau - dt * .17, 0.); _niveau()
			if t_boire > 2.3: t_boire = -1.; gorgee.emit(p.levres())
		var pen := lerpf(.55, 1.35, 1. - niveau) * smoothstep(.45, .95, t_boire) if t_boire >= 0. else 0.; pen *= u; var axe := (Vector3.UP * cos(pen) - p.devant() * sin(pen)).normalized(); var repos := po.origin - ga * (ventre * .62 + .03) + av * (ventre * .72 + L * .42) + Vector3(0, -.05 * p.ech + sin(p.temps * 1.5) * .004, 0); var bouche := p.levres() + p.devant() * .022 - axe * .083
		var ou := repos.lerp(bouche, u) + av * sin(PI * u) * .05; var pl := (ga * .75 + av * .65).normalized(); p.viser_objet("D", ou, (pl - axe * pl.dot(axe)).normalized(), axe, _prise("D", false), .72)
	if fume != null:
		var u := 0.
		if t_fume >= 0.:
			t_fume += dt; u = smoothstep(0., .6, t_fume) * (1. - smoothstep(1.5, 2.15, t_fume))
			if t_fume > 2. and t_fume < 3.1 and randf() < dt * 34.: fumee.souffler(p.levres() + p.devant() * .02, p.devant() * randf_range(.7, 1.05) + Vector3(randf() - .5, randf() - .3, randf() - .5) * .16, .022, randf_range(1.8, 3.), .34)
			if t_fume > 3.2: t_fume = -1.
		var tire := smoothstep(.6, .8, t_fume) * (1. - smoothstep(1.35, 1.6, t_fume)) if t_fume >= 0. else 0.; braise.set_shader_parameter("emission", (1.2 + 7. * tire + .4 * sin(p.temps * 9.)) if not cigare else .15 + 2.6 * tire)
		if cigare: braise.set_shader_parameter("teinte", Color("d8d0c6").lerp(Color("ff5a1e"), tire))
		var long := .055 if cigare else .040; var axe := (p.devant() * .95 + ga * .12 - Vector3.UP * .10).normalized(); var rax := (Vector3.UP * .55 + av * .45 + ga * .5).normalized(); var ax := rax.slerp(axe, u); var repos := po.origin + ga * (ventre * .62 + L * .20) + av * (ventre * .55 + L * .34) + Vector3(0, -.02 * p.ech, 0); var ou := repos.lerp(p.levres() + axe * (long - .006), u) + av * sin(PI * u) * .04
		var doigts := (Vector3.UP * lerpf(.35, .75, u) - ga * lerpf(.25, .62, u) + av * lerpf(.6, .05, u)); doigts = (doigts - ax * doigts.dot(ax)).normalized(); p.viser_objet("G", ou, doigts, p.pouce_pour("G", doigts, -ax), _prise("G", true), .30)
		_f -= dt
		if _f < 0.: _f = .085; fumee.souffler(fume.global_transform * Vector3(0, .061 if cigare else .043, 0), Vector3(randf() - .5, 1.2, randf() - .5) * .10 + p.vitesse * .3, .0045 if not cigare else .008, randf_range(1.6, 2.6), .30)
