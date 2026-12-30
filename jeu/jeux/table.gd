class_name Table extends Node3D
## Une table ou l'on joue assis : l'hote tient la partie, chacun ne recoit que ce qu'il a le droit de voir, et le tapis s'anime ici.
static var JEUX := {"Dés menteurs": JeuDes, "Le Seau": JeuMenteur, "Poker": JeuPoker, "Blackjack": JeuBlackjack}
const HABITUES := {"ours": "Marcel", "chat": "Simone", "lapin": "Gaby", "cochon": "Raoul", "canard": "Huguette"}
var jeu: Jeu; var places: Array = []; var choix: Array = []; var ici := Vector3.ZERO; var rayons := Vector2.ONE; var demi := false
var partie: Partie = null; var essai := false; var _attend := 0.0; var _tic := 0.0; var _bots := {}   # chez l'hote
var vue := {}; var pari := [0, 0]; var montant := 0; var pris := 0; var assis := false; var _tour := false; var _cartes := {}; var _des := {}; var _gob := {}; var _secoue := 0.0; var _jet: Array[Dictionary] = []; var mm := MultiMesh.new(); var _bouge := 0.0; var _donneur: Node3D; var _seau: Node3D; var _verse := -1.0; var _qui_seau := -1; var _repete := 0.0; var _reste := 0.0
func _init(j: Jeu, nom: String, c: Vector3, r: Vector2, p: Array, l: Array, d := false) -> void:
	jeu = j; name = nom; ici = c; rayons = r; places = p; choix = l; demi = d; mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Materiel.jeton(); mm.instance_count = 420; mm.visible_instance_count = 0; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Materiel.mat_jeton(); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi.custom_aabb = AABB(c - Vector3(2, 1, 2), Vector3(4, 3, 4)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_donneur = Materiel.bouton_donneur(); _donneur.visible = false; add_child(_donneur); _seau = Materiel.seau(); _seau.visible = false; add_child(_seau)

static func nom_de(id: int) -> String: return Reseau.nom(id) if id > 0 else Trafic.nom(id) if id <= -Trafic.N0 else HABITUES.get(Reseau.ici.jeu.potes[-id - 1].p.espece, "?") if Reseau.ici != null and -id - 1 < Reseau.ici.jeu.potes.size() else "?"
static func lire(t: String) -> String:   # {12} devient un prenom
	var r := t; var i := r.find("{"); while i >= 0: var k := r.find("}", i); r = r.left(i) + nom_de(int(r.substr(i + 1, k - i - 1))) + r.substr(k + 1); i = r.find("{")
	return r
func assises() -> Dictionary:   # siege -> joueur reel
	var l := {}; for i in places.size():
		var s: Transform3D = jeu.sieges[places[i]]
		if Voyage.k == 0 and jeu.joueur != null and jeu.joueur.siege != null and jeu.joueur.siege == s: l[i] = Reseau.moi()
		for id: int in jeu.invites: var v: Invite = jeu.invites[id]; if v.siege_hote() == int(places[i]): l[i] = id   # meme si l'hote est parti faire un tour
	return l

# ------------------------------------------------------------------ chez l'hote
@rpc("any_peer", "call_local", "reliable") func demande(a: String, n: int) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); if id == 0: id = 1
	var l := assises(); if not id in l.values(): return
	if a == "lancer":
		if partie == null and n >= 0 and n < choix.size(): _lancer(choix[n], l)
	elif partie != null: partie.agir(id, a, n)
func _lancer(nom: String, l: Dictionary) -> void:
	var p: Partie = JEUX[nom].new(); p.g.randomize(); essai = Reseau.seul(); _bots.clear()
	if not essai and l.size() < p.mini_joueurs(): return
	for i: int in l: p.entrer(l[i], i, maxi(int(Reseau.ici.membres[l[i]].jetons) if Reseau.ici.membres.has(l[i]) else Carnet.d.jetons, 0) if not essai else 1000)
	if essai:
		for b: Array in jeu.appeler_habitues(self, l.keys(), 1 if p.mini_joueurs() == 1 else 3): p.entrer(b[0], b[1], 1000); _bots[b[0]] = 1.5
		_attend = 7.
	partie = p; _pret = false; if not essai: _debut()
	else: montre({"j": nom, "ph": "", "p": [], "c": [], "pot": 0, "txt": "Les habitués arrivent.", "essai": true})
