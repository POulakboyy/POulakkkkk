extends Node3D
## Parcourt le vrai jeu (chargement, menus, entree) et prend des photos : -- --sortie=dossier --sans-auto [--que=porte,vestiaire...]
var P: Node3D; var o := {}
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var i := a.find("="); if i > 0: o[a.substr(2, i - 2)] = a.substr(i + 1)
	var q: PackedStringArray = str(o.get("que", "ecran,porte,reglages,vestiaire,jeu,pause")).split(",")
	RenderingServer.render_loop_enabled = false   # demande --fixed-fps 60 : seules les images gardees sont dessinees
	if "ecran" in q:
		for n: String in str(o.get("ecrans", "comptoir")).split("+"): var c := Chargement.new(n); add_child(c); c.part = .62; await attendre(1.4); await photo("ecran_" + n); c.queue_free()
	P = load("res://principal.tscn").instantiate(); add_child(P)
	if not P.pret: await P.charge
	Reglages.d.qualite = int(o.get("qualite", "0")); Reglages.appliquer(get_viewport(), P.jeu); get_viewport().scaling_3d_scale = 1.; get_viewport().msaa_3d = Viewport.MSAA_4X if o.has("beau") else Viewport.MSAA_DISABLED; print("pret ", Time.get_ticks_msec()); await attendre(3.); var m: Menu = P.menu
	if "porte" in q: await photo("porte"); m.porte.survol = 1; await attendre(.5); await photo("porte2")
	if "reglages" in q: m.ouvrir("reglages"); await attendre(2.5); m.plaques.reglages.survol = 0; await attendre(.4); await photo("reglages")
	for n: String in ["soiree", "confort", "image"]: if n in q: m.ouvrir(n); await attendre(2.5); await photo(n)

	if "vestiaire" in q:
		for e: String in str(o.get("animaux", "lapin")).split("+"): Reglages.d.animal = e; m._relire(); m.ouvrir("vestiaire"); await attendre(2.5); await photo("vestiaire_" + e)
		m.ouvrir("porte")
	if "jeu" in q: P._entrer(); await attendre(.7); await photo("entree"); await attendre(2.5); await photo("jeu"); P.jeu.joueur.aller(Transform3D(Basis(Vector3.UP, 0), Vector3(-2.4, .02, -1.0))); await attendre(1.); await photo("jeu2")
	if "pause" in q: P._pause(); await attendre(3.); await photo("pause")
	get_tree().quit()
func attendre(s: float) -> void: for i in int(s * 60): await get_tree().process_frame
func photo(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/v_%s.jpg" % [o.sortie, n], .93); RenderingServer.render_loop_enabled = false
