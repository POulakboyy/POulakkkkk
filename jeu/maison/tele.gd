class_name Tele extends Stand
## L'ecran du salon : une toile qui se deroule du plafond, un projecteur, et la video d'un lien. Chaque PC va la chercher lui-meme sur son site ; l'hote ne garde que l'adresse, l'instant et la pause, pour que tout le monde voie la meme image au meme moment.
const OU := Vector3(2.43, 3.10, -2.3); const TABLE := Vector3(4.92, .475, -2.02); const DIM := Vector2(3.2, 1.8); const LENTILLE := Vector3(6.44, 2.99, -2.3); const ACCUEIL := "https://www.youtube.com/"; const TOURNE := PI / 2
var nav := Navigateur.new(); var toile: MeshInstance3D; var _mat: ShaderMaterial; var _faisceau: MeshInstance3D; var _tapis: MeshInstance3D; var _barre: Node3D; var _voyant: ShaderMaterial; var _der := 0.; var _uv := Vector2(.5, .55); var _clic := 0.; var _appuie := false
var _mis := ""; var _t := 0.; var _tson := 0.; var _tsaut := 0.; var _dit := {}; var _loin := 0.; var _coul := Color.BLACK; var _tcoul := 0.; var _allume := 0.; var _pub := false; var _dite := ""; var _tdit := 0.
static var saisie := false   # le clavier ecrit dans la page : aucune touche du jeu ne doit repondre
static var fort := 0.        # ce que l'ecran couvre de la musique, 0 a 1
func _init(j: Jeu) -> void: super(j, "Tele"); libre_service = true; e = {"l": [], "t": 0, "txt": "", "fini": false, "url": "", "de": 0, "pos": 0., "h": 0, "pause": false, "nom": ""}
func places_max() -> int: return 0
func ou() -> Vector3: return Vector3(4.9, .5, -2.3)
func patienter() -> void: pass
func _ready() -> void:
	add_child(nav); var pm := PlaneMesh.new(); pm.size = Vector2(DIM.x, DIM.y); pm.subdivide_width = 12; pm.subdivide_depth = 12; pm.orientation = PlaneMesh.FACE_Z
	_mat = ShaderMaterial.new(); _mat.shader = load("res://objets/ecran.gdshader"); _mat.set_shader_parameter("taille", DIM); toile = Objets.piece(pm, _mat); toile.position = OU; toile.rotation.y = TOURNE; toile.custom_aabb = AABB(Vector3(-1.7, -1.9, -.2), Vector3(3.4, 2., .4)); add_child(toile)
	var bois := Objets.matiere("vivant", {"teinte": Color("3a2418"), "rug": .45}); var laiton := Objets.matiere("vivant", {"teinte": Color("c9a04a"), "rug": .28, "metal": 1.}); var noir := Objets.matiere("vivant", {"teinte": Color("191716"), "rug": .55}); var creme := Objets.matiere("vivant", {"teinte": Color("d9c9a8"), "rug": .5})
	var tube := Objets.piece(Objets.tourner(Objets.V([[0, -1.72], [.055, -1.72], [.066, -1.71], [.07, -1.68], [.07, 1.68], [.066, 1.71], [.055, 1.72], [0, 1.72]]), 28), bois); tube.rotation.x = PI / 2; tube.position = OU + Vector3(0, .045, 0); add_child(tube)
	for s: float in [-1., 1.]: var b := Objets.piece(Objets.tourner(Objets.V([[.071, -.05], [.075, -.045], [.075, .045], [.071, .05]]), 28), laiton); b.rotation.x = PI / 2; b.position = OU + Vector3(0, .045, s * 1.52); add_child(b); var t := Objets.piece(Objets.tourner(Objets.V([[.012, 0], [.012, .30]]), 12), laiton); t.position = OU + Vector3(0, .10, s * 1.52); add_child(t)
	_barre = Node3D.new(); add_child(_barre); var ba := Objets.piece(Objets.tourner(Objets.V([[0, -1.63], [.017, -1.63], [.020, -1.62], [.020, 1.62], [.017, 1.63], [0, 1.63]]), 14), bois); ba.rotation.x = PI / 2; _barre.add_child(ba)
	var pr := Node3D.new(); pr.position = LENTILLE; add_child(pr); var bm := BoxMesh.new(); bm.size = Vector3(.34, .13, .30); var bo := Objets.piece(bm, creme); bo.position.x = .19; pr.add_child(bo); var bh := BoxMesh.new(); bh.size = Vector3(.30, .016, .26); var ch := Objets.piece(bh, noir); ch.position = Vector3(.19, .070, 0); pr.add_child(ch); var pied := Objets.piece(Objets.tourner(Objets.V([[.05, -.02], [.014, 0], [.014, .20], [.06, .21]]), 20), noir); pied.position = Vector3(.19, .07, 0); pr.add_child(pied)
	var le := Objets.piece(Objets.tourner(Objets.V([[0, .034], [.040, .034], [.040, .046], [.052, .048], [.054, .0], [.054, -.03]]), 28), noir); le.rotation.z = PI / 2; pr.add_child(le); _voyant = Objets.matiere("vivant", {"teinte": Color("fff3d8"), "emission": .0}).duplicate(); var ve := Objets.piece(Objets.tourner(Objets.V([[0, .040], [.030, .037], [.038, .034]]), 24), _voyant); ve.rotation.z = PI / 2; pr.add_child(ve)
	for i in 5: var gm := BoxMesh.new(); gm.size = Vector3(.006, .075, .004); var g := Objets.piece(gm, noir); g.position = Vector3(.10 + i * .022, -.005, .151); pr.add_child(g)
	_faisceau = Objets.piece(_cone(), ShaderMaterial.new()); (_faisceau.material_override as ShaderMaterial).shader = load("res://objets/faisceau.gdshader"); _faisceau.visible = false; add_child(_faisceau)
	var hm := PlaneMesh.new(); hm.size = Vector2(4.6, 4.2); var ms := StandardMaterial3D.new(); ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ms.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ms.disable_fog = true; var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1., .5); var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color.BLACK); gr.add_point(.45, Color(.34, .34, .34)); gt.gradient = gr; ms.albedo_texture = gt; ms.albedo_color = Color.BLACK; _tapis = Objets.piece(hm, ms); _tapis.position = Vector3(3.9, .034, -2.3); _tapis.visible = false; add_child(_tapis)
	var tl := Node3D.new(); tl.position = TABLE; tl.rotation.y = .7; add_child(tl); var tm := BoxMesh.new(); tm.size = Vector3(.046, .016, .155); var tc := Objets.piece(tm, noir); tc.position.y = .008; tl.add_child(tc)   # la telecommande, sur la table basse
	for i in 9: var bt := Objets.piece(Objets.tourner(Objets.V([[.0052, 0], [.0048, .0022], [0, .0024]]), 12), Objets.matiere("vivant", {"teinte": Color("c8402c") if i == 0 else Color("e8dcc0"), "rug": .5})); bt.position = Vector3((i % 3 - 1) * .0125, .016, -.055 + (i / 3) * .016); tl.add_child(bt)
