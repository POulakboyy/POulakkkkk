class_name Voix extends Node
## La voix de proximite : on s'entend tres bien jusqu'a deux metres, puis de moins en moins, comme dans une vraie piece. 16 kHz, 4 bits par echantillon, 8 Ko par seconde.
const HZ := 16000; const N := 640; const PORTEE := 15.; const PAS_ := [-1, -1, -1, -1, 2, 4, 6, 8]
static var ici: Voix = null
var jeu: Jeu; var micro := AudioStreamPlayer.new(); var prise: AudioEffectCapture; var _res := PackedFloat32Array(); var _phase := 0.0; var _num := 0; var _i := 0; var _p := 0; var parle := 0.0; var _silence := 0.0; var _fond := .004; var _l := {}; var niveau := 0.0; var marche := false; static var _marches := PackedInt32Array(); var _derniere := 0.
func _init(j: Jeu) -> void:
	jeu = j; name = "Voix"; ici = self; Son.bus("Voix"); Son.bus("VoixLoin"); AudioServer.set_bus_send(AudioServer.get_bus_index("VoixLoin"), "Voix"); var l := AudioServer.get_bus_index("VoixLoin")
	if AudioServer.get_bus_effect_count(l) == 0: var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 900.; AudioServer.add_bus_effect(l, f)
	var b := Son.bus("Micro"); AudioServer.set_bus_mute(b, true); if AudioServer.get_bus_effect_count(b) == 0: AudioServer.add_bus_effect(b, AudioEffectCapture.new())
	prise = AudioServer.get_bus_effect(b, 0); prise.buffer_length = .3; micro.bus = "Micro"; add_child(micro); _table()
static func _table() -> void:
	if _marches.is_empty(): for i in 89: _marches.append([7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767][i])
static func coder(x: PackedFloat32Array, p: int, i: int) -> Array:   # [octets, etat] ; quatre octets d'en-tete : chaque paquet se lit seul
	_table(); var b := PackedByteArray(); b.resize(4 + (x.size() + 1) / 2); b.encode_s16(0, p); b[2] = i; var k := 4
	for n in x.size():
		var m := _marches[i]; var d := int(clampf(x[n], -1., 1.) * 32767.) - p; var c := 0; if d < 0: c = 8; d = -d
		var e := m >> 3; if d >= m: c |= 4; d -= m; e += m
		m >>= 1; if d >= m: c |= 2; d -= m; e += m
		m >>= 1; if d >= m: c |= 1; e += m
		p = clampi(p - e if c & 8 else p + e, -32768, 32767); i = clampi(i + PAS_[c & 7], 0, 88)
		if n & 1: b[k] |= c << 4; k += 1
		else: b[k] = c
	return [b, p, i]
static func decoder(b: PackedByteArray) -> PackedVector2Array:
	_table(); var o := PackedVector2Array(); if b.size() < 5 or b[2] > 88: return o
	o.resize((b.size() - 4) * 2); var p := b.decode_s16(0); var i := b[2]
	for n in o.size():
		var c := b[4 + (n >> 1)] >> (4 * (n & 1)) & 15; var m := _marches[i]; var e := m >> 3; if c & 4: e += m
		if c & 2: e += m >> 1
		if c & 1: e += m >> 2
		p = clampi(p - e if c & 8 else p + e, -32768, 32767); i = clampi(i + PAS_[c & 7], 0, 88); var v := p / 32768.; o[n] = Vector2(v, v)
	return o
