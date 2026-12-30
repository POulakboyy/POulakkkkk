class_name Mains extends Node
## Ce qu'un personnage tient : verre dans la main droite, cigarette ou cigare dans la gauche.
var q: Marcheur; var p: Perso; var verre: Node3D = null; var fume: Node3D = null; var niveau := 1.0; var t_boire := -1.0; var t_fume := -1.0; var fumee: Fumee; var cigare := false; var _f := 0.0; var auto := false; var _auto_b := 4.0; var _auto_f := 2.5; var braise: ShaderMaterial; var reste := 1.0; var bois := {}; var _jet: MeshInstance3D = null; var _brule := 0.; var ivresse := 0.0
signal gorgee(ou: Vector3)
var arme: Node3D = null; var arme_i := -1; var genre := ""; var oeuf := false; var buts_oeuf := false; var lance := -1.; var _vise := 0.0; var _pa := Vector3.ZERO
func _init(m: Marcheur, f: Fumee) -> void: q = m; p = m.p; fumee = f; process_priority = -1
func _tenir(o: Node3D, c: String, pos: Vector3, y: Vector3) -> void: var a := BoneAttachment3D.new(); p.sk.add_child(a); a.bone_name = "main" + c; a.add_child(o); o.scale = Vector3.ONE / p.ech; o.position = pos; o.quaternion = Quaternion(Vector3.UP, y.normalized())
func _prise(c: String, fin: bool) -> Vector3: var r := p.main_repos(c); var m := float(p.modele.infos.mesures.m); return (r[0] as Vector3) * .112 * m + (r[1] as Vector3) * .014 * m - (r[2] as Vector3) * (.022 if cigare else .010) / p.ech if fin else p.creux(c) + (r[2] as Vector3) * (.035 / p.ech + .03)
func armer(g: String, i: int) -> void:
	desarmer(); genre = g; arme_i = i; arme = Armes.batte() if g == "batte" else Armes.revolver(); var r := p.main_repos("D"); var y: Vector3 = r[1] if g == "batte" else r[0]; var z: Vector3 = r[2] if g == "batte" else r[1]; z = (z - y * z.dot(y)).normalized(); var B := Basis(y.cross(z), y, z); _pa = p.creux("D") + (r[2] as Vector3) * (.030 / p.ech) - (Vector3.ZERO if g == "batte" else B * Vector3(0, -.026, -.050) / p.ech)
	var a := BoneAttachment3D.new(); p.sk.add_child(a); a.bone_name = "mainD"; a.add_child(arme); arme.transform = Transform3D(B.scaled(Vector3.ONE / p.ech), _pa); p.tenu.D = true
func desarmer() -> void:
	if arme != null: arme.get_parent().queue_free(); arme = null; p.buts.D = null; p.tenu.D = false
	arme_i = -1; genre = ""
func casser() -> void: if verre != null: Son.bruit("casse", q.global_position + Vector3.UP * .5, .8); verre.get_parent().queue_free(); verre = null; p.buts.D = null; p.tenu.D = false; t_boire = -1.
func _armes(dt: float, av: Vector3, ga: Vector3, po: Vector3, L: float) -> void:
	var la_ := float(p.modele.infos.mesures.p[0]) * p.ech; var H := Vector3.UP; var plus := {"src": 70, "vite": 5.}; var g := p._g
	if genre == "batte":
		var ou := po - ga * (la_ + L * .26) + av * (L * .40) - H * L * .42; var axe := (H * .92 - av * .10 - ga * .34).normalized(); var dg := (av * .8 + ga * .5)
		if p.geste == 20:   # l'elan derriere l'epaule, puis tout le poids passe devant
			var e := smoothstep(0., .20, g); var k := smoothstep(.20, .34, g); var a := lerpf(-1.9 * e, 1.75, k); axe = (av * cos(a) + ga * sin(a) + H * lerpf(.55, .02, k)).normalized(); var am := a * .55; ou = po + (av * cos(am) + ga * sin(am)) * L * .62 - H * L * lerpf(-.12, .06, k); dg = av.rotated(H, -PI * .5 + a * .0).lerp(ga, .8); dg = (ga * cos(a) - av * sin(a)); plus = {"src": 71, "vite": 16.}
			if fume == null: var bas := ou - axe * .085; p._main("G", bas - dg.normalized() * .02, -dg, axe.cross(dg), 1.2, {"src": 71, "vite": 16., "pouce": axe})
		p.viser_objet("D", ou, (dg - axe * dg.dot(axe)).normalized(), axe, _pa, 1.15); p.buts.D.merge(plus); return
	_vise = 1.5 if p.geste == 21 else maxf(_vise - dt, 0.); var v := ((p.regard as Vector3) - po).normalized() if p.regard != null else av; if v.dot(av) < .2: v = av
	var k2 := smoothstep(0., .35, _vise); var rec := exp(-g * 9.) if p.geste == 21 else 0.; var bas2 := (av * .45 - H * .85 + ga * .12).normalized(); var dir := bas2.slerp(v, k2) if bas2.dot(v) > -.99 else v; dir = (dir + H * rec * .75).normalized(); var haut := (H + av * .35).normalized() if k2 < .5 else H; haut = (haut - dir * haut.dot(dir)).normalized()
	p.viser_objet("D", (po - ga * (la_ + .02) - H * L * .52 + av * L * .24).lerp(po - ga * la_ * .45 + v * L * (.90 - .16 * rec) + H * (.05 + .10 * rec), k2), dir, haut, _pa, 1.05); p.buts.D.merge({"src": 72, "vite": 10.})
