class_name Personnel extends Node3D
## Quand des amis sont la, les habitues leur laissent la place : reste le chat qui met l'ambiance, qui danse des qu'il y a de la musique et suit des yeux qui passe. Chacun a le sien, rien ne passe par le reseau.
const OU := Vector3(-3.35, .02, 4.3)
var jeu: Jeu; var dj: Marcheur = null; var _tour := -1; static var toujours := false
func _init(j: Jeu) -> void: jeu = j; name = "Personnel"
func _process(_dt: float) -> void:
	var j := jeu.joueur; var la := j != null and (toujours or not Reseau.seul()) and j.global_position.distance_to(OU) < 24.
	if la and dj == null: dj = Marcheur.new("chat", ["h_tshirt", "avantbras", "b_jean", "chaussures", "x_visiere", "a_chaine"], {"haut": Color("d8a13a")}); add_child(dj); dj.collision_layer = 0; dj.remove_from_group("gens"); dj.aller(Transform3D(Basis(Vector3.UP, PI - .25), OU)); dj.cap = PI - .25; dj.p.qualite(Reglages.d.qualite); _tour = -1
	elif not la and dj != null: dj.queue_free(); dj = null
	if dj == null: return
	var joue := Engine.get_process_frames() - Perso.battu <= 3; var t := int(Perso.mesure / 32.) if joue else -2
	if t != _tour: _tour = t; dj.p.gesticuler(24 + posmod(t * 5, 6) if joue else 0)   # une nouvelle danse toutes les huit mesures
	dj.p.regard = j.p.levres() if j.global_position.distance_to(OU) < 5. else dj.global_position + Vector3(2.5 * sin(Time.get_ticks_msec() * .0003), 1.3, -4.)
