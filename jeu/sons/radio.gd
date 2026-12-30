class_name Radio extends Node3D
## Un poste de musique : le juke-box du salon, ou l'enceinte qu'on emporte. Tout le monde entend la meme chose au meme moment, calee sur l'heure de l'hote.
const BPM := {"bluff": 112., "bossa": 96., "canape": 140., "cornichon": 96., "encore": 128., "flamant": 130., "glacons": 124., "lofi": 104.}
const DECALE := {"bluff": .445, "bossa": 0., "canape": .418, "cornichon": .01, "encore": .459, "flamant": .02, "glacons": .446, "lofi": .147}   # ou tombe le premier temps
const STATIONS := {"Fiesta": ["encore", "a0", "glacons", "a2", "cornichon", "a4", "flamant", "a6"], "Terrasse": ["bossa", "a1", "lofi", "a3", "canape", "a5", "bluff", "a7"]}
const NOMS := {"encore": "Encore un", "glacons": "Les glaçons", "cornichon": "Cornichon", "flamant": "Flamant rose", "bossa": "Bossa du bassin", "lofi": "Dernière lampe", "canape": "Gros canapé", "bluff": "Tu bluffes"}
var jeu: Jeu; var e := {"st": "", "t0": 0, "ou": Vector3.ZERO, "cap": 0., "port": 0, "tel": {}, "air": {}, "av": ""}; var mobile := false; var lecteur := AudioStreamPlayer3D.new(); var _objet: Node3D = null; var _seg := -1; var _flux := {}; var _recu := {}; var _morceau: AudioStream = null; var _num := -1; var _mem: Array[Node3D] = []; var _t := 0.0; var _coup := 0.0; static var telephone: Telephone = null; var _envoi := {}
func _init(j: Jeu, nom: String, ou: Vector3, m: bool) -> void:
	jeu = j; name = nom; mobile = m; e.ou = ou; e.cap = 1.9; e.st = "" if m else "Terrasse"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; Son.bus("Musique"); lecteur.bus = "Musique"; lecteur.unit_size = 4.6; lecteur.max_distance = 45.; lecteur.attenuation_filter_cutoff_hz = 5200.; lecteur.volume_db = -5.; add_child(lecteur)
	if mobile: _objet = Objets.enceinte(); add_child(_objet); for n: Node in _objet.find_children("membrane", "", true, false): _mem.append(n)
	_poser()
func _ici() -> Vector3:
	var g := jeu.qui(e.port) if e.port != 0 else null; return g.p.monde(g.p.P[g.p.N.poitrine]) if g != null else Voyage.ici(e.ou) + Vector3(0, .08, 0)
func _poser() -> void: if _objet != null and e.port == 0: _objet.global_transform = Transform3D(Basis(Vector3.UP, e.cap), Voyage.ici(e.ou)) if is_inside_tree() else Transform3D(Basis(Vector3.UP, e.cap), e.ou)
static func duree(n: String) -> float:
	if n.begins_with("a"): if n.length() == 2: return [4.5, 3.8, 5.0, 4.4, 4.3, 4.3, 4.2, 3.4][int(n[1])] + .4
	return {"bluff": 180., "bossa": 180., "canape": 150., "cornichon": 120., "encore": 150., "flamant": 120., "glacons": 195., "lofi": 180.}[n]
static func moment(st: String, ms: int) -> Array:   # [numero du morceau, secondes ecoulees]
	var l: Array = STATIONS[st]; var tot := 0.; for n: String in l: tot += duree(n)
	var t := fposmod(ms / 1000., tot); 
	for i in l.size():
		var d := duree(l[i]); if t < d: return [i, t]
		t -= d
	return [0, 0.]
func titre() -> String:
	if e.st == "": return ""
	if e.st == "tel": return "%s, %s" % [e.tel.get("titre", "?"), "au téléphone de " + Reseau.nom(e.tel.get("de", 0)) if not Reseau.seul() and e.tel.get("de") != Reseau.moi() else "sur ton téléphone"] if not e.tel.is_empty() else "Mon téléphone"
	if e.st == "air": return "%s, %s" % [e.air.titre if e.air.get("titre", "") != "" else "Musique", "sur l'iPhone de " + Reseau.nom(e.air.get("de", 0)) if not Reseau.seul() and e.air.get("de") != Reseau.moi() else "sur ton iPhone"]
	var n: String = STATIONS[e.st][moment(e.st, Reseau.horloge() - e.t0)[0]]; return "%s, %s" % [e.st, NOMS.get(n, "l'animateur")]

