class_name Reglages
## Preferences du joueur, gardees sur le disque. Chacun a les siennes, rien n'est impose aux amis.
const FICHIER := "user://reglages.cfg"; const QUALITES := ["légère", "équilibrée", "belle", "maximum"]; const LIMITES := [0, 30, 60, 90, 120, 144, 165, 240]; const CHAMPS := [50, 54, 58, 62, 66, 70, 75, 80, 90]; const TEXTES := [.86, 1., 1.18, 1.36]
static var d := {"qualite": 2, "son": 8, "musique": 5, "souris": 5, "plein": 1, "auto": 1, "animal": "lapin", "tenue": {}, "prenom": "", "code": "", "champ": 2, "engin": 0, "eclats": 1, "direct": 0, "defis": 1, "vsync": 1, "limite": 0, "effets": 8, "ambiance": 7, "voix": 9, "micro": 1, "inverse": 0, "courir_b": 0, "accroupi_b": 0, "epaule": 0, "secousse": 1, "textes": 1, "tabac": 1, "noms": 1, "coups": 1, "ralenti": 1, "vibre": 1, "stick": 5, "signes": 0, "boutons": {}, "touches": {}, "ips": 0, "rendu": 5, "adresse": 0, "tele": 1, "airplay": 0, "mac": ""}
static func lire() -> void:
	var c := ConfigFile.new()
	if c.load(FICHIER) != OK: return
	for k: String in d: var v: Variant = c.get_value("jeu", k, d[k]); if typeof(v) == typeof(d[k]): d[k] = v
	if int(c.get_value("jeu", "rendu", 0)) < 5: d.qualite = 2; d.rendu = 5   # les anciennes versions baissaient ce reglage toutes seules et le gardaient
	d.qualite = clampi(d.qualite, 0, 3); d.champ = clampi(d.champ, 0, CHAMPS.size() - 1); d.limite = clampi(d.limite, 0, LIMITES.size() - 1); d.textes = clampi(d.textes, 0, 3); d.souris = clampi(d.souris, 1, 10); if not Marcheur.TRAITS.has(d.animal): d.animal = "lapin"
static var allege := 0   # ce que le jeu retire de lui-meme pour rester fluide : jamais enregistre, le choix du joueur reste le sien
static func niveau() -> int: return maxi(int(d.qualite) - allege, 0)
static func ecrire() -> void:
	var c := ConfigFile.new()
	for k: String in d: c.set_value("jeu", k, d[k])
	c.save(FICHIER)
static func appliquer(v: Viewport, j: Jeu) -> void:
	var q := niveau(); v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][q]; v.scaling_3d_scale = 1.; v.mesh_lod_threshold = [5., 3., 1.6, 1.][q]; Engine.max_fps = LIMITES[d.limite]
	if j != null:
		j.ombre_max = [9, 15, 24, 24][q]; for g in j.gens: g.p.qualite(q)
		if j.quartier != null: j.quartier.jardin.densite([.35, .6, 1., 1.][q])
		if j.decor != null: j.decor.monde.bois.regler(q); j.decor.monde.herbes.regler(q)
		if j.joueur != null: j.joueur.sensible = .0024 * d.souris / 5.
	AudioServer.set_bus_volume_linear(0, d.son / 10.)
	for n: String in ["Musique", "Effets", "Ambiance", "Voix"]: AudioServer.set_bus_volume_linear(Son.bus(n), pow(d[n.to_lower()] / 10., 1.5) * (1. if n != "Musique" else 1.4))
	if DisplayServer.get_name() != "headless" and not OS.has_feature("editor") and not "--fenetre" in OS.get_cmdline_user_args():
		var m := DisplayServer.WINDOW_MODE_FULLSCREEN if d.plein else DisplayServer.WINDOW_MODE_WINDOWED; if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE if d.vsync else DisplayServer.VSYNC_DISABLED)
