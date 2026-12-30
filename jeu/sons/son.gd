class_name Son extends Node3D
## Bruitages places dans l'espace, ambiance du soir et juke-box. La salle resonne, la terrasse non.
static var ici: Son = null
const BOUCLES := {"clapot": [Vector3(0, -.1, -9.6), "Ambiance", 3.2, -6.]}
var _pool: Array[AudioStreamPlayer3D] = []; var _i := 0; var _b := {}; var nuit := AudioStreamPlayer.new(); var _boucles := {}
static func bus(nom: String) -> int:
	var i := AudioServer.get_bus_index(nom)
	if i < 0: i = AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, nom); AudioServer.set_bus_send(i, "Master")
	return i
static func flux(n: String) -> AudioStream:   # un son qui tourne tant qu'on ne l'arrete pas
	if ici == null or not ici._b.has(n): return null
	var s: AudioStreamWAV = ici._b[n][0]; s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate) - 1; return s
static func bruit(n: String, ou: Vector3, force := 1.) -> void: if ici != null: ici.jouer(n, ou, force)
func _init() -> void:
	ici = self; bus("Musique"); bus("Effets"); bus("Ambiance"); AudioServer.set_bus_send(bus("Dehors"), "Effets"); var s := bus("Salle"); AudioServer.set_bus_send(s, "Effets")
	if AudioServer.get_bus_effect_count(s) == 0: var r := AudioEffectReverb.new(); r.room_size = .42; r.damping = .62; r.wet = .13; r.dry = .95; r.predelay_msec = 12.; AudioServer.add_bus_effect(s, r)
	for f in ResourceLoader.list_directory("res://sons/banque"):
		var k := f.get_basename().rstrip("0123456789"); if not _b.has(k): _b[k] = []
		(_b[k] as Array).append(load("res://sons/banque/" + f))
	for i in 20: var p := AudioStreamPlayer3D.new(); p.unit_size = 3.2; p.max_distance = 40.; p.attenuation_filter_cutoff_hz = 7000.; add_child(p); _pool.append(p)
	nuit.stream = _b.nuit[0]; nuit.stream.loop = true; nuit.volume_db = -9.; nuit.bus = "Ambiance"; add_child(nuit)
	for n: String in BOUCLES: var d: Array = BOUCLES[n]; var p := AudioStreamPlayer3D.new(); p.stream = _b[n][0]; p.stream.loop = true; p.position = d[0]; p.bus = d[1]; p.unit_size = d[2]; p.volume_db = d[3]; p.attenuation_filter_cutoff_hz = 4200.; p.max_distance = 60.; add_child(p); _boucles[n] = p
func lancer() -> void:
	nuit.play(); for n: String in _boucles: _boucles[n].play()
func jouer(n: String, ou: Vector3, force := 1.) -> void:
	if not _b.has(n) or force < .02 or not is_inside_tree(): return
	var p := _pool[_i]; _i = (_i + 1) % _pool.size(); var l: Array = _b[n]; p.stream = l[randi() % l.size()]; p.global_position = ou; p.volume_db = linear_to_db(clampf(force, .03, 1.2)); p.pitch_scale = randf_range(.95, 1.05); p.bus = "Salle" if absf(ou.x) < 8.2 and absf(ou.z) < 5.1 else "Dehors"; p.play()
