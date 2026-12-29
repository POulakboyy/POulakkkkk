class_name Friterie extends Node3D
## Chez Gustave, juste en face. Les frites epongent la biere, la grande sauce met le feu, la fricadelle est une loterie.
const FRITES := 250; const OU := Vector3(-4.6, 0, 25.1); const CARTE := [["Un cornet de frites", 8], ["Les mêmes, grande sauce", 12], ["La fricadelle mystère", 15]]
var jeu: Jeu; var _cuit := false; var _son: AudioStreamPlayer3D
func _init(j: Jeu) -> void: jeu = j; name = "Friterie"
func _ready() -> void: _son = AudioStreamPlayer3D.new(); _son.stream = Son.flux("friture"); _son.position = Vector3(-5., 1.3, 27.6); _son.unit_size = 1.6; _son.max_distance = 16.; _son.volume_db = -16.; _son.bus = "Dehors"; add_child(_son); _son.play()
static func cornet(sauce: bool) -> Node3D:
	# origine au milieu du cornet, comme un verre
	var n := Node3D.new(); n.set_meta("frites", true); var tout := n; n = Node3D.new(); n.name = "cornet"; n.scale = Vector3.ONE * 1.35; n.position.y = .03; tout.add_child(n); var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 20
	for i in k: for c: float in [1., -1.]:
		var a := TAU * i / k; var b := TAU * (i + 1) / k; var co := Color("c8322a") if i % 2 == 0 else Color("f1e8d4"); var A := Vector3(cos(a), 0, sin(a)); var B := Vector3(cos(b), 0, sin(b)); var h := .062 + .012 * sin(a * 2.); var h2 := .062 + .012 * sin(b * 2.); var P := [Vector3(0, -.085, 0), A * .043 + Vector3.UP * h, B * .043 + Vector3.UP * h2]; if c < 0.: P = [P[0], P[2], P[1]]
		for q: int in 3: s.set_color(co if c < 0. else co.darkened(.25)); s.set_normal(((A + B).normalized() * .93 + Vector3.DOWN * .3) * -c); s.add_vertex(P[q])
	n.add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .75}))); var f := SurfaceTool.new(); f.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 7
	for i in 26:
		var a := i * 2.4; var d := sqrt(i / 26.) * .030; var bm := BoxMesh.new(); bm.size = Vector3(.0088, r.randf_range(.075, .105), .0088); f.append_from(bm, 0, Transform3D(Basis.from_euler(Vector3(sin(a) * d * 8. + r.randf_range(-.15, .15), r.randf() * 3., -cos(a) * d * 8. + r.randf_range(-.15, .15))), Vector3(cos(a) * d, .038 + r.randf_range(-.010, .016), sin(a) * d)))
	var fr := Objets.piece(f.commit(), Objets.matiere("vivant", {"teinte": Color("efb63c"), "rug": .5, "emission": .05})); fr.name = "frites"; n.add_child(fr)
	if sauce: var g := Objets.piece(Objets.tourner(Objets.V([[0, -.006], [.017, -.004], [.021, .003], [.013, .011], [0, .014]]), 18), Objets.matiere("vivant", {"teinte": Color("c4381c"), "rug": .16})); g.position = Vector3(.004, .092, .002); g.name = "sauce"; g.rotation.z = .2; n.add_child(g)
	return tout
static func reste(n: Node3D, niveau: float) -> void: var f: Node3D = n.get_node("cornet/frites"); f.scale = Vector3(lerpf(.72, 1., niveau), clampf(niveau, .05, 1.), lerpf(.72, 1., niveau)); f.position.y = -.05 * (1. - niveau); f.visible = niveau > .04; var s: Node3D = n.get_node_or_null("cornet/sauce"); if s != null: s.visible = niveau > .62
static func plat(sauce: bool) -> Dictionary: return {"v": 1, "g": 0, "d": 0, "p": sauce, "b": Color("efb63c"), "h": Color("efb63c"), "a": 0., "r": FRITES}
func offres(q: Vector3) -> Array:
	var d := Vector2((q.x - OU.x) * .6, q.z - OU.z).length(); if d > 1.35 or _cuit: return []
	var l := []; for i in 3: l.append([["utiliser", "choix2", "choix3"][i], "%s, %d jetons" % CARTE[i], commander.bind(i)])
	return [d * .6, OU + Vector3(0, 1.45, .7), l]
func commander(i: int) -> void:
	if jeu.mains.verre != null and jeu.mains.niveau > .05 and int(jeu.mains.bois.get("r", 0)) != FRITES: Reseau.ici.dit.emit("Gustave : « Finis d'abord ton verre. »"); return
	if not Catalogue.payer(CARTE[i][1]): Reseau.ici.dit.emit("Gustave : « Ici on ne fait pas crédit. »"); return
	_cuit = true; Son.bruit("caisse", OU + Vector3.UP, .6); servi.rpc(i); await get_tree().create_timer(1.7).timeout; _cuit = false; var j := jeu.joueur; if not is_instance_valid(j) or j.p.chute != null or j.global_position.distance_to(OU) > 5.: return
	if i < 2: jeu.armes.ranger(); jeu.mains.servir(plat(i == 1)); j.p.gesticuler(7); return
	j.p.gesticuler(7); await get_tree().create_timer(.9).timeout; if not is_instance_valid(j) or j.p.chute != null: return
	Son.bruit("croque", j.p.levres(), .8); await get_tree().create_timer(.8).timeout; if is_instance_valid(j) and j.p.chute == null: _mystere(randi() % 6)
@rpc("any_peer", "call_local", "reliable") func servi(i: int) -> void: var g := jeu.trafic.gens[6]; Son.bruit("friture_vif", OU + Vector3(0, 1.3, 2.), .8); g.p.gesticuler([6, 6, 14][clampi(i, 0, 2)]); g._dit = 1.2; Son.bruit("voix_cochon", g.p.levres(), .5); for k in 8: jeu.fumee.souffler(OU + Vector3(randf_range(-.6, .2), 1.5, 2.3), Vector3(randf() - .5, 1.2, randf() - .5) * .4, .10, 1.8, .22)
func _mystere(k: int) -> void:
	# personne n'a jamais su ce qu'il y a dedans
	var j := jeu.joueur; var m := jeu.mains
	match k:
		0: m.ivresse = 0.; j.p.gesticuler(10); Reseau.ici.dit.emit("Fricadelle excellente. Tu es sobre d'un coup.")
		1: m._brule = 2.1; j.p.gesticuler(4); Son.bruit("stupeur", j.p.levres(), .8); Reseau.ici.dit.emit("Elle pique. Beaucoup.")
		2: Son.bruit("prout", j.global_position + Vector3(0, .6, 0), 1.); j.pousse(j.p.global_basis.orthonormalized().z * 6., true); Reseau.ici.dit.emit("Départ immédiat.")
		3: Son.bruit("rot", j.p.levres(), 1.2); jeu.choc(j.global_position, .6); Reseau.ici.dit.emit("On t'a entendu jusqu'à la villa.")
		4: m.ivresse = minf(m.ivresse + .5, 1.); Reseau.ici.dit.emit("Gustave cuisine à la bière. Tu le sens.")
		_: Carnet.gagner(60); Son.bruit("jetons_gagnes", j.p.levres(), .8); Reseau.ici.dit.emit("Il y avait 60 jetons dedans. Ne demande pas.")
