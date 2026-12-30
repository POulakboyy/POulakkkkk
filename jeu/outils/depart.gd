extends Node
## Ce que coute le demarrage, piece par piece. godot --headless --path . outils/depart.tscn
var t0 := 0
func _t(n: String) -> void: var t := Time.get_ticks_usec(); print("%8.0f ms  %s   (memoire %d Mo)" % [(t - t0) / 1000., n, OS.get_static_memory_usage() / 1000000]); t0 = Time.get_ticks_usec()
func _ready() -> void:
	var tot := Time.get_ticks_msec(); t0 = Time.get_ticks_usec(); var l := []
	for f in DirAccess.get_files_at("res://donnees"):
		if not f.ends_with(".dat") or f == "monde.dat": continue
		var a := Time.get_ticks_usec(); Textures.lire(f.trim_suffix(".dat")); l.append([(Time.get_ticks_usec() - a) / 1000., f])
	_t("textures"); l.sort(); l.reverse(); print("        ", l.slice(0, 14).map(func(x: Array) -> String: return "%s %d" % [x[1], x[0]]))
	var m := Monde.new(); _t("monde (carte, arbres, collisions)"); add_child(m); _t("monde ajoute"); m.free(); t0 = Time.get_ticks_usec()
	Bois.charger(); _t("dont arbres : maillages"); var j := Jeu.new(); add_child(j); _t("jeu"); j.decor = Decor.new(); _t("decor entier (carte comprise)"); j.add_child(j.decor); _t("decor ajoute"); j.monter(); _t("jeu.monter")
	print("total %d ms" % (Time.get_ticks_msec() - tot)); get_tree().quit()