var _pret := false; var _absent := {}
func _debut() -> void: _pret = true; partie.commencer(); partie.change = true
func arreter() -> void:
	if partie == null: return
	partie = null; _bots.clear(); if essai: montre({}); jeu.liberer_habitues()
	else: montre.rpc({})
	essai = false
func _tenir(dt: float) -> void:
	var l := assises()
	if partie == null: return
	if not _pret:
		_attend -= dt; if not jeu.joueur.siege != null: arreter()
		elif _attend < 0. or _bots.keys().all(func(id: int) -> bool: return jeu.potes[-id - 1].siege != null): _debut()
		return
	for id: int in l.values(): _absent[id] = 0.
	for id: int in _absent: _absent[id] += dt
	for j: Dictionary in partie.joueurs + partie.attente: if j.id > 0 and not j.get("part", false) and _absent.get(j.id, 9.) > .9: partie.sortir(j.id)
	for i: int in l: if not partie.dans(l[i]): partie.entrer(l[i], i, 1000 if essai else int(Reseau.ici.membres[l[i]].jetons) if Reseau.ici.membres.has(l[i]) else Carnet.d.jetons)
	if not (partie.joueurs + partie.attente).any(func(j: Dictionary) -> bool: return j.id > 0 and not j.get("part", false)): _regler(); arreter(); return
	partie.temps(dt)
	for j: Dictionary in partie.joueurs.duplicate():
		if j.id < 0 and partie != null and not partie.actions(j).is_empty():
			_bots[j.id] -= dt; if _bots[j.id] < 0.: _bots[j.id] = randf_range(1.1, 2.6); var b := partie.bot(j); if b.size() == 2: partie.agir(j.id, b[0], b[1])
	_regler()
	for b: Array in partie.bilan: if b[0] > 0 and not essai: _a(b[0], bilan, [partie.nom_jeu(), b[1]])
	partie.bilan = []; _tic -= dt
	if not essai and partie.phase in ["mises", "fin"]:   # entre deux manches, ce qu'il a dans la poche fait foi : la maison l'a peut-etre renfloue
		for j: Dictionary in partie.joueurs:
			if j.id > 0 and j.mise == 0 and Reseau.ici.membres.has(j.id) and int(Reseau.ici.membres[j.id].jetons) != j.jetons: j.jetons = int(Reseau.ici.membres[j.id].jetons); partie.change = true
	if partie.change or _tic < 0.: _envoyer(l)
	if partie != null and partie.finie: arreter()
func rendre() -> void: if partie != null and _pret: partie.rendre(); _regler()
func _regler() -> void:
	for id: int in partie.gains:
		if essai or id < 0 or partie.gains[id] == 0: continue
		if Reseau.ici.membres.has(id): Reseau.ici.membres[id].jetons = maxi(int(Reseau.ici.membres[id].jetons) + int(partie.gains[id]), 0)
		_a(id, compte, [partie.gains[id]])
	partie.gains = {}
func _a(id: int, f: Callable, a: Array) -> void:
	if id == Reseau.moi(): f.callv(a)
	elif Reseau.ici.membres.has(id): f.rpc_id.callv([id] + a)
func _envoyer(l: Dictionary) -> void:
	_tic = 2.; partie.change = false
	for id: int in (Reseau.ici.membres.keys() if not Reseau.seul() else [Reseau.moi()]): var v := partie.vue(id); v.essai = essai; _a(id, montre, [v])
	partie.evts = []
@rpc("authority", "reliable") func compte(n: int) -> void: Carnet.gagner(n)
@rpc("authority", "reliable") func bilan(nom: String, gagne: bool) -> void: Carnet.partie(nom, gagne)

# ------------------------------------------------------------------ chez chacun
@rpc("authority", "call_local", "reliable") func montre(v: Dictionary) -> void:
	var nouveau: bool = v.get("j", "") != vue.get("j", ""); vue = v; _reste = v.get("reste", 0.)
	if nouveau: _vider()
	if Voyage.k == 0: for e: Array in v.get("ev", []): _evenement(e)
	var a: Array = v.get("act", []); var mon := not a.is_empty()
	if mon and not _tour:
		if assis: Son.bruit("clochette", ici, .22)
		if v.has("pari"): pari = v.pari.duplicate()
		if v.has("choix"): montant = v.choix[0]
		pris = 0
	_tour = mon; if v.has("choix"): montant = clampi(montant, v.choix[0], v.choix[1])
	_placer(); _renflouer()