static func _cone() -> ArrayMesh:   # de la lentille aux quatre coins de la toile
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var o := LENTILLE; var c: Array[Vector3] = []; for q: Vector2 in [Vector2(-.5, 0), Vector2(.5, 0), Vector2(.5, 1), Vector2(-.5, 1)]: c.append(OU + Vector3(.02, -q.y * DIM.y, -q.x * DIM.x))
	for i in 4:
		for x: Array in [[o, Vector2(.5, 0)], [c[i], Vector2(0, 1)], [c[(i + 1) % 4], Vector2(1, 1)]]: s.set_uv(x[1]); s.add_vertex(x[0])
	return s.commit()

# ------------------------------------------------------------------ l'hote tient l'adresse et l'instant
func traiter(id: int, a: String, v: Variant) -> void:
	match a:
		"mettre":
			var u := Navigateur.adresse(str(v)); if u == "": return
			e.url = u; e.de = id; e.pos = 0.; e.h = Reseau.horloge() + 1500; e.pause = false; e.nom = ""; envoyer()
		"etat":
			if id != e.de or e.url == "" or not v is Array or v.size() != 4 or not (v[0] is float or v[0] is int) or not is_finite(v[0]) or not v[1] is bool: return
			var u := Navigateur.adresse(str(v[2])); if u == "": return
			e.pos = clampf(v[0], 0., 86400.); e.h = Reseau.horloge(); e.pause = v[1]; e.url = u; e.nom = str(v[3]).left(80); envoyer()
		"pause": if e.url != "" and id != e.de: e.pos = instant(); e.h = Reseau.horloge(); e.pause = not e.pause; envoyer()
		"sauter": if e.url != "" and id != e.de and (v is float or v is int) and is_finite(v): e.pos = clampf(instant() + clampf(v, -60., 60.), 0., 86400.); e.h = Reseau.horloge(); envoyer()
		"main": if e.url != "": e.pos = instant(); e.h = Reseau.horloge(); e.de = id; envoyer()
		"eteindre": e.url = ""; e.de = 0; e.nom = ""; envoyer()