static func gain(d: float) -> float: return 1. if d <= 2. else pow(2. / d, 1.6) * smoothstep(PORTEE, PORTEE - 3., d)   # net jusqu'a deux metres
func ouvert() -> bool: return Reglages.d.micro == 1 or Reglages.d.micro == 2 and not Tele.saisie and Input.is_action_pressed("parler")
func _process(dt: float) -> void:
	var veut: bool = Reglages.d.micro > 0 and (Reseau.ici.en_ligne and not Reseau.seul() or essai); if veut != marche:
		marche = veut
		if veut: micro.stream = AudioStreamMicrophone.new(); micro.play(); prise.clear_buffer()
		else: micro.stop(); micro.stream = null
	if marche: _capter(dt)
	parle = maxf(parle - dt * 3., 0.); if jeu.joueur != null: jeu.joueur.p.parole = maxf(parle * (.5 + .5 * absf(sin(jeu.joueur.p.temps * 13.))), jeu.joueur.p.parole - dt * 6.)
	for id: int in _l.keys():
		var v: Dictionary = _l[id]; var g: Invite = jeu.invites.get(id); if g == null: v.n.queue_free(); _l.erase(id); continue
		v.force = maxf(v.force - dt * 5., 0.); g.parle = v.force; v.recent = maxf(v.recent - dt, 0.); var o := g.p.levres(); v.n.global_position = o; var cam := get_viewport().get_camera_3d().global_position; var tete := jeu.joueur.p.monde(jeu.joueur.p.P[jeu.joueur.p.N.tete]); var d := o.distance_to(tete); v.n.volume_db = linear_to_db(maxf(gain(d), .0001)) + 5.; v.n.bus = "VoixLoin" if (o.z < -5.1) != (tete.z < -5.1) and absf(o.x) > .1 and d > 3.5 else "Voix"; v.n.global_position = cam + (o - cam).normalized() * minf(o.distance_to(cam), 2.)   # la distance est deja comptee : le haut-parleur ne sert qu'a la direction
		if not v.pret.is_empty() and v.p != null: var libre: int = v.p.get_frames_available(); while not v.pret.is_empty() and libre >= N: v.p.push_buffer(v.pret.pop_front()); libre -= N
var essai := false
func _capter(_dt: float) -> void:
	var n := prise.get_frames_available(); if n <= 0: return
	var b := prise.get_buffer(n); var pas := AudioServer.get_mix_rate() / HZ
	while _phase < b.size() - 1: var i := int(_phase); var f := _phase - i; _res.append((b[i].x + b[i].y) * .5 * (1. - f) + (b[i + 1].x + b[i + 1].y) * .5 * f); _phase += pas
	_phase -= b.size() - 1 if b.size() > 1 else 0.
	while _res.size() >= N: var x := _res.slice(0, N); _res = _res.slice(N); _paquet(x)
	if _res.size() > N * 4: _res.clear()
func _paquet(x: PackedFloat32Array) -> void:
	var s := 0.; for v in x: s += v * v
	var r := sqrt(s / N); niveau = r; _fond = lerpf(_fond, r, .003 if r > _fond else .08); var voix := r > maxf(_fond * 2.6, .0045); _silence = 0. if voix else _silence + .04
	if not ouvert() or (Reglages.d.micro == 1 and _silence > .45): return
	parle = clampf(r * 9., .15, 1.); var c := coder(x, _p, _i); _p = c[1]; _i = c[2]; _num = (_num + 1) & 255; if Reseau.seul(): return
	(c[0] as PackedByteArray)[3] = _num; var o := jeu.joueur.global_position; for id: int in jeu.invites: if (jeu.invites[id] as Invite).global_position.distance_to(o) < PORTEE: son.rpc_id(id, c[0])
@rpc("any_peer", "call_remote", "unreliable", 3) func son(b: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id(); if b.size() != 4 + N / 2 or not jeu.invites.has(id) or id in muets: return
	if not _l.has(id):
		var a := AudioStreamPlayer3D.new(); var g := AudioStreamGenerator.new(); g.mix_rate = HZ; g.buffer_length = .32; a.stream = g; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; a.panning_strength = .7; a.bus = "Voix"; add_child(a); a.play(); _l[id] = {"n": a, "p": a.get_stream_playback(), "pret": [], "force": 0., "num": -1, "recent": 0.}
	var v: Dictionary = _l[id]; var d := (b[3] - int(v.num)) & 255; if v.num >= 0 and d > 128: return   # arrive trop tard
	v.num = b[3]; var x := decoder(b); if v.recent <= 0.: var bl := PackedVector2Array(); bl.resize(N); v.pret.append(bl); v.pret.append(bl)   # 80 ms d'avance au debut d'une phrase
	v.recent = .3; v.pret.append(x); if v.pret.size() > 7: v.pret = v.pret.slice(-3)
	var m := 0.; for i in range(0, N, 8): m = maxf(m, absf(x[i].x))
	v.force = clampf(m * 3., v.force, 1.)
var muets := []
