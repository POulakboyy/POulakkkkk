class_name Stand extends Node3D
## Un jeu qui se joue debout. L'etat complet est tenu par l'hote et recopie chez tous a chaque changement ; entre deux tours, on reste libre d'aller boire un verre.
const MISE := 50
var jeu: Jeu; var e := {"l": [], "t": 0, "txt": "", "fini": false}; var actif := false  # actif : ma main est dessus
func _init(j: Jeu, nom: String) -> void: jeu = j; name = nom; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func titre() -> String: return ""
func ou() -> Vector3: return Vector3.ZERO   # ou se trouve le jeu
func places_max() -> int: return 8
func neuf() -> void: pass          # remet le jeu a zero pour les inscrits
func traiter(_id: int, _a: String, _v: Variant) -> void: pass
func offres(_q: Vector3) -> Array: return []   # [distance, point, [[touche, texte, action], ...]]
func jouer(_dt: float) -> void: pass
func quitter() -> void:
	actif = false; if jeu.mode == self: jeu.mode = null
	jeu.joueur.vise = false; jeu.joueur.set_physics_process(true); jeu.joueur.p.buts = {"G": null, "D": null}; jeu.joueur.reset_physics_interpolation()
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
	veut = Time.get_ticks_msec() + 900 if a in ["entrer", "encore"] else 0; demande.rpc_id(1, a, v)
func pret() -> bool: return veut > Time.get_ticks_msec() and not actif and a_moi() and not e.get("fini", false)
@rpc("any_peer", "call_local", "reliable") func demande(a: String, v: Variant) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	match a:
		"entrer": if not id in e.l and e.l.size() < places_max() and libre(): e.l.append(id); e.txt = "%s entre dans la partie." % Reseau.nom(id) if not Reseau.seul() else ""; neuf(); envoyer()
		"sortir": sortie(id)
		_: if id in e.l: traiter(id, a, v)
func sortie(id: int) -> void:
	var i: int = e.l.find(id); if i < 0: return
	e.l.remove_at(i); if e.t > i: e.t -= 1
	e.t = e.t % maxi(e.l.size(), 1); e.fini = false; e.txt = ""; retire(i); envoyer()
func retire(_i: int) -> void: neuf()
func envoyer() -> void: etat.rpc(e.duplicate(true))
@rpc("authority", "call_local", "reliable") func etat(n: Dictionary) -> void: var a := e; e = n; recu(a)
func gagnant(id: int, nom: String) -> void:   # chez l'hote : la mise de chacun va au vainqueur
	e.fini = true; e.g = id; var reel: bool = e.l.size() > 1 and not Reseau.seul(); e.txt = "%s gagne%s" % [Reseau.nom(id), " %d jetons" % (MISE * (e.l.size() - 1)) if reel else ""] if e.l.size() > 1 else "Bien joué."
	for x: int in (e.l if reel else []):
		var n: int = MISE * (e.l.size() - 1) if x == id else -MISE; if Reseau.ici.membres.has(x): Reseau.ici.membres[x].jetons = maxi(int(Reseau.ici.membres[x].jetons) + n, 0)
		if x == Reseau.moi(): solde(n, nom, x == id)
		else: solde.rpc_id(x, n, nom, x == id)
	envoyer()
@rpc("authority", "reliable") func solde(n: int, nom: String, g: bool) -> void: Carnet.gagner(n); Carnet.partie(nom, g); jeu.fete(n if g else 0)
