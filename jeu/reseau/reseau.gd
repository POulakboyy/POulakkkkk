class_name Reseau extends Node
## La soiree a plusieurs. Celui qui invite heberge ; les autres entrent avec un code de huit lettres. Tout passe par ce noeud, on pourra changer de transport (Steam) sans toucher au reste.
const PORT := 24545; const PORT_LOCAL := 24555; const VERSION := 10; const PLACES := 8; const LETTRES := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
static var ici: Reseau = null
signal arrivee(id: int)
signal depart(id: int, nom: String)
signal entre
signal coupe(raison: String)
signal dit(texte: String)
signal code_pret
var jeu: Jeu; var membres := {}; var code := ""; var code_local := ""; var heberge := false; var en_ligne := false; var ouvert := false; var _port := PORT; var _upnp: Thread = null; var _boite: UPNP = null; var _ecoute := PacketPeerUDP.new(); var _t := 0.0; var _pouls := 0.0; var _avance := 0; var _rtt := 9999; var _essai := 0; var _ferme := false

func _init(j: Jeu) -> void: jeu = j; name = "Reseau"; ici = self; process_priority = 5
func _ready() -> void:
	multiplayer.peer_connected.connect(_sans_frein)
	var m := multiplayer; m.connected_to_server.connect(func() -> void: _essai += 1; bonjour.rpc_id(1, VERSION, profil())); m.connection_failed.connect(func() -> void: _echec("Personne ne répond à ce code.")); m.server_disconnected.connect(func() -> void: _echec("La soirée est finie : l'hôte est parti.")); m.peer_disconnected.connect(_parti)

static func moi() -> int: return ici.multiplayer.get_unique_id() if ici != null and ici.en_ligne else 1
static func seul() -> bool: return ici == null or ici.membres.size() < 2
static func maitre() -> bool: return ici == null or not ici.en_ligne or ici.heberge   # cette machine tient la verite des parties
func bourse() -> void: if en_ligne: ma_bourse.rpc(int(Carnet.d.jetons))
@rpc("any_peer", "call_local", "reliable") func ma_bourse(n: int) -> void: var id := multiplayer.get_remote_sender_id(); if membres.has(id): membres[id].jetons = clampi(n, 0, 99999999)
static func nom(id: int) -> String: return ici.membres[id].nom if ici != null and ici.membres.has(id) else propre(Reglages.d.prenom, Reglages.d.animal) if id == moi() else "?"
func _sans_frein(id: int) -> void:   # ENet jette de lui-meme jusqu'a 95 % des positions quand le temps de reponse varie (petit PC, Wi-Fi) : les amis se figeaient
	var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer; var q: ENetPacketPeer = p.get_peer(id) if p != null else null; if q != null: q.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)
static func horloge() -> int: return Time.get_ticks_msec() + (ici._avance if ici != null else 0)   # la meme heure pour tous, celle de l'hote
func profil() -> Dictionary: var e: String = jeu.joueur.p.espece if jeu.joueur != null else Reglages.d.animal; var t: Variant = Reglages.d.tenue.get(e); return {"klaxon": Carnet.d.klaxon, "neon": Carnet.d.neon, "monture": Catalogue.au_choix(int(Reglages.d.engin)), "peinture": int(Carnet.d.peintures.get(0, 0)), "adresse": int(Reglages.d.adresse), "maison": {"o": jeu.maison.chez_moi().o, "c": Carnet.d.couleurs.duplicate()} if jeu.maison != null else {}, "nom": propre(Reglages.d.prenom, e), "animal": e, "pieces": (t[0] if t != null else Perso.TENUES[e][0]), "teintes": (t[1] if t != null else Perso.TENUES[e][1]), "jetons": Carnet.d.jetons}
static func propre(n: String, e := "lapin") -> String:
	var r := ""
	for c in n.strip_edges(): if c.unicode_at(0) >= 32 and r.length() < 14: r += c
	return r if r != "" else {"ours": "Ours", "chat": "Chat", "lapin": "Lapin", "cochon": "Cochon", "canard": "Canard"}.get(e, "Invité")
static func accessoires(p: Dictionary) -> Dictionary:
	var r := {"klaxon": "", "neon": ""}; for x: Array in Catalogue.ENGINS: if r.has(x[0]) and str(p.get(x[0], "")) == str(x[1]): r[x[0]] = x[1]
	return r