func instant() -> float: return maxf(float(e.pos) + (0. if e.pause else (Reseau.horloge() - int(e.h)) / 1000.), 0.)
func parti(id: int) -> void: if e.de == id and e.url != "": e.pos = instant(); e.h = Reseau.horloge(); e.de = Reseau.moi(); envoyer()   # l'hote reprend la telecommande d'un ami parti
var _vu := {"url": "", "de": 0, "pause": false, "pos": 0.}
func recu(_a: Dictionary) -> void:   # chez l'hote l'etat d'avant est deja change quand il arrive ici : on garde le notre
	var a := _vu; _vu = e.duplicate()
	if a.get("url", "") == "" and e.url != "": Son.bruit("tissu", OU, .8); Son.bruit("cran", LENTILLE, .7)
	elif a.get("url", "") != "" and e.url == "": Son.bruit("tissu", OU, .8); nav.fermer(); _mis = ""; if actif: quitter()
	if e.url != "" and a.get("de") != e.de and e.de != Reseau.moi() and jeu.joueur != null and jeu.joueur.global_position.distance_to(ou()) < 12.: Reseau.ici.dit.emit("%s choisit ce qu'on regarde." % Reseau.nom(e.de))
	if e.de == Reseau.moi() and a.get("de") == e.de and (a.pause != e.pause or absf(float(a.pos) - float(e.pos)) > 1.) and _dit.get("n", 0) == 0: _obeir()
	_dit.n = maxi(int(_dit.get("n", 0)) - 1, 0)
var _obeit := 0.   # le navigateur met un instant a suivre : tant qu'il n'a pas suivi, son ancien etat ne compte pas
func _obeir() -> void: _obeit = 2.; nav.lire(not e.pause); nav.placer(instant())   # un ami a mis en pause ou avance : celui qui tient la telecommande suit
func mettre(t: String) -> bool:
	var u := Navigateur.adresse(t); if u == "": Reseau.ici.dit.emit("Rien à regarder dans ce que tu as copié. Copie d'abord le lien d'une vidéo."); return false
	if Navigateur.trouver() == "": Reseau.ici.dit.emit("Il faut Edge, Chrome ou Brave sur ce PC pour l'écran du salon."); return false
	if e.url != "" and e.de == Reseau.moi() and nav.pret: _mis = u; nav.aller(u); _dit = {}
	demander("mettre", u); return true
func offres(q: Vector3) -> Array:
	var d := Vector2(q.x - TABLE.x, q.z - TABLE.z).length(); var j := jeu.joueur; var assis: bool = j.siege != null and q.x > 5.8 and q.z < -1. and q.z > -3.4; if d > 1.35 and not assis or Voyage.k > 0: return []
	var p := TABLE + Vector3(0, .24, 0); if e.url == "": return [d * .8, p, [["utiliser", "Allumer l'écran du salon", _allumer], ["choix2", "Envoyer un lien avec ton téléphone", func() -> void: jeu.radios[0].relier()]]]
	return [d * .8, p, [["utiliser", "Prendre la télécommande", ouvrir], ["choix2", "Lecture" if e.pause else "Pause", _pause], ["choix3", "Éteindre l'écran", demander.bind("eteindre")]]]
