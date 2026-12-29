class_name Voyage extends Node3D
## Aller d'une maison a l'autre. Il n'y a qu'une villa, a l'origine : quand on approche d'une autre maison de la carte, c'est tout le reste qui glisse, et la villa devient la sienne. Sur le reseau, tout circule en coordonnees de la carte (celles du quartier de l'hote).
const BORD := 4000.; const PRES := 170.; const LOIN := 230.; const CACHER := 340.; const LOT := Rect2(-11.4, -17.6, 29., 31.2); const ORDRE := [6, 3, 7, 4, 2, 1, 5]   # les maisons donnees d'abord sont les plus proches
static var r := Vector3.ZERO; static var k := 0   # ce point de la carte est a l'origine ; 0 : chez l'hote, sinon la maison de ce numero
var jeu: Jeu; var monde: Monde; var maisons: Array = []; var _loin := {}; var _lot: Node3D; var _reel := true; var _fixes: Array[Node3D] = []; var _murs: Array[GeometryInstance3D] = []; var _mouille := 0.; var solides: StaticBody3D
static func carte(p: Vector3) -> Vector3: return p + r
static func ici(p: Vector3) -> Vector3: return p - r
static func carte_t(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin + r)
static func ici_t(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin - r)
func _init(j: Jeu) -> void:
	jeu = j; monde = j.decor.monde; name = "Voyage"; process_physics_priority = -100; r = Vector3.ZERO; k = 0; maisons = [["", Vector3.ZERO]]
	for s: Array in monde.infos.sites: maisons.append([str(s[0]), Vector3(s[1], s[3], s[2])])
	_proches(); _terrain(); monde.poser(Vector3.ZERO)
	for n in jeu.decor.get_children(): if n is GeometryInstance3D: _murs.append(n)
func nom(i: int) -> String: return maisons[i][0] if i > 0 and i < maisons.size() else ""
func habitant(i: int) -> int:   # qui habite la, 0 si personne
	for id: int in Reseau.ici.membres: if int(Reseau.ici.membres[id].get("site", 0)) == i: return id
	return 0
func _maille(b: PackedByteArray, o: int, q: Dictionary) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); var nv := int(q.nv); var p := o + int(q.o); a[Mesh.ARRAY_VERTEX] = b.slice(p, p + nv * 12).to_vector3_array(); a[Mesh.ARRAY_COLOR] = Decor.couleurs(b.slice(p + nv * 12, p + nv * 16)); var nu := b.slice(p + nv * 16, p + nv * 20); var u := PackedVector2Array(); var w := PackedVector2Array(); u.resize(nv); w.resize(nv)
	for x in nv: u[x] = Vector2(nu[x * 4], nu[x * 4 + 1]) / 255.; w[x] = Vector2(nu[x * 4 + 2] / 255., 0.)
	a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 20, p + nv * 20 + int(q.ni) * 4).to_int32_array(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func _proches() -> void:   # le quartier et les villas vus de loin ; la villa du moment en vrai
	var b := FileAccess.get_file_as_bytes("res://donnees/loin.bin"); var n := b.decode_s32(0); var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); var mt := ShaderMaterial.new(); mt.shader = load("res://monde/loin.gdshader"); mt.set_shader_parameter("lut", Textures.lire("lut")); var q := _maille(b, 4 + n, h.quartier); var v := _maille(b, 4 + n, h.villa)
	for i in maisons.size(): var o := Objets.piece(q if i == 0 else v, mt); o.position = maisons[i][1]; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; monde.add_child(o); _loin[i] = o; o.visible = i > 0
	_lot = Node3D.new(); _lot.name = "Lot"; add_child(_lot); var d := jeu.decor; var qu := jeu.quartier; b = FileAccess.get_file_as_bytes("res://donnees/lot.bin"); n = b.decode_s32(0); h = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	for c: String in h: _lot.add_child(Objets.piece(d.maille(b, 4 + n + int(h[c].o), int(h[c].nv), int(h[c].ni), c == "surf", false), qu.matieres["mod" if c.begins_with("obj_mod") else c.left(4).trim_suffix("_")]))
	_lot.add_child(Jardin.new(qu.infos.vert.filter(func(x: Array) -> bool: return LOT.has_point(Vector2(x[1][0], -float(x[1][1])))), false)); _lot.visible = false
func _terrain() -> void:   # le sol du quartier et celui de chaque villa restent accroches a la carte
	solides = jeu.quartier.solide; solides.get_parent().remove_child(solides); monde.add_child(solides); var v := PackedVector3Array(); var i := jeu.quartier.infos
	for t in range(0, i.sol.size(), 3):
		var l := []; for x in 3: var q: Array = i.sol[t + x]; l.append(Vector3(q[0], q[2], -q[1]))
		var g := PackedVector3Array(l)   # coupe au bord du terrain : une grande face de trottoir depassait en travers de la route
		for e: Plane in [Plane(Vector3.RIGHT, LOT.end.x), Plane(Vector3.LEFT, -LOT.position.x), Plane(Vector3.BACK, LOT.end.y), Plane(Vector3.FORWARD, -LOT.position.y)]: if g.size() > 2: g = Geometry3D.clip_polygon(g, e)
		for x in range(1, g.size() - 1): v.append_array(PackedVector3Array([g[0], g[x], g[x + 1]]))
	var c := ConcavePolygonShape3D.new(); c.set_faces(v); c.backface_collision = true; var murs := []
	for q: Array in i.col: if LOT.has_point(Vector2(q[0][0], -q[0][1])): var x := BoxShape3D.new(); x.size = Vector3(q[1][0], q[1][2], q[1][1]) * 2.; murs.append([x, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0][0], q[0][2], -q[0][1]))])
	var ra: Array = i.rampe; var y := BoxShape3D.new(); y.size = Vector3(ra[1][0], ra[1][2], ra[1][1]) * 2.; murs.append([y, Transform3D(Basis(Vector3.BACK, -float(ra[2])), Vector3(ra[0][0], ra[0][2], -ra[0][1]))]); murs.append([c, Transform3D()])
	for m in range(1, maisons.size()):
		var s := StaticBody3D.new(); s.position = maisons[m][1]; for e: Array in murs: var f := CollisionShape3D.new(); f.shape = e[0]; f.transform = e[1]; s.add_child(f)
		monde.add_child(s)