static func verifier(p: Dictionary) -> Dictionary:   # ce que dit un invite n'est jamais pris tel quel
	var e: String = str(p.get("animal", "lapin")); e = e if Marcheur.TRAITS.has(e) else "lapin"; var l := []; var c := {}
	for x: Variant in (p.get("pieces", []) if p.get("pieces") is Array else []): if (ModelePerso.lire(e).infos.pieces.has(str(x)) or Coffre.LISTE.has(str(x))) and l.size() < 14: l.append(str(x))
	if p.get("teintes") is Dictionary: for k: Variant in p.teintes: if Perso.COULEURS.has(str(k)) and Color.html_is_valid(str(p.teintes[k])): c[str(k)] = str(p.teintes[k])
	var a := accessoires(p); return {"klaxon": a.klaxon, "neon": a.neon, "monture": str(p.get("monture", "")) if Vehicule.TYPES.has(str(p.get("monture", ""))) else "voiture", "peinture": clampi(int(p.get("peinture", 0)), 0, 99), "adresse": clampi(int(p.get("adresse", 0)), 0, Voyage.ORDRE.size()), "site": 0, "maison": Maison.verifier(p.get("maison")), "nom": propre(str(p.get("nom", "")), e), "animal": e, "pieces": l if not l.is_empty() else Perso.TENUES[e][0], "teintes": c, "jetons": clampi(int(p.get("jetons", 0)), 0, 99999999)}

# ------------------------------------------------------------------ code d'invitation : adresse et porte, avec une cle de controle contre les fautes de frappe
static func _cle(v: int) -> int:   # une lettre fausse ou deux lettres inversees changent toujours le reste
	var k := 5
	for i in 7: k += (i + 2) * (v >> 5 * i & 31)
	return k % 31
static func vers_code(ip: String, porte: int) -> String:
	var v := 0
	for x in ip.split("."): v = v << 8 | int(x)
	v = (v << 3 | (porte - PORT & 7)) ^ 0x2D3C96E1B; var s := LETTRES[_cle(v)]
	for i in 7: s = LETTRES[v & 31] + s; v >>= 5
	return s
static func depuis_code(c: String) -> Array:   # [adresse, porte] ou []
	c = c.to_upper().replace(" ", "").replace("-", ""); if c.length() != 8: return []
	var v := 0
	for x in c:
		var i := LETTRES.find(x); if i < 0: return []
		v = v << 5 | i
	var k := v & 31; v >>= 5; if _cle(v) != k: return []
	v ^= 0x2D3C96E1B; var porte := PORT + (v & 7); v >>= 3; return ["%d.%d.%d.%d" % [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255], porte]
static func joli(c: String) -> String: return c.left(4) + "-" + c.right(4) if c.length() == 8 else c
static func adresse_locale() -> String:
	var bon := "127.0.0.1"
	for a in IP.get_local_addresses():
		if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254"): continue
		if a.begins_with("192.168.") or a.begins_with("10."): return a
		bon = a
	return bon

# ------------------------------------------------------------------ inviter
func heberger() -> bool:
	quitter(); var p := ENetMultiplayerPeer.new(); var e := ERR_CANT_CREATE
	for i in 8:
		_port = PORT + i; e = p.create_server(_port, PLACES - 1)
		if e == OK: break
	if e != OK: dit.emit("Impossible d'ouvrir la porte : une autre partie tourne déjà ?"); return false
	p.host.compress(ENetConnection.COMPRESS_RANGE_CODER); multiplayer.multiplayer_peer = p; heberge = true; en_ligne = true; ouvert = false; membres = {1: verifier(profil())}; code_local = vers_code(adresse_locale(), _port); code = code_local; _ecoute = PacketPeerUDP.new(); _ecoute.bind(PORT_LOCAL); _ferme = false
	if not OS.get_cmdline_user_args().has("--sans-box"): var th := Thread.new(); _fils.append(th); th.start(_ouvrir.bind(_port, th))
	code_pret.emit(); entre.emit(); return true