func _renflouer() -> void:   # a sec entre deux manches : on ne reste pas assis pour rien
	if not assis or Carnet.d.jetons >= 50 or Reseau.seul() or not vue.get("ph", "") in ["", "mises", "fin"]: return
	for p: Dictionary in vue.get("p", []): if p.id == Reseau.moi() and p.mise > 0: return
	Carnet.gagner(200 - Carnet.d.jetons); Reseau.ici.bourse(); Reseau.ici.dit.emit("La maison te remet à 200 jetons.")
func _vider() -> void:
	for d: Dictionary in [_cartes, _des, _gob]: for k: Variant in d: d[k].n.queue_free()
	_cartes.clear(); _des.clear(); _gob.clear(); _jet.clear(); mm.visible_instance_count = 0; _donneur.visible = false; _seau.visible = false
func place(i: int, k: float, cote := 0., dedans := 0.) -> Vector3:   # un point du tapis devant le siege i ; k : 1 au bord, 0 au milieu
	var s: Vector3 = jeu.sieges[places[i]].origin; var u := Vector2(s.x - ici.x, s.z - ici.z); var q := Vector2(u.x / (1.72 if not demi else 1.55), u.y / (1.15 if not demi else 1.35)); var av := -Vector3(u.x, 0, u.y).normalized(); return ici + Vector3(q.x * rayons.x, 0, q.y * rayons.y) * k + av.cross(Vector3.UP) * cote + av * dedans
func devant(i: int) -> Vector3: var s: Vector3 = jeu.sieges[places[i]].origin; return Vector3(ici.x - s.x, 0, ici.z - s.z).normalized()
func tete(i: int) -> Vector3: var s: Transform3D = jeu.sieges[places[i]]; return s.origin + Vector3(0, .98, 0)

func _evenement(e: Array) -> void:
	var i := -1; for p: Dictionary in vue.p: if p.id == e[1]: i = p.s
	var ou := place(i, .7) if i >= 0 else ici; Son.bruit(e[0], tete(i) if e[2] == "perd" and i >= 0 else ou, .75)
	match e[2]:
		"secoue": _secoue = 1.05
		"gagne": if e[1] == Reseau.moi() and not vue.get("essai", false): jeu.fete(e[3])
		"chaine": _seau.visible = true; _verse = -1.; _qui_seau = i; _seau.position = _haut_seau(i); _seau.rotation = Vector3.ZERO
		"seau": _verse = 0.
	var g := _qui(e[1])
	if g != null and g.p.chute == null:
		if e[2] == "gagne": g.p.gesticuler(2)
		elif e[2] == "ouvre": g.p.gesticuler(5)
func _haut_seau(i: int) -> Vector3: var s: Transform3D = jeu.sieges[places[i]]; return Vector3(s.origin.x, 2.12, s.origin.z) - devant(i) * .02
func _qui(id: int) -> Marcheur: return jeu.joueur if id == Reseau.moi() else jeu.potes[-id - 1] if id < 0 and -id - 1 < jeu.potes.size() else jeu.invites.get(id)

func _obj(d: Dictionary, k: Variant, f: Callable, depart: Vector3, retard: float) -> Dictionary:
	if not d.has(k): var n: Node3D = f.call(); add_child(n); n.position = depart; d[k] = {"n": n, "p": depart, "q": Quaternion(), "e": 1., "r": retard, "vu": true}
	d[k].vu = true; return d[k]
