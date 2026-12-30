class_name Livraison extends Node3D
## Gustave cherche un livreur. Une commande chaude, une maison sur la carte, un temps ; les chocs renversent des frites, et les passagers en mangent. L'hote tient la commande.
const OU := Vector3(-1.55, 0., 26.0); const QUOI := ["Grande frite, sauce andalouse", "Deux petites et une fricadelle", "Frites, stoofvlees, sans regret", "La famille : cinq cornets", "Mitraillette, tout dedans"]
var jeu: Jeu; var e := {}; var _t := 0.; var _froid := {}; var _a := 0.; var _der := {}; var _faim := 0.; var _secoue := 0.; var sac: Node3D
func _init(j: Jeu) -> void: jeu = j; name = "Livraison"
func _ready() -> void:
	var c := BoxMesh.new(); c.size = Vector3(.62, .42, .44); var caisse := Objets.piece(c, Objets.matiere("vivant", {"teinte": Color("c33a28"), "rug": .45})); caisse.position = OU + Vector3(0, .21, 0); add_child(caisse)
	for y: float in [.06, .20, .34]: var b := BoxMesh.new(); b.size = Vector3(.66, .035, .48); var o := Objets.piece(b, Objets.matiere("vivant", {"teinte": Color("a02c1d"), "rug": .45})); o.position = OU + Vector3(0, y, 0); add_child(o)
	sac = _sac(); sac.position = OU + Vector3(-.06, .42, 0); sac.rotation.y = .35; add_child(sac)
	var p := BoxMesh.new(); p.size = Vector3(.56, .40, .012); var pan := Objets.piece(p, Objets.matiere("vivant", {"teinte": Color("d9b27a"), "rug": .95})); pan.position = OU + Vector3(0, .235, -.262); pan.rotation.x = .06; add_child(pan); var t := Label3D.new(); t.font = Platine.police("main-pinceau"); t.text = "Cherche\nlivreur"; t.font_size = 96; t.pixel_size = .0014; t.modulate = Color(.40, .06, .04); t.outline_size = 0; t.shaded = false; t.double_sided = false; t.position = OU + Vector3(0, .235, -.274); t.rotation = Vector3(-.06, PI, 0); add_child(t)
static func _sac() -> Node3D:   # un sac en papier kraft, tache de gras compris
	var n := Node3D.new(); var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var P := func(u: int, h: float) -> Vector3: var x: float = [-.13, .13, .13, -.13][u % 4]; var z: float = [-.08, -.08, .08, .08][u % 4]; var k := 1. + .06 * sin(h * 23. + u * 2.); return Vector3(x * k, h, z * k * (1. - .25 * h / .34))
	for i in 5:
		for u in 4:
			var h := i * .068; var a: Vector3 = P.call(u, h); var b: Vector3 = P.call(u + 1, h); var c: Vector3 = P.call(u + 1, h + .068); var d: Vector3 = P.call(u, h + .068); var nn := (c - a).cross(b - a).normalized(); var co := Color(.74, .56, .36) if i != 1 or u != 0 else Color(.52, .37, .20)
			for v: Vector3 in [a, b, c, a, c, d]: s.set_normal(nn); s.set_color(co); s.add_vertex(v)
	n.add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .9}))); var f := Friterie.cornet(true); f.position = Vector3(.02, .30, 0); f.rotation.z = -.18; n.add_child(f); return n

func moi() -> bool: return not e.is_empty() and int(e.id) == Reseau.moi()
func a_bord() -> bool: return not e.is_empty() and jeu.joueur.monture != null and int(e.id) in jeu.joueur.monture.occupants
func offres(q: Vector3) -> Array:
	var d := Vector2(q.x - OU.x, q.z - OU.z).length(); return [d * .5, OU + Vector3(0, .95, 0), [["utiliser", "Livrer une commande" if e.is_empty() else "Une commande est déjà en route", func() -> void: if e.is_empty(): demander("prendre")]]] if d < 1.15 else []