# ------------------------------------------------------------------ l'hote decide, tous suivent
@rpc("any_peer", "call_local", "reliable") func demande(a: String, v: Variant) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	match a:
		"suivant":
			var l := ["", "Fiesta", "Terrasse"] if mobile else ["Terrasse", "Fiesta", ""]
			if not e.tel.is_empty(): l.append("tel")
			if not e.air.is_empty(): l.append("air")
			e.st = l[(l.find(e.st) + 1) % l.size()]; if not e.st in ["tel", "air"]: e.t0 = Reseau.horloge() - (randi() % 4) * 100000
		"station": if v in ["", "Fiesta", "Terrasse"]: e.st = v; e.t0 = Reseau.horloge()
		"prendre": if mobile and e.port == 0 and not jeu.radios.any(func(r: Radio) -> bool: return r.e.port == id): e.port = id
		"poser":
			if e.port == id and v is Array and v.size() == 2 and v[0] is Vector3 and (v[0] as Vector3).is_finite() and (v[0] as Vector3).length() < Voyage.BORD: e.port = 0; e.ou = v[0]; e.cap = float(v[1])
		"tel": if v is Dictionary: e.tel = {"titre": Reseau.propre(str(v.get("titre", "")).left(60), "").left(60) if false else str(v.get("titre", "?")).left(60), "de": id, "n": int(v.get("n", 0)), "duree": clampf(float(v.get("duree", 0.)), 1., 7200.)}; e.st = "tel"; e.t0 = Reseau.horloge() + 300
		"air":   # l'iPhone de quelqu'un joue, ou change de morceau
			for r in jeu.radios: if r != self and r.e.st == "air": r.e.air = {}; r.e.st = r.e.av if STATIONS.has(r.e.av) else ""; r.e.t0 = Reseau.horloge(); r.etat.rpc(r.e.duplicate(true))   # un seul iPhone a la fois dans la villa
			if e.st != "air": e.av = e.st
			e.air = {"de": id, "titre": str(v).left(120)}; e.st = "air"
		"air_fin": if e.air.get("de") == id: e.air = {}; if e.st == "air": e.st = e.av if STATIONS.has(e.av) else ""; e.t0 = Reseau.horloge()
		"pause": if e.st == "tel" and e.tel.get("de") == id: e.st = ""
		"reprise": if not e.tel.is_empty() and e.tel.get("de") == id: e.st = "tel"
	etat.rpc(e.duplicate(true))
@rpc("authority", "call_local", "reliable") func etat(n: Dictionary) -> void:
	var a := e; e = n; if a.port != e.port: Son.bruit("tissu", _ici(), .5); if e.port == 0: Son.bruit("verre_pose", _ici(), .6)
	if a.st != e.st: Son.bruit("cran", _ici(), .5); _seg = -1; lecteur.stop()
	if e.st == "air" and (a.st != "air" or a.air.get("titre") != e.air.get("titre")) and e.air.get("titre", "") != "" and jeu.joueur != null and jeu.joueur.global_position.distance_to(_ici()) < 16.: Reseau.ici.dit.emit(e.air.titre)
	if a.st == "air" and (e.st != "air" or a.air.get("de") != e.air.get("de")) and Airplay.ici != null and Airplay.ici.radio == self:
		if a.air.get("de") == Reseau.moi(): Airplay.ici.quitte()
		else: Airplay.ici.oublier()
	jeu.porte = 1 if jeu.radios.any(func(r: Radio) -> bool: return r.e.port == Reseau.moi()) else 0; _poser()
func lacher(id: int) -> void:
	var n := e.duplicate(true); if n.air.get("de") != id and n.port != id: return
	if n.air.get("de") == id:
		n.air = {}
		if n.st == "air": n.st = n.av if STATIONS.has(n.av) else ""; n.t0 = Reseau.horloge()
	if n.port == id:
		var g := jeu.qui(id); n.port = 0
		if g != null: n.ou = Voyage.carte(Vector3(g.global_position.x, _sol(g.global_position), g.global_position.z))
	etat.rpc(n)
func _sol(q: Vector3) -> float:
	var r := PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.25, 0), q + Vector3(0, -1.2, 0), 1); var h := get_world_3d().direct_space_state.intersect_ray(r); return h.position.y if not h.is_empty() else q.y