func _placer() -> void:
	for d: Dictionary in [_cartes, _des, _gob]: for k: Variant in d: d[k].vu = false
	if vue.is_empty() or Voyage.k > 0: _vider(); return
	var pioche := ici + (Vector3(-.34, .01, 0) if not demi else Vector3(.55, .01, -.12)); var n := 0; var cible: Array = []; _donneur.visible = false
	for p: Dictionary in vue.p:
		var i: int = p.s; var av := devant(i); var moi: bool = p.id == Reseau.moi() and assis; var co := av.cross(Vector3.UP); var m: Array = p.get("main", []); var cap := atan2(av.x, av.z)
		for k in m.size():
			var o: Dictionary = _obj(_cartes, "%d_%d" % [p.id, k], func() -> Node3D: return Objets.piece(Materiel.carte(-1), Materiel.mat_carte()), pioche, n * .06); n += 1; (o.n as MeshInstance3D).mesh = Materiel.carte(m[k]); var x := (k - (m.size() - 1) * .5)
			if moi: var leve := .018 if pris & 1 << k else 0.; o.p = place(i, 1., 0., .02) + co * x * (.062 if m.size() > 3 else .078) + Vector3(0, .060 + leve, 0) - av * absf(x) * .003 + av * k * .0012; o.q = (Basis(Vector3.UP, cap + PI) * Basis(Vector3.FORWARD, x * .05) * Basis(Vector3.RIGHT, .86)).get_rotation_quaternion(); o.e = 1.32
			else:
				var ouvert: bool = m[k] >= 0; o.p = place(i, .80) + co * x * (.068 if ouvert else .034) + Vector3(0, .002 + k * .0010, 0); o.q = (Basis(Vector3.UP, cap + PI + x * -.10) * (Basis() if ouvert else Basis(Vector3.BACK, PI))).get_rotation_quaternion(); o.e = 1.35 if ouvert else 1.15
				if ouvert and p.get("sait", false): var vers := Vector2(jeu.joueur.cam.global_position.x - o.p.x, jeu.joueur.cam.global_position.z - o.p.z).angle(); o.p += Vector3(0, .105, 0); o.q = (Basis(Vector3.UP, PI / 2 - vers) * Basis(Vector3.RIGHT, 1.25)).get_rotation_quaternion(); o.e = 2.1   # vue en trichant : elle se dresse, pour moi seul
		var ds: Array = p.get("des", [])
		if vue.j == "Dés menteurs" and not p.dehors:
			var cache: bool = p.get("cache", true); var o: Dictionary = _obj(_gob, p.id, Materiel.gobelet, place(i, .8), 0.); o.p = place(i, .80 if not moi else .86, .0 if cache and not moi else .20 if moi else .15); o.q = Quaternion() if cache and not moi else (Basis(co, -1.655)).get_rotation_quaternion() * Quaternion(); if not (cache and not moi): o.p.y += .042
			for k in ds.size(): var q: Dictionary = _obj(_des, "%d_%d" % [p.id, k], func() -> Node3D: return Objets.piece(Materiel.de(), Materiel.mat_de()), place(i, .8), 0.); var a: float = TAU * k / 5. + float(int(p.id) % 7); var rr := .021; q.p = place(i, .80, cos(a) * rr, sin(a) * rr) + Vector3(0, .0085, 0) if not moi and cache else place(i, .84, (k - (ds.size() - 1) * .5) * (.046 if moi else .030)) + Vector3(0, .0155 if moi else .0085, 0); q.q = Materiel.pose_de(ds[k] if ds[k] > 0 else 1, cap + (sin(k * 7.3 + p.id) * .5 if not moi else sin(k * 5.1) * .12)).get_rotation_quaternion(); q.bon = p.get("bon", 0) > 0 and (ds[k] == p.bon or ds[k] == 1); q.e = (1.8 if moi else 1.) * (1.2 if q.bon else 1.); q.n.visible = ds[k] > 0 or not cache
		_pile(cible, place(i, .86, -.24 if moi and vue.j == "Dés menteurs" else -.17), p.jetons, 14); _pile(cible, place(i, .58 if not demi else .52), p.mise, 14)
		if p.get("d", false): _donneur.visible = true; _donneur.position = place(i, .72, .13)
	var c: Array = vue.get("c", [])
	for k in c.size(): var o: Dictionary = _obj(_cartes, "c%d" % k, func() -> Node3D: return Objets.piece(Materiel.carte(-1), Materiel.mat_carte()), pioche, n * .06); n += 1; (o.n as MeshInstance3D).mesh = Materiel.carte(c[k]); var larg := .100; o.p = ici + (Vector3((k - (maxi(c.size(), 5 if vue.j == "Poker" else 1) - 1) * .5) * larg, .002 + k * .0006, 0) if not demi else Vector3((k - (c.size() - 1) * .5) * larg, .002, -.17)); var tourne := _angle_centre(); o.q = (Basis(Vector3.UP, tourne) * (Basis() if c[k] >= 0 else Basis(Vector3.BACK, PI))).get_rotation_quaternion(); o.e = 1.5; if vue.j == "Le Seau": o.p = ici + Vector3((k - (c.size() - 1) * .5) * (.03 if c[k] < 0 else larg), .002 + k * .001, 0)
	if vue.pot > 0: _pile(cible, ici + (Vector3(0, 0, .17) if _angle_centre() == 0. else Vector3(0, 0, -.17)), vue.pot, 26)
	for d: Dictionary in [_cartes, _des, _gob]:
		for k: Variant in d.keys(): if not d[k].vu: d[k].n.queue_free(); d.erase(k)
	_ranger(cible); _bouge = 1.6
	if vue.ph in ["pose", "fin"]: _seau.visible = false