func demander(a: String) -> void: demande.rpc_id(1, a)
@rpc("any_peer", "call_local", "reliable") func demande(a: String) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	match a:
		"prendre":
			if not e.is_empty(): return
			var l := []; for i in range(1, jeu.voyage.maisons.size()): if jeu.voyage.habitant(i) == 0: l.append(i)
			if l.is_empty(): return
			var s: int = l.pick_random(); if l.size() > 1 and s == int(_der.get("site", 0)): l.erase(s); s = l.pick_random()
			var m := Monde.longueur(jeu.voyage.monde.chemin(Monde.PORTAIL, jeu.voyage.maisons[s][1])); var dur := m / 13. + 25.
			etat.rpc({"id": id, "site": s, "quoi": randi() % QUOI.size(), "fin": Reseau.horloge() + int(dur * 1000.), "dur": dur, "reste": 100., "gain": roundi(50. + m * .05)}, "")
		"piquer":
			var g := jeu.qui(id); if e.is_empty() or g == null or g.monture == null or not int(e.id) in g.monture.occupants or Time.get_ticks_msec() < int(_froid.get(id, 0)): return
			_froid[id] = Time.get_ticks_msec() + 1400; var n := e.duplicate(); n.reste = maxf(float(e.reste) - 5., 0.); etat.rpc(n, "%s mange les frites du client." % Reseau.nom(id) if id != int(e.id) else "")
			croque.rpc(id)
		"laisser": if not e.is_empty() and id == int(e.id): etat.rpc({}, "")
@rpc("authority", "call_local", "reliable") func croque(id: int) -> void: var g := jeu.qui(id); if g != null: Son.bruit("croque", g.p.levres(), .9)
@rpc("authority", "call_local", "reliable") func etat(n: Dictionary, mot: String) -> void:
	var avant := e; e = n; _der = n if not n.is_empty() else _der; sac.visible = e.is_empty()
	if avant.is_empty() and not n.is_empty() and moi(): var o: Array = jeu.voyage.maisons[int(e.site)]; jeu.guide.vers(o[1] + Garage.ALLEE, o[0]); jeu.joueur.p.gesticuler(6); Son.bruit("caisse", jeu.joueur.global_position + Vector3.UP, .6); Reseau.ici.dit.emit("Gustave : « %s, c'est pour %s. Et tu ne manges rien. »" % [QUOI[int(e.quoi)], str(o[0]).to_lower() if str(o[0]).begins_with("L") else o[0]])
	if not avant.is_empty() and not n.is_empty() and float(n.reste) < float(avant.reste) - .5: _secoue = 1.
	if not avant.is_empty() and n.is_empty() and int(avant.id) == Reseau.moi() and jeu.guide.actif() and (jeu.guide.but as Vector3).distance_to(jeu.voyage.maisons[int(avant.site)][1] + Garage.ALLEE) < 5.: jeu.guide.oublier()
	if mot != "": Reseau.ici.dit.emit(mot)
func secousse(v: Vehicule, f: float) -> void:   # chez l'hote : un choc, des frites par terre
	if e.is_empty() or not Reseau.maitre() or not int(e.id) in v.occupants or f < .12: return
	var n := e.duplicate(); n.reste = maxf(float(e.reste) - f * 34., 0.); etat.rpc(n, "")
@rpc("authority", "call_local", "reliable") func livre(id: int, n: int, k: float, retard: bool, porte_: Vector3) -> void:
	var o := Voyage.ici(porte_); Son.bruit("sonnette", o + Vector3.UP, 1.); if id != Reseau.moi(): Reseau.ici.dit.emit("%s a livré ses frites." % Reseau.nom(id)); return
	var m := "Froides. Comme mon accueil." if retard else "Encore chaudes. On se marie ?" if k > 94. else "Il en manque trois. J'ai compté." if k > 70. else "Vous avez roulé dessus ?" if k > 38. else "C'est un cornet. Vide."
	Reseau.ici.dit.emit("Le client : « %s »" % m); jeu.guide.oublier(); Carnet.d.livraisons = int(Carnet.d.get("livraisons", 0)) + 1; Carnet.gagner(n); if n > 0: jeu.fete(n)