func offres(q: Vector3) -> Array:
	if e.port == Reseau.moi(): var g := jeu.joueur; var ou := q + g.p.global_basis.orthonormalized().z * (g.epais + .22); ou.y = _sol(ou); return [.9, Vector3.INF, [["utiliser", "Poser l'enceinte", func() -> void: demande.rpc_id(1, "poser", [Voyage.carte(ou), g.cap])], ["choix2", _suite(), func() -> void: demande.rpc_id(1, "suivant", 0)]]]
	if e.port != 0: return []
	var mien: bool = e.st == "air" and e.air.get("de") == Reseau.moi() and Airplay.ici != null; var ici := Voyage.ici(e.ou); var d := Vector2(q.x - ici.x, q.z - ici.z).length(); if d > 1.3 or absf(q.y - ici.y) > 2.5: return []
	var l := [["utiliser", "Morceau suivant", Airplay.ici.commande.bind("suivant")]] if mien else [["utiliser", _suite(), func() -> void: demande.rpc_id(1, "suivant", 0)]]; if mobile: l.append(["choix2", "Emporter l'enceinte", func() -> void: demande.rpc_id(1, "prendre", 0)])
	l.append(["choix3", "Couper l'iPhone", func() -> void: demande.rpc_id(1, "station", "")] if mien else ["choix3", "Relier mon téléphone", func() -> void: relier()]); return [d, ici + Vector3(0, .30, 0), l]
@rpc("any_peer", "call_remote", "unreliable", 6) func serre(b: PackedByteArray) -> void:   # le son de l'iPhone d'un ami, serre
	if e.st != "air" or multiplayer.get_remote_sender_id() != e.air.get("de") or b.size() > 4000 or Reglages.d.direct or Airplay.ici == null: return
	Airplay.ici.deplier(self, b)
func _suite() -> String: return "Allumer la musique" if e.st == "" else "Changer (%s)" % ("mon téléphone" if e.st == "tel" else "l'iPhone" if e.st == "air" else e.st)
func relier() -> void:
	if telephone == null: telephone = Telephone.new(); jeu.add_child(telephone)
	telephone.ouvrir(self); if Airplay.ici != null: Airplay.ici.montrer(self)

# ------------------------------------------------------------------ la musique d'un telephone : envoyee aux amis par petits paquets
func diffuser(b: PackedByteArray, titre_: String, genre: String) -> bool:   # vient du telephone relie a cette machine
	var f := lire(b, genre); if f == null: return false
	var n := randi() & 0x7FFFFFFF; _morceau = f; _num = n; demande.rpc_id(1, "tel", {"titre": titre_, "n": n, "duree": f.get_length()}); _garde = {"b": b, "i": 0, "n": n, "g": genre}; _retard.clear(); _envoi = _garde.duplicate() if not Reseau.seul() else {}; return true
var _bas := 0.; var _garde := {}; var _retard := []   # le dernier morceau envoye, et ceux qui sont arrives apres : ils le recoivent aussi
func nouveau(id: int) -> void: if not _garde.is_empty() and e.tel.get("n") == _garde.n: _retard.append(id)
static func lire(b: PackedByteArray, genre: String) -> AudioStream:
	if b.size() < 512: return null
	if genre == "mp3": var m := AudioStreamMP3.load_from_buffer(b); return m if m != null and m.get_length() > .5 else null
	var w := AudioStreamWAV.load_from_buffer(b, {"compress/mode": 2}); return w if w != null and w.get_length() > .5 else null