func servir(x: Variant = false) -> void:   # une boisson, ou vrai pour un mojito, faux pour une biere
	if verre != null: verre.get_parent().queue_free()
	bois = x if x is Dictionary else Boisson.recette(0) if x else Boisson.biere(); verre = Objets.cocktail(bois); niveau = 1.; _tenir(verre, "D", _prise("D", false), p.main_repos("D")[1]); _niveau(); Son.bruit("glacon" if bois.g > 0 else "verse", q.global_position + Vector3.UP, .7 if q.is_inside_tree() and not auto else 0.)
func poser() -> void:
	t_boire = -1.
	if verre != null: verre.get_parent().queue_free(); verre = null; p.buts.D = null; p.tenu.D = false; Son.bruit("verre_pose", q.global_position + Vector3.UP * .8, 0. if auto else .5)
func allumer(gros := false) -> void:
	if fume != null: fume.get_parent().queue_free(); fume = null; p.buts.G = null; p.tenu.G = false; return
	cigare = gros; fume = Objets.cigare() if gros else Objets.cigarette(); _tenir(fume, "G", _prise("G", true), -(p.main_repos("G")[2] as Vector3)); var b: MeshInstance3D = fume.get_node("braise"); braise = b.material_override.duplicate(); b.material_override = braise; t_fume = 0.; Son.bruit("briquet", q.global_position + Vector3.UP, 0. if auto else .8)
func boire() -> void:
	if verre != null and t_boire < 0. and niveau > .05: t_boire = 0.; await q.get_tree().create_timer(.75).timeout; Son.bruit("croque" if int(bois.get("r", 0)) == Friterie.FRITES else "gorgee", p.levres(), .35 if auto else .7); _effet(); if not auto and randf() < .10: await q.get_tree().create_timer(2.6).timeout; Son.bruit("rot", p.levres(), .7)
func trinquer_seul() -> void:   # un gobelet a boire : il arrive dans la main et descend
	if verre == null: servir()
	boire()
func _effet() -> void:   # l'alcool monte, le piquant met le feu
	ivresse = clampf(ivresse + (.095 * float(bois.get("a", .55)) if int(bois.get("r", 0)) != Friterie.FRITES else -.12), 0., 1.); if bois.get("p", false): _brule = 2.1; p.gesticuler(4); Son.bruit("allumette", p.levres(), 1.); Son.bruit("stupeur", p.levres(), .5)