func _process(dt: float) -> void:
	_a = move_toward(_a, 1. if a_bord() or moi() else 0., dt * 3.); _secoue = move_toward(_secoue, 0., dt * 2.); _t -= dt; if _t > 0. or e.is_empty() or not Reseau.maitre(): return
	_t = .25; var id := int(e.id); var g := jeu.qui(id); if g == null: etat.rpc({}, ""); return
	var retard := (Reseau.horloge() - int(e.fin)) * .001; var s: Vector3 = jeu.voyage.maisons[int(e.site)][1]; var o := Voyage.carte(g.global_position); var d := Vector2(o.x - s.x - Garage.ALLEE.x, o.z - s.z - Garage.ALLEE.z).length(); var v := g.monture.vitesse.length() if g.monture != null else 0.
	if d < 15. and v < 2.5 and g.p.chute == null:
		var k := float(e.reste); var n := roundi(float(e.gain) * k / 100. * (.4 if retard > 0. else 1. + .5 * clampf(-retard / float(e.dur), 0., 1.))); var p := s + Vector3(-1.1, 1., 5.); jeu.defis.compte(id, "livre"); etat.rpc({}, ""); livre.rpc(id, n, k, retard > 0., p)
	elif retard > 60.: etat.rpc({}, "Le client a fini par manger des pâtes.")
func oublier() -> void: e = {}; sac.visible = true

# ------------------------------------------------------------------ a l'ecran : le ticket de caisse
func dessiner(h: Hud, eh: float) -> void:
	if _a < .01 or (e.is_empty() and _der.is_empty()): return
	var x: Dictionary = e if not e.is_empty() else _der; var e_ := eh * .92; var l := 330. * e_; var ht := 196. * e_; var u := 1. - pow(1. - _a, 3.); var c := h.bulle; var o := Vector2(c.size.x - (l + 36 * eh) * u, 104 * eh); c.draw_set_transform(o + Vector2(sin(_secoue * 40.) * 7. * _secoue * e_, 0), .018 + .03 * _secoue)
	c.draw_rect(Rect2(Vector2(5, 9) * e_, Vector2(l, ht)), Color(0, 0, 0, .32)); var z := PackedVector2Array([Vector2(0, 0), Vector2(l, 0), Vector2(l, ht)]); for i in range(21, -1, -1): z.append(Vector2(l * i / 22., ht + (6. if i % 2 == 0 else -2.) * e_))
	c.draw_colored_polygon(z, Color("f3eee0")); var enc := Color("2b2622"); h.encre(Vector2(l * .5, 34 * e_), "Chez Gustave", 28 * e_, Hud.ROUGE, .5, "main-pinceau"); h.encre(Vector2(18, 62) * e_, "pour " + str(jeu.voyage.maisons[int(x.site)][0]), 25 * e_, enc); h.encre(Vector2(18, 88) * e_, QUOI[int(x.quoi)], 19 * e_, Color(enc, .75))
	c.draw_dashed_line(Vector2(16, 102) * e_, Vector2(l - 16 * e_, 102 * e_), Color(enc, .5), 1.5 * e_, 6 * e_); var k := float(x.reste) if not e.is_empty() else 0.; var n := ceili(k / 5.)
	for i in 20:   # vingt frites couchees cote a cote ; celles qui manquent laissent leur ombre
		var q := Vector2(20 + i * 14.8, 118 + (i * 7 % 5)) * e_; var w := Vector2(7.5, 34 - (i * 5 % 9)) * e_; c.draw_rect(Rect2(q, w), Color("e8b23c") if i < n else Color(enc, .10)); if i < n: c.draw_rect(Rect2(q, Vector2(2.4 * e_, w.y)), Color("f7d679"))
	var r := (int(x.fin) - Reseau.horloge()) * .001; h.encre(Vector2(18, 182) * e_, "%d:%02d" % [int(maxf(r, 0.)) / 60, int(maxf(r, 0.)) % 60] if r > 0. else "En retard", 27 * e_, enc if r > 15. else Hud.ROUGE); h.encre(Vector2(l - 18 * e_, 182 * e_), "%d jetons" % roundi(float(x.gain) * k / 100. * (1. if r > 0. else .4)), 24 * e_, enc, 1.); c.draw_set_transform(Vector2.ZERO)