func _angle_centre() -> float:   # les cartes du milieu se lisent depuis ma place
	if not assis or demi: return 0. if not demi else PI
	var s: Vector3 = jeu.joueur.siege.origin if jeu.joueur.siege != null else Vector3.ZERO; return 0. if s.z > ici.z else PI
func _pile(l: Array, ou: Vector3, n: int, maxi_: int) -> void:
	var k := 0; var col := 0
	for v: Array in Materiel.JETONS:
		var h := 0
		while n >= v[0] and k < maxi_: n -= v[0]; l.append([ou + Vector3((col % 3 - 1) * .044 + (col / 3) * .022, h * .0045 + .0005, (col / 3) * .040), Color(v[1])]); k += 1; h += 1; if h == 7: h = 0; col += 1
		if h > 0: col += 1
func _ranger(l: Array) -> void:   # chaque jeton glisse vers sa nouvelle pile ; les nouveaux viennent de la banque
	var libre := _jet.duplicate(); var r: Array[Dictionary] = []
	for c: Array in l:
		var b := -1; var bd := 1e9
		for i in libre.size(): if libre[i].c == c[1]: var e: float = (libre[i].v as Vector3).distance_squared_to(c[0]); if e < bd: bd = e; b = i; if e < 1e-6: break
		if b >= 0 and bd < 1.: var j: Dictionary = libre[b]; j.p = c[0]; j.h = clampf(sqrt(bd), 0., .5) * .22; j.l = maxf(bd, 1e-4); r.append(j); libre.remove_at(b)
		elif r.size() < 420: r.append({"p": c[0], "v": ici + Vector3(0, .02, -.1), "c": c[1], "h": .06, "l": 1.})
	_jet = r; mm.visible_instance_count = _jet.size(); for i in _jet.size(): mm.set_instance_color(i, _jet[i].c)
func _animer(dt: float) -> void:
	_secoue -= dt; _bouge -= dt
	if _bouge < 0. and _secoue < -.2: return
	var k := 1. - exp(-dt * 9.)
	for d: Dictionary in [_cartes, _des, _gob]:
		for c: Variant in d:
			var o: Dictionary = d[c]; o.r -= dt; if o.r > 0.: o.n.visible = d == _des and false; continue
			if d == _cartes: o.n.visible = true
			var loin: float = (o.n.position as Vector3).distance_to(o.p); o.n.position = (o.n.position as Vector3).lerp(o.p + Vector3(0, minf(loin * .25, .10), 0), k); o.n.basis = Basis(o.n.basis.get_rotation_quaternion().slerp(o.q, k)).scaled(Vector3.ONE * lerpf(o.n.basis.get_scale().x, o.e, k))
	if _secoue > 0.: for c: Variant in _gob: var o: Dictionary = _gob[c]; var a := sin(minf(_secoue, .5) * TAU); o.n.position = o.p + Vector3(sin(_secoue * 41. + float(c)) * .018, .02 + absf(sin(_secoue * 33.)) * .02, cos(_secoue * 37.) * .018) * absf(a if _secoue < .25 else 1.)
	for i in _jet.size():
		var j := _jet[i]; var e: Vector3 = j.p - j.v; if e.length_squared() > 1e-8: j.v += e * k
		var h: float = clampf(e.length_squared() / j.l, 0., 1.); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7), j.v + Vector3(0, j.h * h * (1. - h) * 4., 0)))
func _verser(dt: float) -> void:
	if _verse < 0. or _qui_seau < 0: return
	_verse += dt; _seau.rotation = Vector3(0, atan2(devant(_qui_seau).x, devant(_qui_seau).z), 0); _seau.rotate_object_local(Vector3.RIGHT, 2.2 * smoothstep(0., .28, _verse) - 2.2 * smoothstep(1.4, 2.2, _verse))
	if _verse > .10 and _verse < .75: jeu.eau.verser(_haut_seau(_qui_seau) + devant(_qui_seau) * .10, int(dt * 260.))
	if _verse > .38 and _verse - dt <= .38: for p: Dictionary in vue.p: if p.s == _qui_seau: var g := _qui(p.id); if g != null: g.p.tasse.v -= 3.2; g.p.mouiller(); if g == jeu.joueur: Carnet.d.trempe += 1; Carnet.ecrire()
	if _verse > 2.6: _verse = -1.; _seau.visible = false