var _fils: Array[Thread] = []
func _ouvrir(porte: int, th: Thread) -> void:   # demande a la box de laisser entrer les amis ; peut prendre quelques secondes
	var u := UPNP.new(); var ip := ""
	if u.discover(2500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() != null and u.get_gateway().is_valid_gateway() and u.add_port_mapping(porte, porte, "Chez toi", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS: ip = u.query_external_address()
	_ouverte.call_deferred(u, ip, porte, th)
func _ouverte(u: UPNP, ip: String, porte: int, th: Thread) -> void:   # une soiree fermee puis rouverte pendant la recherche ne se melange pas
	th.wait_to_finish(); _fils.erase(th)
	if not heberge or _ferme or porte != _port:
		if ip != "": u.delete_port_mapping(porte, "UDP")
		return
	var x := ip.split("."); var prive := x.size() != 4 or ip.begins_with("10.") or ip.begins_with("192.168.") or ip.begins_with("0.") or (x[0] == "100" and int(x[1]) >= 64 and int(x[1]) < 128) or (x[0] == "172" and int(x[1]) >= 16 and int(x[1]) < 32)
	if ip != "" and not prive: _boite = u; ouvert = true; code = vers_code(ip, _port); dit.emit("Porte ouverte : ton code marche depuis n'importe où.")
	else: dit.emit("Ta box n'a pas ouvert la porte. Le code marche sur ton Wi-Fi ; pour l'extérieur, ouvre le port UDP %d sur la box." % _port)
	code_pret.emit()

# ------------------------------------------------------------------ rejoindre
func rejoindre(c: String) -> void:
	var a := depuis_code(c)
	if a.is_empty(): coupe.emit("Ce code n'existe pas, vérifie les lettres."); return
	quitter(); _essai += 1; var n := _essai; var ip: String = a[0]; var porte: int = a[1]; var s := c.to_upper().replace("-", "").replace(" ", ""); var u := PacketPeerUDP.new(); u.set_broadcast_enabled(true); u.bind(0)   # d'abord sur le meme Wi-Fi : l'hote y repond lui-meme
	for i in 5:
		for d: String in ["255.255.255.255", "127.0.0.1"]: u.set_dest_address(d, PORT_LOCAL); u.put_packet(("CHEZTOI?" + s).to_utf8_buffer())
		await get_tree().create_timer(.12).timeout
		if u.get_available_packet_count() > 0 and u.get_packet().get_string_from_utf8() == "CHEZTOI!" + s: ip = u.get_packet_ip(); break
	u.close(); if n != _essai: return
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, porte) != OK: coupe.emit("Impossible d'appeler cette adresse."); return
	p.host.compress(ENetConnection.COMPRESS_RANGE_CODER); multiplayer.multiplayer_peer = p; en_ligne = true; heberge = false; code = s; get_tree().create_timer(9.).timeout.connect(func() -> void: if n == _essai: _echec("Personne ne répond. L'hôte doit laisser son jeu ouvert, et sa box doit laisser passer."))
func _echec(raison: String) -> void:
	if en_ligne: quitter(); coupe.emit(raison)
func quitter() -> void:
	var etait := en_ligne; _essai += 1
	for id: int in membres.keys(): if jeu.invites.has(id): jeu.partir(id)   # la ligne peut deja etre coupee : on ne demande plus son numero
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); en_ligne = false; heberge = false; ouvert = false; membres = {}; code = ""; _avance = 0; _rtt = 9999; _ecoute.close(); _ferme = true
	if etait and jeu.is_inside_tree(): jeu.remettre(); jeu.revenir_si_seul()
	if _boite != null: _boite.delete_port_mapping(_port, "UDP"); _boite = null
func _exit_tree() -> void: quitter(); for th in _fils: th.wait_to_finish()

@rpc("any_peer", "reliable") func bonjour(v: int, p: Dictionary) -> void:
	if not heberge: return
	var id := multiplayer.get_remote_sender_id()
	if v != VERSION: refus.rpc_id(id, "Vos versions du jeu sont différentes : prenez la même."); return
	if membres.has(id): return
	membres[id] = verifier(p); membres[id].site = _loger(membres[id].adresse); bienvenue.rpc_id(id, membres, jeu.etat_complet(), horloge())
	for x: int in membres: if x != id and x != 1: arrive.rpc_id(x, id, membres[id])
	_accueille(id); jeu.garage.faire_venir(id, membres[id].monture)
func _loger(veut: int) -> int:   # la maison demandee si elle est libre, sinon la plus proche
	var pris := membres.values().map(func(m: Dictionary) -> int: return int(m.get("site", 0)))
	for s: int in [veut] + Voyage.ORDRE: if s > 0 and not s in pris: return s
	return 0
