extends Node3D
## Photos du decor pour verifier : -- --vues=a,b --sortie=dossier [--voir=expression|expression]
const VUES := {"poker": [Vector3(1., 1.9, .2), Vector3(1., .76, 1.7)], "bj": [Vector3(5.3, 1.9, 1.3), Vector3(5.3, .85, 3.0)], "cible": [Vector3(7.2, 1.7, -9.), Vector3(9.4, 1.3, -5.05)], "ter": [Vector3(0., 2.4, -5.6), Vector3(7., .4, -8.6)], "a": [Vector3(-3.0, 1.8, -4.6), Vector3(1.6, 1.05, 3.4)], "b": [Vector3(6.4, 1.8, -4.3), Vector3(-5.4, 1.1, 1.8)], "c": [Vector3(-2.6, 1.5, 2.8), Vector3(-6.6, 1.25, .4)], "f": [Vector3(-7.5, 1.8, -5.8), Vector3(3.5, .4, -14)], "p": [Vector3(-3.4, 1.7, -7.6), Vector3(1., -.6, -12.)], "q": [Vector3(4.6, .55, -14.6), Vector3(-1.5, -.2, -10.6)], "h": [Vector3(3.4, 1.7, -1.6), Vector3(8, 1.2, -1.2)], "e": [Vector3(2.2, 1.6, -4.6), Vector3(7, .8, -.6)]}
var d: Decor

func _ready() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args(): var i := a.find("="); o[a.substr(2, i - 2)] = a.substr(i + 1)
	d = Decor.new(); add_child(d); var eau := Eau.new(d); add_child(eau); eau.eclabousser(Vector3(1.2, -.1, -11.8), 1.); eau.eclabousser(Vector3(-2.6, -.1, -11.), .7); var c := Camera3D.new(); c.fov = 53.; add_child(c)
	var chemins := d.materiaux.map(func(m: ShaderMaterial) -> String: return m.shader.resource_path); var n := 0
	for x: String in str(o.get("voir", "")).split("|"):
		if x != "":
			for i in chemins.size(): _montrer(d.materiaux[i], chemins[i], x)
		for k: String in str(o.get("vues", "a")).split(","):
			c.look_at_from_position(VUES[k][0], VUES[k][1])
			for i in int(o.get("attente", "2")): await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/g_%s%s.jpg" % [o.sortie, k, "" if n == 0 else str(n)], .93)
		n += 1
	get_tree().quit()

func _montrer(m: ShaderMaterial, chemin: String, x: String) -> void:   # affiche une etape intermediaire du calcul
	var lis := func(p: String) -> String: return FileAccess.get_file_as_string(p)
	var s := Shader.new(); s.code = lis.call(chemin).replace('#include "surface.gdshaderinc"', lis.call("res://decor/surface.gdshaderinc").replace("return al * (1. - me) * e + s;", "return %s;" % x).replace('#include "lumiere.gdshaderinc"', '#include "res://decor/lumiere.gdshaderinc"')); m.shader = s