# ------------------------------------------------------------------ changer de repere
func aller(i: int) -> void:   # la maison i vient a l'origine ; tout ce qui bouge garde sa place sur la carte
	if i == k or i < 0 or i >= maisons.size(): return
	var s: Vector3 = r - (maisons[i][1] as Vector3); var dehors := i != 0; var j := jeu.joueur
	if j != null and j.siege != null: j.lever_du_siege()
	if jeu.mode != null: jeu.mode.quitter()
	k = i; r = maisons[i][1]; monde.poser(r); jeu.quartier.rue.visible = not dehors; _lot.visible = dehors
	for g: Marcheur in jeu.gens:
		if g.siege != null and g is Invite: g.siege = null; g.p.assise = null; g.forme.disabled = false
		g.global_position += s; g.p.decaler(s); g.reset_physics_interpolation()
	if j != null: j._c = j._c + s if j._c != Vector3.INF else j._c; j.cam.global_position += s; j._der += Vector2.ZERO
	for v in jeu.garage.engins: v.decaler(s)
	for b in jeu.ballons: b.freeze = dehors; b.global_position += s; b.visible = not dehors; b.reset_physics_interpolation()
	for n: Node3D in [jeu.trafic, jeu.canards, jeu.friterie, jeu.artifice] + jeu.potes: n.process_mode = PROCESS_MODE_DISABLED if dehors else PROCESS_MODE_INHERIT; n.visible = not dehors
	for n in jeu.stands: if n is Course or n is Petanque: n.visible = not dehors
	jeu.livraison.visible = not dehors   # l'hote garde le compte de la commande meme parti
	if dehors: for v in jeu.garage.engins: if v.pilote() < 0 and v.a_moi(): v.gaz = 0.; v.frein_main = true
	jeu.armes._poser_tout(); for x in jeu.radios: x._poser()
	jeu.maison.montrer(); _reel = true; _voir(true)
func _physics_process(dt: float) -> void:
	var j := jeu.joueur; if j == null: return
	if j.p.chute == null and not (j.siege != null):
		var p := carte(j.global_position); var i := 0
		for m in range(1, maisons.size()): var o: Vector3 = maisons[m][1]; if Vector2(p.x - o.x, p.z - o.z).length() < (LOIN if m == k else PRES): i = m
		if i != k: aller(i)
	# a l'eau, ou sous la carte : on se retrouve au bord de la route la plus proche
	if j.monture == null and j.p.chute == null and monde.noye(carte(j.global_position + Vector3(0, j.taille * .75, 0))):
		_mouille += dt; if _mouille > .7: repecher(j)
	else: _mouille = 0.
func repecher(j: Joueur) -> void:
	_mouille = 0.; var q := ici_t(monde.sur_route(carte(j.global_position))); q.origin += q.basis.x * 2.4 + Vector3(0, .6, 0); Son.bruit("plouf", j.global_position, 1.); j.aller(q); j.p._humide = 1.; Reseau.ici.dit.emit("Un pêcheur t'a ramené sur la berge.")
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam != null: _voir(Vector2(cam.global_position.x, cam.global_position.z).length() < (CACHER if k == 0 else LOIN + 40.))
func _voir(oui: bool) -> void:   # de tres loin, la villa et le quartier laissent la place a leur silhouette
	if oui == _reel and not _fixes.is_empty(): return
	_reel = oui; if _fixes.is_empty(): _fixes.assign(jeu.tables + jeu.stands.filter(func(s: Node) -> bool: return not (s is Course or s is Petanque)) + jeu.radios + [jeu.billard, jeu.souvenirs, jeu.eau, jeu.quartier])
	for n in _fixes: n.visible = oui
	for n in _murs: n.visible = oui
	if k == 0: for n in jeu.potes: n.visible = oui
	_lot.visible = oui and k > 0; for i: int in _loin: _loin[i].visible = not oui or i != k

# ------------------------------------------------------------------ ou est-on
static func chez_soi(p: Vector3) -> bool: return LOT.has_point(Vector2(p.x, p.z))   # sur le terrain de la villa du moment
static func plancher(p: Vector3) -> float: return 0. if (k == 0 and p.x > -88. and p.x < 88. and p.z > -17.2 and p.z < 84.) or chez_soi(p) else -INF   # le sol plat, la ou il l'est
func zone(p: Vector3) -> String:
	if k == 0 and plancher(p) == 0. or chez_soi(p): return jeu.quartier.zone(p)
	return monde.zone(carte(p))