func _allumer() -> void:
	var c := Navigateur.adresse(DisplayServer.clipboard_get()) if DisplayServer.get_name() != "headless" else ""; if mettre(c if c != "" and _video(c) else ACCUEIL): ouvrir()
static func _video(u: String) -> bool: return ["youtube.com/watch", "youtu.be/", "youtube.com/live", "youtube.com/shorts", "twitch.tv/", "vimeo.com/", "dailymotion.com/", "dai.ly/", ".mp4", ".webm"].any(func(x: String) -> bool: return u.contains(x))
func _pause() -> void:
	if e.de == Reseau.moi():
		var v: Variant = nav.etat.get("v"); if v is Dictionary: nav.lire(v.p)
	else: demander("pause")
	Son.bruit("bouton", jeu.joueur.global_position + Vector3.UP, .4)
func _sauter(s: float) -> void:
	if e.de == Reseau.moi():
		var v: Variant = nav.etat.get("v"); if v is Dictionary: nav.placer(v.t + s)
	else: demander("sauter", s)
	Son.bruit("effleure", jeu.joueur.global_position + Vector3.UP, .5)

# ------------------------------------------------------------------ la telecommande en main : la souris est sur l'ecran
func ouvrir() -> void:
	prendre(); jeu.joueur.p.gesticuler(6); _uv = Vector2(.5, .55); Son.bruit("bouton", jeu.joueur.global_position + Vector3.UP, .5)
func quitter() -> void:
	saisie = false; if _appuie: nav.souris("mouseReleased", _uv, "left"); _appuie = false
	super()
func _input(ev: InputEvent) -> void:
	if not actif or not saisie or not ev is InputEventKey: return
	if ev.keycode == KEY_ESCAPE:
		if ev.pressed: nav.js("document.activeElement&&document.activeElement.blur()"); saisie = false; _tdit = .6
	elif ev.pressed: nav.touche(ev)
	get_viewport().set_input_as_handled()
func jouer(dt: float) -> void:
	var c := jeu.joueur.cam; var u := 1. - exp(-dt * 6.); var champ := 46.; var ratio := get_viewport().get_visible_rect().size.aspect(); var hv := maxf(DIM.y * 1.24, DIM.x * 1.06 / ratio); var but := OU + Vector3(hv * .5 / tan(deg_to_rad(champ * .5)), -DIM.y * .5 - .10, 0)
	c.global_position = c.global_position.lerp(but, u); c.global_basis = c.global_basis.slerp(Basis.looking_at(Vector3.LEFT), u).orthonormalized(); c.fov = lerpf(c.fov, champ, u)
	_clic = maxf(_clic - dt * 5., 0.); if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Manette.active:
		var m: Variant = jeu.souris * .00062 * (.4 + Reglages.d.souris * .12); if m != Vector2.ZERO: _uv = (_uv + Vector2(m.x, m.y * 1.7778)).clamp(Vector2.ZERO, Vector2(.998, .998)); if nav.pret: _tmv += dt; if _tmv > .03: _tmv = 0.; nav.souris("mouseMoved", _uv, "left" if _appuie else "none")
	if saisie: return
	if Input.is_action_just_pressed("agir"): _appuie = true; _clic = 1.; nav.souris("mouseMoved", _uv); nav.souris("mousePressed", _uv, "left"); if e.de != Reseau.moi(): Reseau.ici.dit.emit("%s tient la télécommande. Prends-la pour changer de vidéo pour tout le monde." % Reseau.nom(e.de))
	if _appuie and not Input.is_action_pressed("agir"): _appuie = false; nav.souris("mouseReleased", _uv, "left")
	var r := int(Input.is_action_just_pressed("zoom_moins")) - int(Input.is_action_just_pressed("zoom_plus")); if r != 0: nav.souris("mouseWheel", _uv, "none", r * 140.)
	var av := Input.get_axis("avancer", "reculer"); if absf(av) > .3: _troul += dt; if _troul > .03: _troul = 0.; nav.souris("mouseWheel", _uv, "none", av * 34.)
	if Input.is_action_just_pressed("gauche"): _sauter(-10.)
	if Input.is_action_just_pressed("droite"): _sauter(10.)
	if Input.is_action_just_pressed("choix2"): _pause()
	elif Input.is_action_just_pressed("choix3"): nav.plein(not bool(nav.etat.get("p", true)))
	elif Input.is_action_just_pressed("utiliser"):
		if e.de != Reseau.moi(): demander("main")
		else: mettre(DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else "")
	elif Input.is_action_just_pressed("ranger"): demander("eteindre")
	elif Input.is_action_just_pressed("tomber"): quitter()
