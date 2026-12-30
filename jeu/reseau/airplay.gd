class_name Airplay extends Node
## La musique d'un iPhone, par AirPlay : l'enceinte du jeu apparait dans la liste du telephone comme une vraie. Le travail est fait par un petit programme pose a cote du jeu (enceinte.exe) ; sans lui, tout le reste marche.
## Chez les amis, le meme programme ne se montre pas : il ne fait que deplier le son qu'on leur envoie.
const HZ := 48000; const MAXI := 1 << 20
static var ici: Airplay = null
var radio: Radio = null; var etat := ""; var infos := {"titre": "", "artiste": ""}; var flux := AudioStreamGenerator.new(); var visible_ := false; var nom := ""
var _srv := TCPServer.new(); var _l: StreamPeerTCP = null; var _mot := ""; var _b := PackedByteArray(); var _pid := -1; var _ok := false; var _file := PackedVector2Array(); var _lance := false; var _cap := 0; var _t := 0.; var _der := 0; var _essais := 0; var _attente: Array[PackedByteArray] = []; var _tait := 0; var _ferme := 0.; var recus := 0
func _init() -> void: ici = self; flux.mix_rate = HZ; flux.buffer_length = .7; process_mode = PROCESS_MODE_ALWAYS
static func programme() -> String:
	var t := OS.get_environment("CHEZTOI_ENCEINTE"); if t != "": return t if FileAccess.file_exists(t) else ""
	var p := OS.get_executable_path().get_base_dir() + ("/enceinte.exe" if OS.get_name() == "Windows" else "/enceinte"); return p if FileAccess.file_exists(p) else ""
static func de(p: String) -> String: return "Enceinte d'" + p if p != "" and p.left(1).to_lower() in "aeiouyàâéèêëîïôöûü" else "Enceinte de " + p

# ------------------------------------------------------------------ le programme : lance au besoin, ferme avec la ligne
func _marche() -> bool:
	if _l != null or _pid > 0: return true
	var p := programme(); if p == "" or _essais > 3: return false
	if _srv.listen(0, "127.0.0.1") != OK: return false
	_mot = ""; for k in 24: _mot += "abcdefghjkmnpqrstuvwxyz23456789"[randi() % 31]
	_essais += 1; _pid = OS.create_process(p, [str(_srv.get_local_port()), _mot]); _t = 0.; if _pid <= 0: _srv.stop(); return false
	return true
func montrer(r: Radio) -> bool:   # l'enceinte apparait sur l'iPhone
	radio = r; if visible_: return true
	if not _marche(): return false
	if Reglages.d.mac == "": Reglages.d.mac = "02:%02x:%02x:%02x:%02x:%02x" % [randi() % 256, randi() % 256, randi() % 256, randi() % 256, randi() % 256]
	Reglages.d.airplay = 1; Reglages.ecrire(); visible_ = true; nom = de(Reglages.d.prenom if Reglages.d.prenom != "" else "la villa")
	_dire("N", (nom + "\n" + Reglages.d.mac).to_utf8_buffer()); return true
func cacher() -> void: if visible_: visible_ = false; _dire("X")
func commande(c: String) -> void: _dire("C", c.to_utf8_buffer())
func _dire(g: String, b := PackedByteArray()) -> void:
	var m := PackedByteArray(); m.resize(5); m[0] = g.unicode_at(0); m.encode_u32(1, b.size()); m.append_array(b)
	if _ok: _l.put_data(m)
	elif _attente.size() < 60: _attente.append(m)
func _couper() -> void:   # la ligne fermee, le programme s'arrete de lui-meme
	if _l != null: _l.disconnect_from_host()
	_l = null; _ok = false; _b.clear(); _srv.stop(); _pid = -1; visible_ = false; _attente.clear(); _vider(); if etat != "": etat = ""; _fini()
func _exit_tree() -> void: _couper(); if ici == self: ici = null
func _process(dt: float) -> void:
	if _pid > 0 and _l == null:
		_t += dt; if _srv.is_connection_available(): _l = _srv.take_connection(); _l.set_no_delay(true); _srv.stop()
		elif _t > 6.: _couper(); return
	if _l != null: _lire()
	_verser(); if etat == "" and not visible_ and _pid > 0: _ferme += dt; if _ferme > 20. and not _ecoute(): _ferme = 0.; _couper()   # plus personne n'envoie rien : le programme n'a plus de raison d'etre
