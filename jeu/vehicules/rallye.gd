class_name Rallye extends Node
## « Le dernier arrivé paie sa tournée » : on pointe un lieu sur la carte, tout le monde recoit la route, le premier a y poser l'engin gagne. L'hote donne le depart et note les arrivees.
var jeu: Jeu; var e := {}; var _dit := 9; var _a := 0.; var _recu := 0
func _init(j: Jeu) -> void: jeu = j; name = "Rallye"
func lancer(ou: Vector3, nom: String) -> void: demande.rpc_id(1, ou, nom)
@rpc("any_peer", "call_local", "reliable") func demande(ou: Vector3, nom: String) -> void:
	if not Reseau.maitre() or not e.is_empty() or not ou.is_finite() or ou.length() > 6000. or nom.length() > 40: return
	var id := multiplayer.get_remote_sender_id(); depart.rpc(1 if id == 0 else id, ou, nom, Reseau.horloge() + 6000)
@rpc("authority", "call_local", "reliable") func depart(id: int, ou: Vector3, nom: String, h: int) -> void:
	e = {"id": id, "ou": ou, "nom": nom, "h": h, "l": []}; _dit = 6; jeu.guide.vers(ou, nom); Son.bruit("klaxon_moto", jeu.joueur.global_position, .5); Reseau.ici.dit.emit("%s : premier arrivé, %s." % ["Tu lances" if id == Reseau.moi() else Reseau.nom(id) + " lance", nom])
@rpc("any_peer", "call_local", "reliable") func arrivee() -> void:
	if not Reseau.maitre() or e.is_empty(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id; var g := jeu.qui(id); if g == null or id in e.l or Reseau.horloge() < int(e.h) or Voyage.carte(g.global_position).distance_to(e.ou) > 80.: return
	var l: Array = e.l.duplicate(); l.append(id); classe.rpc(l, (Reseau.horloge() - int(e.h)) * .001)
	if l.size() == 1: jeu.defis.compte(id, "course")
	if l.size() >= Reseau.ici.membres.size(): fini.rpc()
@rpc("authority", "call_local", "reliable") func classe(l: Array, t: float) -> void:
	if e.is_empty(): return
	e.l = l; if not e.has("t1"): e.t1 = t
	var id: int = l[-1]; var r := l.size(); var moi := id == Reseau.moi(); Reseau.ici.dit.emit("%s %s, %d:%02d." % ["Tu arrives" if moi else Reseau.nom(id) + " arrive", "premier" if r == 1 and moi else "en tête" if r == 1 else "en numéro %d" % r, int(t) / 60, int(t) % 60])
	if moi: jeu.guide.oublier(); Carnet.gagner(120 if r == 1 else 30); if r == 1: jeu.fete(120); Son.bruit("fanfare", jeu.joueur.global_position, .8)
@rpc("authority", "call_local", "reliable") func fini() -> void:
	var l: Array = e.get("l", []); if not e.is_empty() and not Reseau.moi() in l: jeu.guide.oublier()
	e = {}
func _physics_process(_dt: float) -> void:
	if e.is_empty(): return
	var r := (int(e.h) - Reseau.horloge()) * .001; var c := ceili(r)
	if c != _dit and c >= 0 and c < 4: _dit = c; Son.bruit("tic" if c > 0 else "klaxon_moto", jeu.joueur.global_position, .9)
	var o := Voyage.carte(jeu.joueur.global_position); if r < 0. and Time.get_ticks_msec() > _recu and not Reseau.moi() in e.l and Vector2(o.x - e.ou.x, o.z - e.ou.z).length() < 28.: _recu = Time.get_ticks_msec() + 500; arrivee.rpc_id(1)
	if Reseau.maitre() and (r < -900. or e.has("t1") and -r > float(e.t1) + 90.): fini.rpc()   # le dernier a une minute et demie pour finir
func oublier() -> void: e = {}
func bloque() -> bool: return not e.is_empty() and Reseau.horloge() < int(e.h)
func dessiner(h: Hud, eh: float) -> void:   # le compte a rebours, au pinceau
	if e.is_empty(): return
	var r := (int(e.h) - Reseau.horloge()) * .001; if r > 3.2 or r < -1.2: return
	var t := "%d" % ceili(r) if r > 0. else "Roulez !"; var u := fposmod(-r, 1.); var k := 1. + .9 * exp(-u * 9.); var a := clampf((1.05 - u) * 4., 0., 1.); var c := h.bulle; c.draw_set_transform(Vector2(c.size.x * .5, c.size.y * .34), -.05, Vector2.ONE * k)
	var n := 170. * eh; var f := Platine.police("main-pinceau"); var l := Hud.large(t, n, "main-pinceau"); c.draw_string_outline(f, Vector2(-l * .5, n * .3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), int(26 * eh), Color(.97, .92, .81, a)); h.encre(Vector2(0, n * .3), t, n, Color(Hud.ROUGE, a), .5, "main-pinceau"); c.draw_set_transform(Vector2.ZERO)