func _cracher(dt: float) -> void:
	if _brule <= 0.: if _jet != null: _jet.queue_free(); _jet = null
	if _brule <= 0.: return
	if _jet == null: var m := ShaderMaterial.new(); m.shader = load("res://objets/flamme.gdshader"); _jet = Objets.piece(Objets.tourner(Objets.V([[.03, 0], [.09, .18], [.17, .5], [.19, .72], [.12, .92], [0, 1.]]), 20), m); _jet.top_level = true; _jet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_jet)
	_brule -= dt; var f := smoothstep(0., .35, _brule) * smoothstep(2.1, 1.85, _brule); var a := (p.devant() + Vector3(0, .16, 0)).normalized(); var l := .95 * (.25 + .75 * f); var x := a.cross(Vector3.UP).normalized(); _jet.global_transform = Transform3D(Basis(x * l * .8, a * l, x.cross(a) * l * .8), p.levres() + p.devant() * .015); (_jet.material_override as ShaderMaterial).set_shader_parameter("force", f)
	if randf() < dt * 16.: fumee.souffler(p.levres() + a * l * .9, a * .8 + Vector3(randf() - .5, .9, randf() - .5) * .4, .05, randf_range(1.2, 2.2), .45)
func tirer() -> void:
	if fume != null and t_fume < 0.: t_fume = 0.; await q.get_tree().create_timer(2.).timeout; Son.bruit("souffle", p.levres(), .3 if auto else .6)
func _niveau() -> void: Objets.remplir(verre, niveau)

func _process(dt: float) -> void:
	ivresse = maxf(ivresse - dt * .006, 0.); _cracher(dt)
	if p.chute != null: p.buts = {"G": null, "D": null}; p.tenu.G = false; p.tenu.D = false; return
	p.tenu.D = verre != null or arme != null or oeuf; p.tenu.G = fume != null; p.leve_tenu.G = Vector3(1, 1, 0) if fume != null else Vector3.ZERO
	var b := p.global_basis.orthonormalized(); var av := b.z; var ga := b.x; var po := p.os_monde("poitrine"); var L := (p.la + p.lb) * p.ech; var ventre := float(p.modele.infos.mesures.v[0]) * p.ech
	if auto:
		_auto_b -= dt; _auto_f -= dt
		if _auto_b < 0. and t_fume < 0.: _auto_b = randf_range(6, 13); boire(); if niveau < .1 and verre != null: niveau = 1.; _niveau()
		if _auto_f < 0. and t_boire < 0.: _auto_f = randf_range(6, 12); tirer()
	if arme != null: _armes(dt, av, ga, po.origin, L)
	elif oeuf and verre == null:   # pret a partir, a hauteur d'epaule ; le bras recule puis claque
		var u := 0.; if lance >= 0.: lance += dt * 2.6; u = lance; if lance > 1.: lance = -1.; u = 0.
		var pret := po.origin - ga * (ventre * .70 + L * .16) + av * (ventre * .35 + L * .34) + Vector3(0, L * .10, 0); var loin := po.origin - ga * (ventre * .45) + av * (ventre * .7 + L * .72) + Vector3(0, L * .22, 0); var ou := pret.lerp(loin, smoothstep(0., .16, u) * (1. - smoothstep(.30, 1., u))); var y := (Vector3.UP * .9 + av * .25).normalized(); var pl := (ga * .8 + av * .5).normalized(); p.viser_objet("D", ou, (pl - y * pl.dot(y)).normalized(), y, _prise("D", false), .62)
	elif buts_oeuf: p.buts.D = null
	buts_oeuf = oeuf
	if arme == null and verre != null:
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
		var long := .074 if cigare else .050; var axe := (p.devant() * .95 + ga * .12 - Vector3.UP * .10).normalized(); var rax := (Vector3.UP * .55 + av * .45 + ga * .5).normalized(); var ax := rax.slerp(axe, u); var repos := po.origin + ga * (ventre * .62 + L * .20) + av * (ventre * .55 + L * .34) + Vector3(0, -.02 * p.ech, 0); var ou := repos.lerp(p.levres() + axe * (long - .006), u) + av * sin(PI * u) * .04
		var doigts := (Vector3.UP * lerpf(.35, .75, u) - ga * lerpf(.25, .62, u) + av * lerpf(.6, .05, u)); doigts = (doigts - ax * doigts.dot(ax)).normalized(); p.viser_objet("G", ou, doigts, p.pouce_pour("G", doigts, -ax), _prise("G", true), 1.25); p.buts.G.merge({"src": 80, "vite": 7.})
		_f -= dt
		if _f < 0.: _f = .085; fumee.souffler(fume.global_transform * Vector3(0, .080 if cigare else .056, 0), Vector3(randf() - .5, 1.2, randf() - .5) * .10 + p.vitesse * .3, .0045 if not cigare else .008, randf_range(1.6, 2.6), .30)