@rpc("any_peer", "call_remote", "reliable", 5) func morceau(n: int, i: int, tot: int, genre: String, b: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id(); if tot < 1 or tot > 2000 or b.size() > 16384 or i < 0 or i >= tot: return
	if i == 0: _recu = {"id": id, "n": n, "b": PackedByteArray(), "i": 0}
	if _recu.is_empty() or _recu.id != id or _recu.n != n or _recu.i != i: return
	_recu.b.append_array(b); _recu.i += 1
	if genre == "mp3" and _recu.i in [24, 64, 160, 400, 1000] and i + 1 < tot:   # on commence sur le debut deja arrive, la suite prend le relais
		_morceau = lire(_recu.b, genre); _num = n; _seg = -1
	if _recu.i == tot: _morceau = lire(_recu.b, genre); _num = n; _recu = {}; _seg = -1
func _pousser(dt: float) -> void:
	if _envoi.is_empty() and not _retard.is_empty(): var q: int = _retard.pop_front(); if Reseau.ici.membres.has(q) and not _garde.is_empty() and e.tel.get("n") == _garde.n: _envoi = _garde.duplicate(); _envoi.i = 0; _envoi.a = q
	if _envoi.is_empty(): return
	if _envoi.get("a", 0) != 0 and not Reseau.ici.membres.has(_envoi.a): _envoi = {}; return
	_envoi.t = _envoi.get("t", 0.) + dt * 14.   # environ 220 Ko par seconde : la voix et les positions gardent la priorite
	var b: PackedByteArray = _envoi.b; var tot := ceili(b.size() / 16384.)
	while _envoi.t >= 1. and _envoi.i < tot: _envoi.t -= 1.; morceau.rpc_id(_envoi.get("a", 0), _envoi.n, _envoi.i, tot, _envoi.g, b.slice(_envoi.i * 16384, (_envoi.i + 1) * 16384)); _envoi.i += 1
	if _envoi.i >= tot: _envoi = {}

func _process(dt: float) -> void:
	_pousser(dt); var q := _ici(); lecteur.global_position = q; _bas = lerpf(_bas, Tele.fort, 1. - exp(-dt * 3.)); lecteur.volume_db = -5. + linear_to_db(1. - .94 * _bas)   # la musique s'efface sous le film
	if _objet != null and e.port != 0:   # sous le bras, contre la hanche
		var g := jeu.qui(e.port)
		if g != null and g.p.chute == null: var b := g.p.global_basis.orthonormalized(); var L: float = (g.p.la + g.p.lb) * g.p.ech; var o: Vector3 = g.p.monde(g.p.P[g.p.N.dos]) - b.x * (g.large + .02) + b.z * .05; _objet.global_transform = Transform3D(Basis(b.z * -1., b.y, b.x), o - Vector3(0, .05, 0)); if g.p.geste == 0 and g == jeu.joueur and jeu.mains.verre == null or g is Invite and (g as Invite).mains.verre == null: g.p.buts.D = {"pos": o + Vector3(0, .075, 0) - b.x * .02, "doigts": b.z, "pouce": Vector3.UP, "w": 1., "serre": .8}
	if e.st == "":
		if lecteur.playing: lecteur.stop()
	else: _jouer(dt)
	if not _mem.is_empty():   # les membranes battent avec le son
		var n := clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Musique"), 0)) * 1.6, 0., 1.) if lecteur.playing else 0.; _coup = maxf(n, _coup - dt * 6.); for m in _mem: m.position.y = .0045 * _coup
func _jouer(dt: float) -> void:
	_t -= dt; var i := 0; var t := 0.; var f: AudioStream = null
	if e.st == "air":
		if Airplay.ici == null or e.air.get("de") != Reseau.moi() and Reglages.d.direct: return
		if lecteur.stream != Airplay.ici.flux or not lecteur.playing: Airplay.ici.radio = self; lecteur.stream = Airplay.ici.flux; lecteur.play()
		return
	if e.st == "tel":
		t = (Reseau.horloge() - e.t0) / 1000.; f = _morceau if _num == e.tel.get("n", -2) and not Reglages.d.direct else null; if f == null or t < 0. or t > f.get_length() - .1: if lecteur.playing and _seg != 0: lecteur.stop() 
		if f == null or t < 0. or t > f.get_length() - .1: return
	else:
		var m := moment(e.st, Reseau.horloge() - e.t0); i = m[0]; t = m[1]; var n: String = STATIONS[e.st][i]; if t > duree(n) - .35 and n.length() == 2: return
		if not _flux.has(n): _flux = {n: load("res://sons/animateur/annonce%s.ogg" % n[1] if n.length() == 2 else "res://sons/radio/%s.ogg" % n)}
		f = _flux[n]; if BPM.has(n) and jeu.joueur != null and jeu.joueur.global_position.distance_to(_ici()) < 14.: var v: float = BPM[n] / 60. * (1. if BPM[n] < 135. else .5); Perso.cadence = v; Perso.mesure = (t - DECALE[n]) * v; Perso.battu = Engine.get_process_frames()
	if _seg != i or not lecteur.playing: _seg = i; lecteur.stream = f; lecteur.play(t); _t = 2.
	elif _t < 0.: _t = 2.; if absf(lecteur.get_playback_position() - t) > .22: lecteur.seek(t)
