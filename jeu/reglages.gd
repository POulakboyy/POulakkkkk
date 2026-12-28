class_name Reglages
## Preferences du joueur, gardees sur le disque.
const FICHIER := "user://reglages.cfg"; const QUALITES := ["légère", "équilibrée", "belle", "maximum"]
static var d := {"qualite": 2, "son": 8, "musique": 5, "souris": 5, "plein": 1, "auto": 1, "animal": "lapin", "tenue": {}}
static func lire() -> void:
	var c := ConfigFile.new()
	if c.load(FICHIER) == OK: for k: String in d: d[k] = c.get_value("jeu", k, d[k])
static func ecrire() -> void:
	var c := ConfigFile.new()
	for k: String in d: c.set_value("jeu", k, d[k])
	c.save(FICHIER)
static func appliquer(v: Viewport, j: Jeu) -> void:
	var q: int = d.qualite; v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]; v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][q]; v.scaling_3d_scale = [.75, .9, 1., 1.][q]
	if j != null: j.ombre_max = [9, 15, 24, 24][q]; for g in j.gens: g.p.qualite(q)
	AudioServer.set_bus_volume_linear(0, d.son / 10.)
	if AudioServer.get_bus_index("Musique") >= 0: AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Musique"), d.musique / 10.)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("editor"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if d.plein else DisplayServer.WINDOW_MODE_WINDOWED)
