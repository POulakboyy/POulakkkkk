class_name Coffre
## Ce qui se gagne en jouant : des couvre-chefs, chacun avec sa condition. Rien ne s'achete, rien n'expire.
const LISTE := {"x_couronne": ["couronne", "10 victoires", "victoires", 10], "x_hautforme": ["haut-de-forme", "un pot de 500 jetons", "pot", 500], "x_visiere": ["visière de croupier", "20 parties de cartes ou de dés", "cartes", 20], "x_seau": ["seau", "finir trempé 3 fois", "seau", 3], "x_fete": ["chapeau de fête", "3 soirées à plusieurs", "soirees", 3], "x_flechette": ["casque à fléchettes", "3 victoires aux fléchettes", "Fléchettes", 3], "x_aureole": ["auréole", "10 000 jetons", "jetons", 10000]}
static func avance(k: String) -> int:
	var c: Array = LISTE[k]; var d := Carnet.d
	match c[2]:
		"victoires": return Carnet.victoires()
		"pot": return d.gros_pot
		"cartes": return ["Poker", "Blackjack", "Le Seau", "Dés menteurs"].reduce(func(a: int, n: String) -> int: return a + int(d.parties.get(n, 0)), 0)
		"seau": return d.trempe
		"soirees": return d.soirees
		"jetons": return d.jetons
	return int(d.victoires.get(c[2], 0))
static func a_moi(k: String) -> bool: return k in d_a_moi()
static func d_a_moi() -> Array: return Carnet.d.a_moi
static func verifier() -> Array:   # ce qui vient d'etre debloque
	var l := []
	for k: String in LISTE: if not k in Carnet.d.a_moi and avance(k) >= LISTE[k][3]: Carnet.d.a_moi.append(k); l.append(LISTE[k][0])
	if not l.is_empty(): Carnet.ecrire()
	return l
static func _m(c: String, r := .6, me := 0., em := 0.) -> ShaderMaterial: return Objets.matiere("vivant", {"teinte": Color(c), "rug": r, "metal": me, "emission": em})
static func _t(l: Array, m: Material, n := 40) -> MeshInstance3D: return Objets.piece(Objets.tourner(Objets.V(l), n), m)
static func forme(k: String) -> Node3D:   # assis sur un crane de rayon 1, origine au bas du chapeau
	var n := Node3D.new()
	match k:
		"x_couronne":
			var o := _m("d9a531", .20, 1.); n.add_child(_t([[.70, 0], [.74, .03], [.72, .06], [.74, .09], [.75, .34], [.73, .34], [.68, .02]], o))
			for i in 8: var a := TAU * i / 8.; var p := _t([[.13, 0], [.0, .34]], o, 4); p.position = Vector3(cos(a) * .74, .32, sin(a) * .74); p.rotation.y = -a; p.scale = Vector3(.35, 1, 1); n.add_child(p); var g := _t([[0, -.06], [.045, -.03], [.06, 0], [.045, .03], [0, .06]], _m("b5232a" if i % 2 else "1d5fa8", .06), 14); g.position = Vector3(cos(a) * .755, .19, sin(a) * .755); n.add_child(g); var b := _t([[0, -.05], [.04, -.02], [.05, .01], [.03, .04], [0, .05]], o, 12); b.position = Vector3(cos(a) * .74, .68, sin(a) * .74); n.add_child(b)
		"x_hautforme": n.add_child(_t([[.66, .02], [1.12, 0], [1.17, .05], [1.12, .06], [.72, .07], [.69, .10], [.66, .60], [.74, 1.22], [.72, 1.26], [0, 1.27]], _m("171419", .38))); n.add_child(_t([[.700, .09], [.705, .11], [.690, .32], [.68, .33]], _m("7a2330", .5)))
		"x_visiere":
			n.add_child(_t([[.80, 0], [.84, .02], [.84, .22], [.80, .24]], _m("1a1a1a", .8))); var v := SurfaceTool.new(); v.begin(Mesh.PRIMITIVE_TRIANGLES); for i in 25: var a := PI * (i / 24.) ; for c: float in [.83, 1.42 - .35 * pow(absf(cos(a)), 3.)]: v.set_normal(Vector3(0, 1, .2).normalized()); v.set_color(Color.WHITE); v.add_vertex(Vector3(cos(a) * minf(c, 1.0 + .4 * sin(a)), .10 - (c - .83) * .30, sin(a) * c))
			for i in 24: for q: Array in [[0, 1, 2], [2, 1, 3], [0, 2, 1], [2, 3, 1]]: for x: int in q: v.add_index(i * 2 + x)
			n.add_child(Objets.piece(v.commit(), _m("1f7a4a", .12, 0., .12)))
		"x_seau": var s := Materiel.seau(); s.scale = Vector3.ONE * 7.2; s.rotation.x = PI; s.position.y = 1.30; n.add_child(s)
		"x_fete":
			n.add_child(_t([[.62, 0], [.64, .02], [.0, 1.55]], _m("2c6e9c", .55))); for i in 9: var p := _t([[0, -.06], [.07, 0], [0, .06]], _m(["e8b820", "d0453a", "f2ead8"][i % 3], .5), 10); var h := .15 + i * .13; var a := i * 2.4; p.position = Vector3(cos(a), 0, sin(a)) * .64 * (1. - h / 1.55) + Vector3.UP * h; n.add_child(p)
			n.add_child(_pompon(1.55, "f2ead8"))
		"x_flechette": n.add_child(_t([[.98, -.10], [1.02, -.06], [1.0, .15], [.80, .52], [.42, .76], [0, .84]], _m("3d4a35", .7))); var d := Flechettes.dard("b03a30"); d.scale = Vector3.ONE * 8.; d.position = Vector3(.3, .70, .2); d.look_at_from_position(d.position, d.position + Vector3(-.35, -1, -.2)); n.add_child(d)
		"x_aureole": var t := TorusMesh.new(); t.inner_radius = .62; t.outer_radius = .74; t.rings = 40; t.ring_segments = 12; var o := Objets.piece(t, _m("ffd76a", .3, 0., 2.4)); o.position.y = .62; n.add_child(o)
	return n
static func _pompon(y: float, c: String) -> Node3D: var s := SphereMesh.new(); s.radius = .16; s.height = .32; s.radial_segments = 16; s.rings = 8; var p := Objets.piece(s, _m(c, 1.)); p.position.y = y; return p
static func coiffer(p: Perso, pieces: Array) -> void:
	for x in p.sk.get_children(): if x is BoneAttachment3D and x.has_meta("chapeau"): x.queue_free()
	for k: String in pieces:
		if not LISTE.has(k): continue
		var a := BoneAttachment3D.new(); a.set_meta("chapeau", true); a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; p.sk.add_child(a); a.bone_name = "tete"; var c: Array = p.modele.infos.crane; var o := Vector3(c[0][0], c[0][1], c[0][2]); var r := Vector3(c[1][0], c[1][1], c[1][2]); var f := forme(k); a.add_child(f); f.position = o + Vector3(0, .102 + r.y * .66, .008 - r.z * .08); f.scale = Vector3(r.x, (r.x + r.z) * .5, r.z) * .98; f.rotation.x = -.10; if k == "x_couronne": f.scale *= Vector3(1.16, 1.25, 1.16); f.position.y += r.y * .06