var _tmv := 0.; var _troul := 0.
func panneau() -> Dictionary:
	if not actif: return {}
	if saisie: return {"lignes": [], "txt": "", "bas": "", "touches": [["Échap", "Finir d'écrire"]], "sortir": "Reposer"}
	var t := [[Jeu.touche("agir"), "Cliquer"], [Jeu.paire("gauche", "droite"), "10 secondes"], [Jeu.touche("choix2"), "Lecture" if e.pause else "Pause"], [Jeu.touche("choix3"), "Voir la page" if nav.etat.get("p", true) else "Vidéo en grand"], [Jeu.touche("utiliser"), "Mettre le lien copié" if e.de == Reseau.moi() else "Prendre la main"], [Jeu.touche("ranger"), "Éteindre"]]
	return {"lignes": [], "txt": "", "bas": "", "touches": t, "sortir": "Reposer"}

# ------------------------------------------------------------------ tout le temps : la toile, l'image, le son, l'accord avec les autres
func veut_voir() -> bool: return e.url != "" and Voyage.k == 0 and Reglages.d.tele and (not Reglages.d.direct or e.de == Reseau.moi())
func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var d := cam.global_position.distance_to(OU + Vector3(0, -.9, 0)); _loin = 0. if d < 45. else _loin + dt
	if veut_voir() and d < 40.:
		if nav._fil == null and nav.erreur == "" or _mis == "" and nav.erreur == "": _mis = e.url; nav.ouvrir(e.url); _dit = {}
	elif nav._fil != null and (not veut_voir() or _loin > 12.): nav.fermer(); _mis = ""
	if nav.erreur != "" and _dite != nav.erreur: _dite = nav.erreur; Reseau.ici.dit.emit(nav.erreur)
	if e.url == "": nav.erreur = ""; _dite = ""
	var bas := 1. if e.url != "" and Voyage.k == 0 else 0.; if _der != bas: _der = move_toward(_der, bas, dt * .62); var y := _der * _der * (3. - 2. * _der); _mat.set_shader_parameter("deroule", y); _barre.position = OU + Vector3(0, -DIM.y * y - .012, 0)
	toile.visible = _der > .002; var im: bool = nav.texture != null and nav.images > 0 and _der > .95; _allume = move_toward(_allume, 1. if e.url != "" and _der > .95 else 0., dt * 2.2)
	_mat.set_shader_parameter("allume", _allume * (1. if im else .5)); _mat.set_shader_parameter("neige", 0. if im else 1.); _mat.set_shader_parameter("curseur", _uv if actif and not saisie else Vector2(-1, -1)); _mat.set_shader_parameter("clic", _clic); _mat.set_shader_parameter("salle", .30 - (.24 if actif else .17) * _allume); if im: _mat.set_shader_parameter("image", nav.texture)
	var vu: bool = _der > .5 and (cam.is_position_in_frustum(OU + Vector3(0, -.9, 0)) or cam.is_position_in_frustum(OU + Vector3(0, -.9, -1.5)) or cam.is_position_in_frustum(OU + Vector3(0, -.9, 1.5))) and d < 26.; if vu != nav.regarde: nav._m.lock(); nav.regarde = vu; nav._m.unlock()
	_tcoul -= dt; if im and vu and _tcoul < 0.: _tcoul = .12; _coul = nav.moyenne
	var k := _allume; var l := _coul.srgb_to_linear() if im else Color(.05, .055, .07); _faisceau.visible = k > .01; _tapis.visible = k > .01; if k > .01: var fm: ShaderMaterial = _faisceau.material_override; fm.set_shader_parameter("teinte", Vector3(l.r, l.g, l.b) * .8 + Vector3.ONE * .12 * l.get_luminance() + Vector3.ONE * .03); fm.set_shader_parameter("force", k); (_tapis.material_override as StandardMaterial3D).albedo_color = Color(_coul.r, _coul.g, _coul.b) * .20 * k if im else Color.BLACK
	_voyant.set_shader_parameter("emission", 5. * k); _tdit = maxf(_tdit - dt, 0.); saisie = actif and _tdit <= 0. and bool(nav.etat.get("e", false)) and nav.pret
	_sonner(dt, cam); _accorder(dt)
