extends Node
## Essai du navigateur de la tele, contre un vrai navigateur et une page faite expres : image, son, avance, clic, clavier, fenetres.
var rate := 0
func dire(t: String, ok: bool) -> void: print("%s  %s" % ["ok  " if ok else "RATE", t]); rate += int(not ok)
func att(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func jusque(f: Callable, s := 8.) -> bool:
	var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < s * 1000.:
		if f.call(): return true
		await get_tree().process_frame
	return false
func _ready() -> void:
	for x: Array in [["https://www.youtube.com/watch?v=abc&t=3", true], ["youtube.com/watch?v=abc", true], ["https://youtu.be/abc", true], ["file:///C:/a", false], ["http://192.168.1.1/", false], ["http://localhost:80/x", false], ["http://routeur.local/", false], ["javascript:alert(1)", false], ["https://a@10.0.0.1/", false], ["http://[::1]/", false], ["http://0x7f000001/", false], ["bonjour les amis", false], ["http://nas/", false], ["https://a.b/\"onload", false], ["http://2130706433.", false]]: dire("adresse %s" % x[0], (Navigateur.adresse(x[0]) != "") == x[1])
	var n := Navigateur.new(); add_child(n); var t0 := Time.get_ticks_msec(); n.ouvrir("http://127.0.0.1:8765/page.html"); var v := func() -> Dictionary: var q: Variant = n.etat.get("v"); return q if q is Dictionary else {}
	dire("pret en %d ms, %s" % [Time.get_ticks_msec() - t0, n.erreur], await jusque(func() -> bool: return n.pret or n.erreur != "", 20.) and n.pret); print("   ", Time.get_ticks_msec() - t0, " ms")
	dire("la video est trouvee et joue", await jusque(func() -> bool: return v.call().get("t", 0.) > .5 and not v.call().p, 10.)); dire("titre : %s" % n.etat.get("n"), n.etat.get("n") == "Le film du soir"); dire("son place dans la piece", n.etat.get("s") == 1)
	await att(.5); var i0 := n.images; await att(3.); print("   images par seconde : ", (n.images - i0) / 3.); dire("les images arrivent", n.images - i0 > 20); var im := n.texture.get_image(); im.save_png(OS.get_environment("SORTIE") + "/tele_1.png"); dire("taille %s" % im.get_size(), im.get_width() >= 900); dire("la video remplit l'ecran", im.get_pixel(int(im.get_width() * .5), 4) != Color("cc0000"))
	n.lire(false); dire("pause", await jusque(func() -> bool: return v.call().get("p", false))); n.placer(42.); dire("on avance a 42 s : %.1f" % v.call().get("t", 0.), await jusque(func() -> bool: return absf(v.call().get("t", 0.) - 42.) < .3)); n.lire(true); dire("et ca repart", await jusque(func() -> bool: return v.call().get("t", 0.) > 42.5))
	n.son(.2, -.6, 900.); await att(.4); n.plein(false); await att(.8); n.souris("mousePressed", Vector2(150. / 1280., 12. / 720.), "left"); n.souris("mouseReleased", Vector2(150. / 1280., 12. / 720.), "left"); dire("un champ de texte a la main", await jusque(func() -> bool: return n.etat.get("e", false))); print("   i ", Time.get_ticks_msec(), n.etat, n.erreur, n._envois.size())
	for c in "chat qui tombe": var e := InputEventKey.new(); e.unicode = c.unicode_at(0); n.touche(e)
	n.js("document.title=document.getElementById('q').value"); dire("le clavier ecrit : %s" % n.etat.get("n"), await jusque(func() -> bool: return n.etat.get("n") == "chat qui tombe")); n.texture.get_image().save_png(OS.get_environment("SORTIE") + "/tele_2.png")
	n.js("document.getElementById('l').click()"); dire("un lien vers une autre fenetre s'ouvre sur l'ecran", await jusque(func() -> bool: return str(n.etat.get("u")).ends_with("page2.html")))
	n.regarde = false; await att(.6); i0 = n.images; await att(1.); dire("personne ne regarde : plus d'image (%d)" % (n.images - i0), n.images - i0 <= 1); n.regarde = true; n.placer(5.); n.lire(true); dire("on revient : les images aussi", await jusque(func() -> bool: return n.images > i0 + 5))
	var pid := n._pid; n.fermer(); dire("ferme sans bloquer", await jusque(func() -> bool: return not OS.is_process_running(pid), 4.)); n.ouvrir("http://127.0.0.1:8765/page.html"); dire("rallume", await jusque(func() -> bool: return n.pret and v.call().get("t", 0.) > .3, 15.)); n.fermer(); print("FIN %d rate" % rate); get_tree().quit()