@rpc("authority", "call_local", "reliable") func annonce(t: String) -> void: dit.emit(t)
@rpc("authority", "reliable") func refus(raison: String) -> void: _echec(raison)
@rpc("authority", "reliable") func bienvenue(l: Dictionary, monde: Dictionary, h: int) -> void:
	_avance = h - Time.get_ticks_msec(); membres = l; jeu.renvoyer_les_habitues()
	for id: int in l: if id != moi(): jeu.accueillir(id, l[id]); arrivee.emit(id)
	jeu.recevoir_etat(monde); entre.emit()
@rpc("authority", "reliable") func arrive(id: int, p: Dictionary) -> void: membres[id] = p; _accueille(id)
func _accueille(id: int) -> void: jeu.renvoyer_les_habitues(); jeu.accueillir(id, membres[id]); arrivee.emit(id); dit.emit("%s est en route." % membres[id].nom)
func _parti(id: int) -> void:
	if not membres.has(id): return
	var n: String = membres[id].nom; var s := int(membres[id].get("site", 0)); membres.erase(id)
	if heberge:   # ce qu'il portait tombe la ou il etait
		for r in jeu.radios: r.lacher(id)
		jeu.armes.lacher(id)
	jeu.partir(id); jeu.garage.ranger.call_deferred(s); depart.emit(id, n); dit.emit("%s s'en va." % n)
	if heberge: jeu.table_partie(id)
@rpc("any_peer", "reliable") func change(p: Dictionary) -> void:   # nouvelle tenue en cours de soiree
	var id := multiplayer.get_remote_sender_id(); if membres.has(id): var s: int = membres[id].site; membres[id] = verifier(p); membres[id].site = s; jeu.partir(id, true); jeu.accueillir(id, membres[id])
func me_presenter() -> void: if en_ligne: var s := int(membres[moi()].get("site", 0)) if membres.has(moi()) else 0; membres[moi()] = verifier(profil()); membres[moi()].site = s; change.rpc(profil())

# ------------------------------------------------------------------ battement : heure commune et positions
@rpc("any_peer", "call_remote", "unreliable", 2) func ping(t: int) -> void: if heberge: pong.rpc_id(multiplayer.get_remote_sender_id(), t, horloge())
@rpc("authority", "call_remote", "unreliable", 2) func pong(t: int, h: int) -> void:
	var r := Time.get_ticks_msec() - t; if r <= _rtt + 6: _rtt = r; _avance = h + r / 2 - Time.get_ticks_msec()
	_rtt = mini(_rtt + 2, 9999)
@rpc("any_peer", "call_remote", "unreliable_ordered", 1) func pose(b: PackedByteArray) -> void:
	var g: Invite = jeu.invites.get(multiplayer.get_remote_sender_id()); if g != null and b.size() == Invite.TAILLE: g.recevoir(b)
func _process(dt: float) -> void:
	if not en_ligne: return
	if heberge:
		while _ecoute.is_bound() and _ecoute.get_available_packet_count() > 0:
			var s := _ecoute.get_packet().get_string_from_utf8(); if s == "CHEZTOI?" + code or s == "CHEZTOI?" + code_local: _ecoute.set_dest_address(_ecoute.get_packet_ip(), _ecoute.get_packet_port()); _ecoute.put_packet(("CHEZTOI!" + s.right(8)).to_utf8_buffer())
	elif membres.has(moi()): _pouls -= dt; if _pouls < 0.: _pouls = 1.5 if _rtt < 9000 else .2; ping.rpc_id(1, Time.get_ticks_msec())
	if membres.size() < 2 or jeu.joueur == null: return
	_t -= dt
	if _t < 0.: _t = maxf(_t + .04, -.04); pose.rpc(Invite.decrire(jeu))

# ------------------------------------------------------------------ gestes entre joueurs
@rpc("any_peer", "reliable") func bouscule(v: Vector3, fort: bool, tombe: bool) -> void:
	var j := jeu.joueur; if j == null or not v.is_finite() or j.siege != null or j.monture != null or jeu.au_billard: return
	v = v.limit_length(7.)
	if tombe:
		if j.p.chute == null: j.p.tomber(v, v.cross(Vector3.UP) * -.8); Son.bruit("bousculade", j.global_position, .9); jeu.repris(multiplayer.get_remote_sender_id())
	else: j.pousse(v, fort)
