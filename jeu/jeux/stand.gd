class_name Stand extends Node3D
## Un jeu qui se joue debout. L'etat complet est tenu par l'hote et recopie chez tous a chaque changement ; entre deux tours, on reste libre d'aller boire un verre.
const MISE := 50
var jeu: Jeu; var e := {"l": [], "t": 0, "txt": "", "fini": false}; var libre_service := false; var actif := false  # libre_service : tout le monde peut demander, inscrit ou non ; actif : ma main est dessus
func _init(j: Jeu, nom: String) -> void: jeu = j; name = nom; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func titre() -> String: return ""
func ou() -> Vector3: return Vector3.ZERO   # ou se trouve le jeu
func places_max() -> int: return 8
func neuf() -> void: pass          # remet le jeu a zero pour les inscrits
func traiter(_id: int, _a: String, _v: Variant) -> void: pass
func offres(_q: Vector3) -> Array: return []   # [distance, point, [[touche, texte, action], ...]]
func triches(_i: int) -> Array: return []   # [nom, texte, chance de base]
func tricher(_i: int, _n: String) -> String: return ""
func punir(_i: int) -> void: pass
func jouer(_dt: float) -> void: pass
func tireur(_i: int) -> Transform3D: return global_transform        # ou se tient celui qui joue
func attente(_i: int) -> Variant: return null                        # ou attend l'autre, bien en vue de celui qui joue
func coup_bot(_i: int) -> void: pass                                 # l'habitue joue son coup, chez l'hote
func pret_bot(_i: int, _dt: float) -> bool: return true
var _pense := 1.5; var _place := -1
func mener(dt: float) -> void:   # seul chez soi, un habitue tient la partie en face
	if not Reseau.seul(): return
	for i in e.l.size():
		if e.l[i] >= 0: continue
		var g: Pote = jeu.qui(e.l[i]); var joue_: bool = i == e.t % e.l.size() and not e.fini; if g == null: continue
		if joue_ or g.poste == null: var a: Variant = attente(i); g.poste = tireur(i) if joue_ or a == null else a
		elif _place != e.t: var a: Variant = attente(i); g.poste = a if a != null else tireur(i)
		if joue_ and g.a_son_poste() and pret_bot(i, dt): _pense -= dt; if _pense < 0.: _pense = randf_range(1.3, 2.4); coup_bot(i)
	_place = e.t
func patienter() -> void:   # mon tour est passe : je me poste la ou l'autre me voit, libre d'en partir
	var i: int = e.l.find(Reseau.moi()); if i < 0 or e.l.size() < 2 or e.fini or a_moi(): return
	var a: Variant = attente(i); if a == null: return
	var j := jeu.joueur; j.aller(a); j.lacet = j.cap + PI + .36; j.tangage = -.10
func quitter() -> void:
	actif = false; if jeu.mode == self: jeu.mode = null
	jeu.joueur.vise = false; jeu.joueur.set_physics_process(true); jeu.joueur.p.buts = {"G": null, "D": null}; jeu.joueur.reset_physics_interpolation(); patienter()
func prendre() -> void:
	if jeu.mode != null: jeu.mode.quitter()
	jeu.mode = self; actif = true; jeu.joueur.vise = true; jeu.joueur.velocity = Vector3.ZERO; jeu.joueur.set_physics_process(false)
func panneau() -> Dictionary: return {}    # {titre, lignes, bas}
func recu(_avant: Dictionary) -> void: pass
func inscrit(id := Reseau.moi()) -> bool: return id in e.l
func a_moi() -> bool: return not e.l.is_empty() and not e.fini and e.l[e.t % e.l.size()] == Reseau.moi()
func libre() -> bool: return true   # peut-on encore s'inscrire
var veut := 0   # date limite : je viens de demander a jouer, je prends place des que c'est mon tour
func demander(a: String, v: Variant = null) -> void:
	veut = Time.get_ticks_msec() + 900 if a in ["entrer", "entrer_seul", "encore"] else 0; demande.rpc_id(1, a, v)
