class_name Course extends Stand
## Deux tours du quartier. Celui qui lance la course est au volant sur la ligne ; ceux qui conduisent ont dix secondes pour le rejoindre. Seul, c'est Kevin qui s'y colle.
const S0 := 34.; const TOURS := 2; const RIVAL := -103; const PALIERS := [[42., "or", 150], [48., "argent", 80], [57., "bronze", 40]]
var _p := {}; var _s := {}; var _bip := -1; var _fanion: Array[Node3D] = []
func _init(j: Jeu) -> void: super(j, "Course"); libre_service = true; neuf(); _ligne()
func sans_habitues() -> void: if e.l.any(func(x: int) -> bool: return x < 0): neuf(); e.l = []; e.txt = ""; envoyer()
func neuf() -> void: e.ph = ""; e.quand = 0; e.arr = {}; e.fini = false; e.t = 0
func titre() -> String: return "Le tour du quartier"
func ou() -> Vector3: return jeu.joueur.global_position if inscrit() or e.ph == "attente" else Trafic.point(S0)
func libre() -> bool: return false
func mener(_dt: float) -> void: pass
func a_moi() -> bool: return false
func _ligne() -> void:
	# le damier peint et ses deux fanions
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var o := Trafic.point(S0)
	for i in 3: for k in 14:
		var a := Vector3(o.x - .6 + i * .4, .004, o.z - 3.4 + k * 6.8 / 14.); var c := Color("efe8d8") if (i + k) % 2 == 0 else Color("1c1a1a")
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: s.set_color(c); s.set_normal(Vector3.UP); s.add_vertex(a + Vector3(q.x * .4, 0, q.y * 6.8 / 14.))
	add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"rug": .8})))
	for c: float in [-1., 1.]:
		var n := Node3D.new(); n.position = Vector3(o.x, 0, o.z + c * 4.75); add_child(n); n.add_child(Objets.piece(Objets.tourner(Objets.V([[.03, 0], [.025, 2.6], [0, 2.62]]), 10), Objets.matiere("vivant", {"teinte": Color("d8cdb4"), "rug": .5}))); var f := SurfaceTool.new(); f.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6: for k in 4: for face in [1., -1.]:
			var co := Color("efe8d8") if (i + k) % 2 == 0 else Color("1c1a1a"); for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: f.set_color(co); f.set_normal(Vector3(0, 0, face)); f.add_vertex(Vector3((i + q.x) * .13, 1.95 + (k + q.y) * .14, sin((i + q.x) * 1.3) * .05))
		var t := Node3D.new(); n.add_child(t); t.add_child(Objets.piece(f.commit(), _deux())); _fanion.append(t)
static func _deux() -> ShaderMaterial: return Objets.matiere("vivant", {"rug": .85})
func sur_la_ligne(v: Vehicule) -> bool: return absf(Trafic.ou_sur(v.vue.origin) - S0) < 9. and v.vue.origin.distance_to(Trafic.point(S0)) < 11.
func traiter(id: int, a: String, _v: Variant) -> void:
	if a == "lancer" and (e.ph == "" or e.fini):
		var v := _engin(id); if v == null: return
		neuf(); e.l = [id]; e.ph = "attente"; e.quand = Reseau.horloge() + (2500 if Reseau.seul() else 12000); e.txt = "%s lance une course. Au volant, sur la ligne !" % Table.nom_de(id) if not Reseau.seul() else "Kévin arrive."; envoyer()
		if Reseau.seul(): _rival()
	elif a == "abandon" and id in e.l: e.l.erase(id); if e.l.filter(func(x: int) -> bool: return x > 0).is_empty(): neuf(); e.l = []; e.txt = ""
	if a == "abandon": envoyer()
func _engin(id: int) -> Vehicule:
	for v in jeu.garage.engins: if v.pilote() == id: return v
	return null
func _rival() -> void:
	var v: Vehicule = jeu.garage.engins[Trafic.GENS[2].engin]; if v.pilote() > 0: return   # quelqu'un lui a pris sa voiture : on court sans lui
	if v.pilote() != RIVAL: jeu.trafic.remettre(2)
	var o := Trafic.point(S0 - 4., 1.75); var moi := jeu.joueur.monture; if moi != null and moi.vue.origin.z > Trafic.point(S0).z: o = Trafic.point(S0 - 4., 1.75)
	else: o = Trafic.point(S0 - 4., -1.75)
	jeu.garage.teleporte.rpc(v.n, Transform3D(Basis(Vector3.UP, PI / 2), o + Vector3(0, .06, 0))); e.l.append(RIVAL)
func _degager() -> void:   # la ligne est a ceux qui courent : les voisins qui passaient la repartent d'ailleurs
	for i: int in jeu.trafic._ia:
		var v: Vehicule = jeu.garage.engins[Trafic.GENS[i].engin]; if not -i - Trafic.N0 in e.l and v.pilote() == -i - Trafic.N0 and v.global_position.distance_to(Trafic.point(S0)) < 45.: jeu.trafic.remettre(i)
func pilote_de(id: int) -> Dictionary: return {} if not id in e.l or e.fini or e.ph == "" or e.arr.has(id) else {"v": 15.} if e.ph == "course" else {"v": 0.}
func bloque() -> bool: return e.ph == "compte" and inscrit()
func sortie(id: int) -> void: if id in e.l: traiter(id, "abandon", null)
var _vu := ""; var _paye := false   # chez l'hote l'ancien etat est deja le nouveau : on retient ce qu'on a vu
func recu(_a: Dictionary) -> void:
	if e.ph == "course" and _vu != "course": _p.clear(); _s.clear(); Son.bruit("klaxon_camion", Trafic.point(S0), .8)
	if e.ph != _vu: _paye = false
	_vu = e.ph
	if e.fini and not _paye and e.arr.has(Reseau.moi()): _paye = true; _recompense(float(e.arr[Reseau.moi()]))