func _process(dt: float) -> void:
	if Reseau.maitre(): _tenir(dt)
	_animer(dt); _verser(dt); _reste = maxf(_reste - dt, 0.); var j := jeu.joueur; if j == null: return
	var a: bool = j.siege != null and Voyage.k == 0 and places.any(func(i: int) -> bool: return jeu.sieges[i] == j.siege)
	if a != assis:
		assis = a; jeu.a_table = self if a else null if jeu.a_table == self else jeu.a_table; j.vise = a; j.p.visible = not a
		if a: var d := ici - (j.siege as Transform3D).origin; j.lacet = atan2(-d.x, -d.z); j.tangage = -.44 if not demi else -.53; pris = 0; _renflouer()
		_placer()
	if not assis: return
	j.vise = true; j.p.visible = false   # un choc ou une main tricheuse les remettait
	_camera(dt); if j.actif: _touches(dt)
func _camera(dt: float) -> void:
	var j := jeu.joueur; var s: Transform3D = j.siege; var d := ici - s.origin; var c := atan2(-d.x, -d.z); j.lacet = c + clampf(wrapf(j.lacet - c, -PI, PI), -1.15, 1.15); j.tangage = clampf(j.tangage, -1.0, .35); var b := Basis(Vector3.UP, j.lacet) * Basis(Vector3.RIGHT, j.tangage); d.y = 0; var ou := Vector3(s.origin.x, ici.y + .63, s.origin.z) + d.normalized() * .07
	j.cam.global_position = j.cam.global_position.lerp(ou, 1. - exp(-dt * 7.)); j.cam.global_basis = j.cam.global_basis.slerp(b, 1. - exp(-dt * 16.)).orthonormalized(); j.cam.fov = lerpf(j.cam.fov, 65., 1. - exp(-dt * 5.)); j.p.visible = j.cam.global_position.distance_to(ou) > .35
func libre() -> bool: return vue.is_empty()
func veut_chiffres() -> bool: return libre() or vue.get("prendre", 0) > 0
func _touches(dt: float) -> void:
	if Roue.ici != null and Roue.ici.ouverte or jeu.triche.occupe(): return
	if Input.is_action_just_pressed("tomber"): jeu.joueur.lever_du_siege(); return
	if libre():
		for i in choix.size(): if Input.is_action_just_pressed("n%d" % (i + 1)): demande.rpc_id(1, "lancer", i)
		return
	if vue.has("prendre") and vue.prendre > 0:
		var m: Array = []; for p: Dictionary in vue.p: if p.id == Reseau.moi(): m = p.main
		for i in m.size():
			if Input.is_action_just_pressed("n%d" % (i + 1)):
				var x := pris ^ 1 << i; var n := 0; for q in 5: n += x >> q & 1
				if n <= vue.prendre: pris = x; Son.bruit("carte", ici, .4); _placer()
	_repete -= dt; var v := int(Input.is_action_pressed("avancer")) - int(Input.is_action_pressed("reculer")); var h := int(Input.is_action_pressed("droite")) - int(Input.is_action_pressed("gauche"))
	if v == 0 and h == 0: _repete = 0.
	elif _repete <= 0.:
		_repete = .13 if Input.is_action_pressed("courir") else .19
		if vue.has("pari") and _tour:
			var d: Array = vue.dit; var q: int = pari[0] + v; var f: int = clampi(pari[1] + h, 2, 6)
			if q >= 1 and q <= d[2] and (q > d[0] or q == d[0] and f > d[1]): if pari != [q, f]: Son.bruit("cran", ici, .35); pari = [q, f]
		if vue.has("choix") and _tour: var c: Array = vue.choix; var n := clampi(montant + (v + h * 5) * int(c[2]), c[0], c[1]); if n != montant: Son.bruit("jeton", ici, .3); montant = n
	for a: Array in vue.get("act", []):
		if Input.is_action_just_pressed("choix%d" % a[1]):
			var n := 0
			match a[0]:
				"annoncer": n = pari[0] * 10 + pari[1]
				"relancer", "miser": n = montant
				"poser": n = pris; if pris == 0: Reseau.ici.dit.emit("Choisis d'abord une à trois cartes."); return
			demande.rpc_id(1, a[0], n); pris = 0; return