func pret() -> bool: return veut > Time.get_ticks_msec() and not actif and a_moi() and not e.get("fini", false)
func _inviter_habitue() -> void:
	var k := -1; var m := 1e9; for i in jeu.potes.size(): var g: Pote = jeu.potes[i]; var d := g.global_position.distance_to(ou()); if g.role != "bar" and g.poste == null and not g._invite and d < m: m = d; k = i
	if k >= 0: e.l.append(-k - 1); e.txt = "%s joue contre toi." % Table.nom_de(-k - 1); _pense = 2.; neuf(); envoyer()
static func entrees(s: Stand, t: String) -> Array:   # ce qu'on propose a celui qui passe devant
	return [["utiliser", "Jouer contre un habitué", s.demander.bind("entrer")], ["choix2", "T'entraîner seul", s.demander.bind("entrer_seul")]] if Reseau.seul() else [["utiliser", t, s.demander.bind("entrer")]]
@rpc("any_peer", "call_local", "reliable") func demande(a: String, v: Variant) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	match a:
		"entrer", "entrer_seul": if not id in e.l and e.l.size() < places_max() and libre(): e.l.append(id); e.txt = "%s entre dans la partie." % Table.nom_de(id) if not Reseau.seul() else ""; neuf(); envoyer(); if a == "entrer" and Reseau.seul() and e.l.size() == 1 and places_max() > 1: _inviter_habitue()
		"sortir": sortie(id)
		_: if libre_service or id in e.l: traiter(id, a, v)
func sortie(id: int) -> void:
	var i: int = e.l.find(id); if i < 0: return
	if Reseau.seul(): for x: int in e.l: if x < 0 and jeu.qui(x) != null: (jeu.qui(x) as Pote).poste = null
	if Reseau.seul(): e.l = e.l.filter(func(x: int) -> bool: return x >= 0); i = e.l.find(id)
	e.l.remove_at(i); if e.t > i: e.t -= 1
	var f: bool = e.fini; e.t = e.t % maxi(e.l.size(), 1); e.fini = false; e.txt = ""
	if f: neuf()   # la partie etait finie : on n'en reprend pas les scores
	else: retire(i)
	envoyer()
func retire(_i: int) -> void: neuf()
func sans_habitues() -> void:   # un ami arrive : les habitues rentrent chez eux, la partie contre eux s'arrete
	if not e.l.any(func(x: int) -> bool: return x < 0): return
	e.l = e.l.filter(func(x: int) -> bool: return x > 0); e.t = 0; e.fini = false; e.txt = ""; neuf(); envoyer()
func envoyer() -> void: etat.rpc(e.duplicate(true))
@rpc("authority", "call_local", "reliable") func etat(n: Dictionary) -> void: var a := e; e = n; recu(a)
func gagnant(id: int, nom: String) -> void:   # chez l'hote : la mise de chacun va au vainqueur
	jeu.defis.regler(self, id)
	e.fini = true; e.g = id; var reel: bool = id > 0 and e.l.filter(func(x: int) -> bool: return x > 0).size() > 1 and not Reseau.seul(); e.txt = "%s gagne%s" % [Table.nom_de(id), " %d jetons" % (MISE * (e.l.size() - 1)) if reel else ""] if e.l.size() > 1 else "Bien joué."
	var pot := 0; if reel: for x: int in e.l: if x != id: pot += mini(MISE, int(Reseau.ici.membres[x].jetons)) if Reseau.ici.membres.has(x) else 0   # on ne gagne que ce que les autres ont vraiment perdu
	if reel: e.txt = "%s gagne %d jetons" % [Table.nom_de(id), pot]
	for x: int in (e.l.filter(func(y: int) -> bool: return y > 0) if reel else []):   # un numero negatif enverrait la note a tout le monde
		var n: int = pot if x == id else -mini(MISE, int(Reseau.ici.membres[x].jetons) if Reseau.ici.membres.has(x) else MISE); if Reseau.ici.membres.has(x): Reseau.ici.membres[x].jetons = maxi(int(Reseau.ici.membres[x].jetons) + n, 0)
		if x == Reseau.moi(): solde(n, nom, x == id)
		else: solde.rpc_id(x, n, nom, x == id)
	envoyer()
@rpc("authority", "reliable") func solde(n: int, nom: String, g: bool) -> void: Carnet.gagner(n); Carnet.partie(nom, g); jeu.fete(n if g else 0)