func _recompense(t: float) -> void:
	# son propre record paie, une fois par palier battu
	var r: float = Carnet.d.record_course; if r > 0. and t >= r: return
	Carnet.d.record_course = t; var n := 0; var m := ""
	for p: Array in PALIERS: if t < p[0] and (r <= 0. or r >= p[0]): n += p[2]; if m == "": m = p[1]
	Carnet.gagner(n); Reseau.ici.dit.emit("Record : %s.%s" % [chrono(t), " Médaille d'%s, %d jetons." % [m, n] if m in ["or", "argent"] else " Médaille de bronze, %d jetons." % n if m != "" else ""]); if n > 0: jeu.fete(n)
static func chrono(t: float) -> String: return "%d:%04.1f" % [int(t / 60.), fmod(t, 60.)]
func _process(dt: float) -> void:
	for i in _fanion.size(): _fanion[i].rotation.y = .35 * sin(Time.get_ticks_msec() * .0011 + i) - .3
	if e.ph == "" or e.fini: return
	var t := Reseau.horloge(); var reste: float = (int(e.quand) - t) * .001
	if e.ph == "compte": var b := ceili(reste); if b != _bip: _bip = b; Son.bruit("tic", jeu.joueur.global_position + Vector3.UP, 1.)
	if e.ph == "course":
		for id: int in e.l:
			var v := _engin(id); if v == null: continue
			var s := Trafic.ou_sur(v.vue.origin); if not _s.has(id): _s[id] = s; _p[id] = wrapf(s - S0, -Trafic.TOUR / 2., Trafic.TOUR / 2.)
			var d := wrapf(s - float(_s[id]), -Trafic.TOUR / 2., Trafic.TOUR / 2.); if absf(d) < 12. and Quartier._ecart_route(v.vue.origin.x, v.vue.origin.z) < 9.: _p[id] += d; _s[id] = s   # couper par les jardins ne compte pas
	if not Reseau.maitre(): return
	if e.ph == "attente" and reste < 0.:
		var l: Array = e.l.filter(func(x: int) -> bool: return _engin(x) != null and sur_la_ligne(_engin(x))); for v in jeu.garage.engins: if v.pilote() > 0 and not v.pilote() in l and sur_la_ligne(v): l.append(v.pilote())
		if l.filter(func(x: int) -> bool: return x > 0).is_empty(): neuf(); e.l = []; e.txt = ""
		else: e.l = l; e.ph = "compte"; _degager(); e.quand = t + 3000; e.txt = ""
		envoyer()
	elif e.ph == "compte" and reste < 0.: e.ph = "course"; e.quand = t; envoyer()
	elif e.ph == "course":
		var ch := false; for id: int in e.l: if not e.arr.has(id) and float(_p.get(id, 0.)) >= Trafic.TOUR * TOURS: e.arr[id] = -reste; ch = true; e.txt = "%s passe la ligne." % Table.nom_de(id)
		var vrais: Array = e.l.filter(func(x: int) -> bool: return x > 0); var fin: bool = not vrais.is_empty() and vrais.all(func(x: int) -> bool: return e.arr.has(x)) or not e.arr.is_empty() and -reste > float(e.arr.values().min()) + 30. or -reste > 240.
		if fin:
			var g := 0; var m := 1e9; for id: int in e.arr: if e.arr[id] < m: m = e.arr[id]; g = id
			if g == 0: neuf(); e.l = []; e.txt = "Personne n'a fini."; envoyer()
			else: gagnant(g, "Course"); e.txt = "%s gagne en %s." % [Table.nom_de(g), chrono(m)]; envoyer(); get_tree().create_timer(9.).timeout.connect(func() -> void: if e.fini: neuf(); e.l = []; e.txt = ""; envoyer())
		elif ch: envoyer()
func panneau() -> Dictionary:
	if e.ph == "": return {}
	var t: float = (Reseau.horloge() - int(e.quand)) * .001
	if e.ph == "attente": return {"titre": "", "lignes": [], "txt": "%s  %d" % [e.txt, maxi(ceili(-t), 0)], "bas": ""}
	if e.ph == "compte": return {"titre": "", "lignes": [], "txt": str(maxi(ceili(-t), 1)), "bas": "", "alerte": true}
	if t < 1. and not e.fini: return {"titre": "", "lignes": [], "txt": "Partez !", "bas": "", "alerte": true}
	var l: Array = e.l.duplicate(); l.sort_custom(func(a: int, b: int) -> bool: return float(e.arr.get(a, 1e6 - float(_p.get(a, 0.)))) < float(e.arr.get(b, 1e6 - float(_p.get(b, 0.)))))
	var x := []; for i in l.size(): var id: int = l[i]; x.append(["%d. %s" % [i + 1, Table.nom_de(id)], chrono(e.arr[id]) if e.arr.has(id) else "tour %d" % clampi(int(float(_p.get(id, 0.)) / Trafic.TOUR) + 1, 1, TOURS), id == Reseau.moi()])
	return {"titre": titre(), "lignes": x, "txt": e.txt if e.txt != "" or e.fini else chrono(t), "bas": ""}
