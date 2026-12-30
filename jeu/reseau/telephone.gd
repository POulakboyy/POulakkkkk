class_name Telephone extends Node
## Le telephone relie a l'enceinte : le jeu ouvre une petite page sur le Wi-Fi de la maison, protegee par un mot au hasard dans l'adresse. Rien ne sort du reseau local.
const PORT := 24580; const MAXI := 30 * 1024 * 1024
var radio: Radio; var serveur := TCPServer.new(); var adresse := ""; var mot := ""; var _c: Array[Dictionary] = []; var montre := 0.0; var image: ImageTexture = null; var relie := false
func _ready() -> void: set_process(false)
func ouvrir(r: Radio) -> void:
	radio = r; montre = 120.
	if serveur.is_listening(): return
	for i in 8:
		if serveur.listen(PORT + i) == OK:
			for k in 6: mot += "abcdefghjkmnpqrstuvwxyz23456789"[randi() % 31]
			adresse = "http://%s:%d/%s" % [Reseau.adresse_locale(), PORT + i, mot]; image = ImageTexture.create_from_image(Qr.faire(adresse)); set_process(true); return
	montre = 0.; Reseau.ici.dit.emit("Impossible d'ouvrir la page du téléphone sur ce PC.")
func fermer() -> void: montre = 0.
func _process(dt: float) -> void:
	montre = maxf(montre - dt, 0.); while serveur.is_connection_available(): var s := serveur.take_connection(); s.set_no_delay(true); if _c.size() < 8: _c.append({"s": s, "b": PackedByteArray(), "t": 0., "tete": -1, "long": 0})
	for c in _c: _lire(c, dt)
	_c = _c.filter(func(c: Dictionary) -> bool: return c.s != null)
func _lire(c: Dictionary, dt: float) -> void:
	var s: StreamPeerTCP = c.s; s.poll(); c.t += dt; var n := s.get_available_bytes()
	if n > 0: var r := s.get_partial_data(mini(n, 1 << 20)); c.b.append_array(r[1]); c.t = 0.
	elif s.get_status() != StreamPeerTCP.STATUS_CONNECTED or c.t > 12.: s.disconnect_from_host(); c.s = null; return
	if c.tete < 0:
		var i := _fin(c.b); if i < 0: if c.b.size() > 16384: _repondre(c, 431, "")
		if i < 0: return
		c.tete = i + 4; c.h = (c.b.slice(0, i) as PackedByteArray).get_string_from_utf8().split("\r\n"); c.long = 0
		for l: String in c.h: if l.to_lower().begins_with("content-length:"): c.long = l.substr(15).strip_edges().to_int()
		if c.long < 0 or c.long > MAXI: _repondre(c, 413, "Trop gros : 30 Mo au plus."); return
	if c.b.size() < c.tete + c.long: return
	var p: PackedStringArray = (c.h[0] as String).split(" "); if p.size() < 2 or not p[1].begins_with("/" + mot): _repondre(c, 404, ""); return
	_route(c, p[0], p[1].substr(mot.length() + 1), c.b.slice(c.tete, c.tete + c.long))
static func _fin(b: PackedByteArray) -> int:
	var i := b.find(13); while i >= 0 and i + 3 < b.size():
		if b[i + 1] == 10 and b[i + 2] == 13 and b[i + 3] == 10: return i
		i = b.find(13, i + 1)
	return -1
func _route(c: Dictionary, _m: String, ch: String, corps: PackedByteArray) -> void:
	if not relie: relie = true; montre = minf(montre, 1.2); Reseau.ici.dit.emit("Téléphone relié. À toi la musique et l'écran.")
	var q := {}; for x in ch.get_slice("?", 1).split("&") if ch.contains("?") else PackedStringArray(): q[x.get_slice("=", 0)] = x.get_slice("=", 1).uri_decode()
	match ch.get_slice("?", 0).trim_prefix("/"):
		"": _repondre(c, 200, FileAccess.get_file_as_string("res://reseau/telephone.html"), "text/html; charset=utf-8")
		"tele": var ok: bool = radio.jeu.tele.mettre(corps.get_string_from_utf8().left(1600)); _repondre(c, 200 if ok else 415, "ok" if ok else "Ce n'est pas l'adresse d'une page web.")
		"telecom":
			match str(q.get("c")):
				"pause": radio.jeu.tele._pause()
				"moins", "plus": radio.jeu.tele._sauter(-10. if q.c == "moins" else 10.)
				"off": radio.jeu.tele.demander("eteindre")
			_repondre(c, 200, "ok")
		"etat": _repondre(c, 200, JSON.stringify({"titre": radio.titre(), "st": radio.e.st, "vol": Reglages.d.musique, "ou": "l'enceinte" if radio.mobile else "le juke-box", "tel": radio.e.tel.get("titre", ""), "tele": radio.jeu.tele.e.nom if radio.jeu.tele.e.nom != "" else ("allumé" if radio.jeu.tele.e.url != "" else ""), "air": Airplay.ici.nom if Airplay.ici != null and Airplay.ici.visible_ else ""}), "application/json")
		"cmd":
			match str(q.get("c")):
				"vol": Reglages.d.musique = clampi(int(q.get("v", "5")), 0, 10); Reglages.appliquer(get_viewport(), null); Reglages.ecrire()
				"pause", "reprise": radio.demande.rpc_id(1, q.c, 0)
				"station": radio.demande.rpc_id(1, "station", str(q.get("v", "")))
			_repondre(c, 200, "ok")
		"musique": var ok := radio.diffuser(corps, str(q.get("titre", "Sans titre")), "mp3" if q.get("g") == "mp3" else "wav"); _repondre(c, 200 if ok else 415, "ok" if ok else "Ce fichier ne se lit pas."); if ok: Reseau.ici.dit.emit("%s, depuis ton téléphone." % str(q.get("titre", "Sans titre")).left(40))
		_: _repondre(c, 404, "")
func _repondre(c: Dictionary, code: int, t: String, genre := "text/plain; charset=utf-8") -> void:
	var b := t.to_utf8_buffer(); var s: StreamPeerTCP = c.s; s.put_data(("HTTP/1.1 %d OK\r\nContent-Type: %s\r\nContent-Length: %d\r\nConnection: close\r\nCache-Control: no-store\r\n\r\n" % [code, genre, b.size()]).to_utf8_buffer() + b); s.disconnect_from_host.call_deferred(); c.s = null
func _exit_tree() -> void: serveur.stop()