func _ecoute() -> bool: return radio != null and is_instance_valid(radio) and radio.e.st == "air"
func _lire() -> void:
	_l.poll(); if _l.get_status() != StreamPeerTCP.STATUS_CONNECTED: _couper(); return
	var n := _l.get_available_bytes(); if n > 0: _b.append_array(_l.get_data(n)[1])
	if not _ok:
		if _b.size() < _mot.length(): return
		if _b.slice(0, _mot.length()).get_string_from_ascii() != _mot: _couper(); return
		_b = _b.slice(_mot.length()); _ok = true; for m in _attente: _l.put_data(m)
		_attente.clear()
	var i := 0
	while _b.size() - i >= 5:
		var l := _b.decode_u32(i + 1); if l > MAXI: _couper(); return
		if _b.size() - i - 5 < l: break
		_recu(char(_b[i]), _b.slice(i + 5, i + 5 + l)); i += 5 + l; if _l == null: return
	if i > 0: _b = _b.slice(i)

# ------------------------------------------------------------------ ce qu'il raconte
func moi() -> bool: return radio != null and is_instance_valid(radio) and radio.e.st == "air" and radio.e.air.get("de", 0) == Reseau.moi()
func _recu(g: String, b: PackedByteArray) -> void:
	match g:
		"P":
			var ms := Time.get_ticks_msec(); var trou := ms - _der > 900; _der = ms; recus += 1; if trou and etat != "" or etat == "vide" or etat == "joue" and not moi() and _tait == 0: etat = "joue"; _tait = 0; _commence()   # on a appuye sur lecture
			if moi(): _garder(b)
		"R": if not moi() and _ecoute(): recus += 1; _garder(b)
		"O": if moi() and not Reseau.seul(): radio.serre.rpc(b)
		"E":
			var j: Variant = JSON.parse_string(b.get_string_from_utf8()); if not j is Dictionary: return
			match str(j.get("etat")):
				"joue": etat = "joue"; _tait = 0; if Radio.telephone != null: Radio.telephone.fermer()
				"vide": etat = "vide" if etat != "" else ""; _vider()
				"arret", "parti": if etat != "": etat = ""; _vider(); _fini()
				"refus": visible_ = false; Reseau.ici.dit.emit("L'enceinte n'a pas pu s'ouvrir sur ce PC.")
		"M":
			var j: Variant = JSON.parse_string(b.get_string_from_utf8()); if not j is Dictionary or not j.has("titre"): return
			infos = {"titre": str(j.titre).left(70), "artiste": str(j.get("artiste", "")).left(50)}; if moi(): radio.demande.rpc_id(1, "air", _titre())
func _titre() -> String: return infos.titre + (", " + infos.artiste if infos.artiste != "" and infos.titre != "" else "")
func _commence() -> void:
	if radio == null or not is_instance_valid(radio) or moi(): return
	Reseau.ici.dit.emit("iPhone relié. À toi la musique."); radio.demande.rpc_id(1, "air", _titre())
func _fini() -> void: if radio != null and is_instance_valid(radio) and radio.is_inside_tree() and radio.e.air.get("de", 0) == Reseau.moi() and Reseau.moi() != 0: radio.demande.rpc_id(1, "air_fin", 0)
func quitte() -> void: _vider(); _tait = 1; if etat != "": commande("pause")   # une autre station a pris la place : le telephone se tait aussi
func deplier(r: Radio, b: PackedByteArray) -> void: radio = r if not visible_ else radio; if _marche(): _dire("D", b)
func oublier() -> void: _vider(); if _ok: _dire("Z")

# ------------------------------------------------------------------ du reseau aux haut-parleurs, avec un quart de seconde d'avance
func _garder(b: PackedByteArray) -> void:
	if b.size() < 8: return
	_file.append_array(b.to_vector2_array()); if _file.size() > HZ * 1.2: _file = _file.slice(_file.size() - int(HZ * .4))   # l'ordinateur a dormi : on saute au present
func _vider() -> void: _file.clear(); _lance = false
func _verser() -> void:
	if radio == null or not is_instance_valid(radio) or not radio.lecteur.playing or radio.lecteur.stream != flux: _cap = 0; return
	var p: AudioStreamGeneratorPlayback = radio.lecteur.get_stream_playback(); if p == null: return
	var libre := p.get_frames_available(); _cap = maxi(_cap, libre)
	if _lance and _file.is_empty() and libre >= _cap - 64: _lance = false
	if not _lance and _file.size() >= HZ * (.24 if moi() else .36): _lance = true
	if _lance and libre > 0 and not _file.is_empty(): var n := mini(libre, _file.size()); p.push_buffer(_file.slice(0, n)); _file = _file.slice(n)