func _sonner(dt: float, cam: Camera3D) -> void:
	_tson -= dt; if _tson > 0.: return
	_tson = .12; var v: Variant = nav.etat.get("v"); var joue: bool = v is Dictionary and not v.p; if not nav.pret: fort = 0.; return
	var o := OU + Vector3(0, -1., 0); var r := cam.global_basis.orthonormalized().inverse() * (o - cam.global_position); var d := r.length(); var g := pow(minf(3.6 / maxf(d, .1), 1.), 1.15) * smoothstep(34., 24., d); fort = g if joue else 0.
	var vol: float = pow(Reglages.d.musique / 10., 1.5) * 1.5 * (Reglages.d.son / 10.); nav.son(clampf(g * vol, 0., 1.), clampf(r.x / maxf(d, 1.), -1., 1.) * .75, 20000. if d < 7. else maxf(20000. * exp(-(d - 7.) * .16), 900.))
func _accorder(dt: float) -> void:
	_t -= dt; _tsaut -= dt; _obeit -= dt; if _t > 0. or not nav.pret or e.url == "": return
	_t = .3; var v: Variant = nav.etat.get("v"); var u := Navigateur.adresse(str(nav.etat.get("u", ""))); if int(nav.etat.get("ms", 0)) == int(_dit.get("ms", -1)): return   # rien de neuf du navigateur
	_dit.ms = nav.etat.get("ms", 0)
	if e.de == Reseau.moi():   # je tiens la telecommande : je dis ou j'en suis, et seulement quand ca change
		if u == "": return
		if _obeit > 0. and v is Dictionary and (bool(v.p) != bool(e.pause) or absf(v.t - instant()) > .8): return
		_obeit = 0.; var pub: bool = v is Dictionary and v.b; if pub: _pub = true; return
		if v is Dictionary and _pub: _pub = false; if instant() > 5. and u == e.url: nav.placer(instant()); return   # apres une publicite, je rejoins les autres
		var p: bool = v.p if v is Dictionary else true; var t: float = v.t if v is Dictionary else 0.; var n := str(nav.etat.get("n", "")); if v is Dictionary and v.a and not v.p: return   # ca charge
		if u != e.url or p != e.pause or absf(t - instant()) > 1. or n != e.nom: _mis = u; _dit.n = int(_dit.get("n", 0)) + 1; demander("etat", [t, p, u, n])
		return
	if e.url != _mis: _mis = e.url; nav.aller(e.url); _tsaut = 3.; return
	if not v is Dictionary or v.b: return
	if bool(v.p) != bool(e.pause) and not v.f: nav.lire(not e.pause)
	if v.d > 0. and not v.a and absf(v.t - instant()) > (1.2 if not e.pause else .4) and _tsaut < 0. and instant() < v.d: _tsaut = 3.; nav.placer(instant() + (0. if e.pause else .12))
