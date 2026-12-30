class_name Defis extends Node3D
## Ce qui relance la soiree : les defis de la maison, les paris de ceux qui regardent, les prets entre amis, et le compte de ce que chacun a fait. L'hote decide de tout.
const PRIX := 150; const MISE := 50; const PRET := 200; const OUVERT := 60.; const SHOP := Vector3(-24., 0., 41.4); const STATION := Vector3(-28., 0., 31.)
const LISTE := [   # cle, texte, duree, gain ; %s : la personne visee
	["piscine", "Le premier dans la piscine", 45, 150], ["gifle", "Gifler %s. %s : cours.", 50, 150], ["volant", "Le premier au volant", 45, 150], ["klaxon", "Klaxonner à la station-service", 90, 200], ["shop", "Toucher le comptoir du night shop", 90, 200],
	["danse", "Danser au bord de la piscine", 40, 150], ["verre", "Finir un verre", 60, 150], ["doigt", "Un doigt d'honneur à %s, en face", 45, 150], ["creneau", "Garer une voiture dans la piscine", 90, 400], ["tous", "Tout le monde dans la piscine, en même temps", 60, 100]]
const TITRES := [   # cle, titre, detail
	["pris", "Le plus gros tricheur", "pris %d fois"], ["claques", "Le plus giflé", "%d coups reçus"], ["creneaux", "Meilleur créneau", "%d fois dans la piscine"], ["servis", "Meilleur barman", "%d verres servis"], ["cadeaux", "Le plus généreux", "%d cadeaux"], ["defis", "Toujours partant", "%d défis gagnés"], ["gagne", "Le plus riche", "+%d jetons ce soir"], ["bus", "Gosier en pente", "%d verres vidés"], ["bains", "Peau de poisson", "%d plongeons"], ["chutes", "Équilibre fragile", "%d chutes"], ["danse", "Dernier sur la piste", "%d secondes à danser"], ["pilote", "Le pilote", "%d points au volant"], ["livre", "Employé du mois", "%d livraisons"], ["oeufs", "Fine gâchette", "%d fois en plein dessus"]]
var jeu: Jeu; var d := {}; var soiree := {}; var paris := {}; var mon_pari := {}; var _att := 100.; var _deja := {}; var _vus := {}; var _avant := {}; var _t := 0.; var _dernier := ""; var lances := 0; var _fini := 0.; var _bis := 0
func _init(j: Jeu) -> void: jeu = j; name = "Defis"

# ------------------------------------------------------------------ ce que chacun a fait ce soir (chez l'hote)
func compte(id: int, k: String, n := 1.) -> void:
	if id <= 0 or not Reseau.maitre(): return
	if not soiree.has(id): soiree[id] = {}
	soiree[id][k] = float(soiree[id].get(k, 0.)) + n
func palmares() -> Array:   # [[titre, nom, detail], ...] ; chacun un titre tant que c'est possible
	var l := []; var pris := []; var cles := []
	for id: int in soiree: if Reseau.ici.membres.has(id): soiree[id]["gagne"] = float(int(Reseau.ici.membres[id].jetons) - int(soiree[id].get("depart", Reseau.ici.membres[id].jetons)))
	for tour in 2:
		for T: Array in TITRES:
			if T[0] in cles or l.size() >= 5: continue
			var m := 0.; var q := 0
			for id: int in soiree: var v := float(soiree[id].get(T[0], 0.)); if v > m and Reseau.ici.membres.has(id) and (tour > 0 or not id in pris): m = v; q = id
			if q != 0 and m >= 1.: l.append([T[1], Reseau.nom(q), _accorde(T[2], int(m))]); pris.append(q); cles.append(T[0])
	return l
static func _accorde(t: String, n: int) -> String:
	if n == 1: t = " ".join(Array(t.split(" ")).map(func(w: String) -> String: return w.trim_suffix("s").trim_suffix("x") if w != "fois" else w))
	return t.replace("%d", Hud._nombre(n))
func oublier() -> void: soiree = {}; paris = {}; mon_pari = {}; d = {}; _avant = {}; _vus = {}; _att = 100.

# ------------------------------------------------------------------ l'argent
func verser(id: int, n: int, t: String) -> void:   # chez l'hote
	if Reseau.ici.membres.has(id): Reseau.ici.membres[id].jetons = maxi(int(Reseau.ici.membres[id].jetons) + n, 0)
	if id == Reseau.moi(): recois(n, t)
	else: recois.rpc_id(id, n, t)
@rpc("authority", "reliable") func recois(n: int, t: String) -> void:
	Carnet.gagner(n); if n > 0: jeu.fete(n)
	else: Son.bruit("jetons", jeu.joueur.global_position + Vector3.UP, .6)
	if t != "": Reseau.ici.dit.emit(t)
func _bourse(id: int) -> int: return int(Reseau.ici.membres[id].jetons) if Reseau.ici.membres.has(id) else 0

# ------------------------------------------------------------------ les defis
func lancer(par := 0) -> bool:   # chez l'hote
	var ids: Array = Reseau.ici.membres.keys(); if ids.size() < 2 or not d.is_empty(): return false
	var l := LISTE.filter(func(x: Array) -> bool: return x[0] != _dernier and (x[0] != "gifle" or ids.size() > 1)); var x: Array = l.pick_random(); if lances == 0: x = LISTE[0]
	return lancer_un(x, ids.filter(func(i: int) -> bool: return i != par or ids.size() < 3).pick_random())
func lancer_un(x: Array, cible: int) -> bool:
	_dernier = x[0]; lances += 1; _deja = {}; for id: int in Reseau.ici.membres: _deja[id] = _fait(x[0], id, cible)
	var n := {"k": x[0], "t": (x[1] as String).replace("%s", Reseau.nom(cible)), "fin": Reseau.horloge() + int(x[2]) * 1000, "dur": x[2], "p": x[3], "x": cible if "%s" in x[1] else 0}; annonce.rpc(n); return true
@rpc("authority", "call_local", "reliable") func annonce(n: Dictionary) -> void: d = n; _fini = 0.; Son.bruit("sonnette", jeu.joueur.global_position + Vector3(0, 1.6, 0), .7); Manette.vibre(.2, .4, .15)
@rpc("authority", "call_local", "reliable") func bilan(t: String, id: int) -> void: d = {"bilan": t}; _fini = 4.5; Son.bruit("bravo" if id != 0 else "stupeur", jeu.joueur.global_position + Vector3(0, 1.6, 0), .6)
@rpc("any_peer", "call_local", "reliable") func demande(a: String, v: Variant = null) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); id = 1 if id == 0 else id
	match a:
		"defi": if d.is_empty() and Time.get_ticks_msec() > _bis: _bis = Time.get_ticks_msec() + 90000; lancer(id)
		"pari": _parier(id, v)
		"preter": if v is int and v != id and _bourse(v) < 100 and _bourse(id) >= PRET + 100 and Reseau.ici.membres.has(v): verser(id, -PRET, ""); verser(v, PRET, "%s te prête %d jetons." % [Reseau.nom(id), PRET]); compte(id, "cadeaux"); _noter(v, Reseau.nom(id), PRET); Reseau.ici.annonce.rpc("%s doit %d jetons à %s." % [Reseau.nom(v), PRET, Reseau.nom(id)])
		"rembourser": if v is int and v != id and _bourse(id) >= PRET and Reseau.ici.membres.has(v): verser(id, -PRET, ""); verser(v, PRET, "%s te rend tes %d jetons." % [Reseau.nom(id), PRET]); _noter(id, Reseau.nom(v), -PRET)
func _noter(id: int, n: String, x: int) -> void:
	if id == Reseau.moi(): dette(n, x)
	else: dette.rpc_id(id, n, x)
@rpc("authority", "reliable") func dette(n: String, x: int) -> void:
	Carnet.d.dettes[n] = maxi(int(Carnet.d.dettes.get(n, 0)) + x, 0); if Carnet.d.dettes[n] == 0: Carnet.d.dettes.erase(n)
	Carnet.ecrire()
func _fait(k: String, id: int, x: int) -> bool:
	var g := jeu.qui(id); if g == null: return false
	var o := Voyage.carte(g.global_position); var v := g.monture   # la villa est a l'origine de la carte, ou que soit l'hote
	match k:
		"piscine": return (g as Invite).baigne() if g is Invite else g.dans_eau
		"volant": return v != null and g.place == 0
		"klaxon": return v != null and v.klaxon and g.place == 0 and Vector2(o.x - STATION.x, o.z - STATION.z).length() < 13.
		"shop": return Vector2(o.x - SHOP.x, o.z - SHOP.z).length() < 1.6
		"danse": return g.p.geste >= 24 and absf(o.x) < 7. and o.z < -7.4 and o.z > -15.6 and not g.dans_eau
		"verre": var m: Mains = jeu.mains if g == jeu.joueur else g.mains; return m.verre != null and m.niveau < .07
		"doigt": var c := jeu.qui(x); return id != x and c != null and g.p.geste == 8 and c.global_position.distance_to(g.global_position) < 3.2 and (c.global_position - g.global_position).normalized().dot(g.p.global_basis.orthonormalized().z) > .5
		"creneau": return v != null and v.noyee and g.place == 0
	return false
func _gagne(id: int) -> void:
	var p := int(d.p); compte(id, "defis"); bilan.rpc("%s gagne %d jetons" % [Reseau.nom(id), p], id); verser(id, p, "")
func coup(de: int, a: int, g: String) -> void:   # un coup a porte
	compte(a, "claques"); if d.get("k", "") == "gifle" and a == int(d.x) and de != a and de > 0 and g == "gifle": _gagne(de)
func _mener(dt: float) -> void:   # chez l'hote
	var ids: Array = Reseau.ici.membres.keys(); if ids.size() < 2: if not d.is_empty() and not d.has("bilan"): bilan.rpc("Défi annulé", 0)
	if ids.size() < 2: return
	for id: int in ids:   # ce qui change d'etat se compte une fois
		var g := jeu.qui(id); if g == null: continue
		if not soiree.has(id): soiree[id] = {}
		if not soiree[id].has("depart"): soiree[id]["depart"] = _bourse(id)
		var m: Mains = jeu.mains if g == jeu.joueur else g.mains; var n := {"bains": g.dans_eau, "chutes": g.p.chute != null, "bus": m.verre != null and m.niveau < .07}; var v: Dictionary = _avant.get(id, n)
		for k: String in n: if n[k] and not v[k]: compte(id, k)
		if g.p.geste >= 24: compte(id, "danse", dt)
		_avant[id] = n
	if d.is_empty() or d.has("bilan"):
		if Reglages.d.defis == 0: return
		_att -= dt * (1. if Reglages.d.defis == 1 else 2.); if _att < 0.: _att = randf_range(260., 400.); lancer()
		return
	if d.k == "tous":
		if ids.all(func(i: int) -> bool: return jeu.qui(i) != null and jeu.qui(i).dans_eau): for i: int in ids: compte(i, "defis"); verser(i, int(d.p), "")
		if ids.all(func(i: int) -> bool: return jeu.qui(i) != null and jeu.qui(i).dans_eau): bilan.rpc("Réussi : %d jetons chacun" % int(d.p), 1); return
	else:
		for id: int in ids:
			var f := _fait(d.k, id, int(d.x)); if f and not _deja.get(id, false): _gagne(id); return
			_deja[id] = f
	if Reseau.horloge() > int(d.fin):
		if d.k == "gifle" and Reseau.ici.membres.has(int(d.x)): var c := int(d.x); compte(c, "defis"); verser(c, int(d.p), ""); bilan.rpc("%s a échappé à tout le monde : %d jetons" % [Reseau.nom(c), int(d.p)], c)
		else: bilan.rpc("Personne. La maison garde ses %d jetons" % int(d.p), 0)
func _process(dt: float) -> void:
	if jeu.joueur == null or Reseau.ici == null: return
	if d.has("bilan"): _fini -= dt; if _fini < 0.: d = {}
	for s: Stand in jeu.stands.slice(0, 3):   # depuis quand dure la partie qu'on regarde
		var n := str(s.name); if s.e.l.size() >= 2 and not s.e.get("fini", false): _vus[n] = float(_vus.get(n, 0.)) + dt
		else: _vus.erase(n); mon_pari.erase(n)
		if Reseau.maitre() and paris.has(n):
			for q: int in paris[n].keys(): if not paris[n][q] in s.e.l: verser(q, MISE, "%s est parti : ta mise revient." % Table.nom_de(paris[n][q])); paris[n].erase(q)
		if Reseau.maitre() and paris.has(n) and s.e.l.size() < 2: for id: int in paris[n]: verser(id, MISE, "Partie arrêtée : ta mise revient.")
		if Reseau.maitre() and s.e.l.size() < 2: paris.erase(n)
	_t -= dt; if _t > 0. or not Reseau.maitre() or not Reseau.ici.en_ligne: return
	_mener(.1 - _t); _t = .1

# ------------------------------------------------------------------ les paris de ceux qui regardent
func parti(id: int) -> void:   # on ne perd pas sa mise parce que le joueur choisi s'en va
	for n: String in paris:
		paris[n].erase(id); for q: int in paris[n].keys(): if paris[n][q] == id: paris[n].erase(q); verser(q, MISE, "%s est parti : ta mise revient." % Table.nom_de(id))
func rembourser() -> void:
	for n: String in paris: for q: int in paris[n]: verser(q, MISE, "La soirée s'arrête : ta mise revient.")
	paris.clear()
func _parier(id: int, v: Variant) -> void:
	if not v is Array or v.size() != 2 or not v[0] is String or not v[1] is int: return
	var l := jeu.stands.slice(0, 3).filter(func(s: Stand) -> bool: return str(s.name) == v[0]); if l.is_empty(): return
	var s: Stand = l[0]; if id in s.e.l or not v[1] in s.e.l or s.e.l.size() < 2 or s.e.get("fini", false) or float(_vus.get(v[0], 99.)) > OUVERT + 15. or _bourse(id) < MISE or paris.get(v[0], {}).has(id): return
	if not paris.has(v[0]): paris[v[0]] = {}
	paris[v[0]][id] = v[1]; verser(id, -MISE, "Pari pris."); Reseau.ici.annonce.rpc("%s mise %d jetons sur %s." % [Reseau.nom(id), MISE, Table.nom_de(v[1])])
func regler(s: Stand, g: int) -> void:   # chez l'hote : la partie a un vainqueur
	var p: Dictionary = paris.get(str(s.name), {}); paris.erase(str(s.name))
	for id: int in p:
		if p[id] == g: verser(id, MISE * 2, "Bien vu : %d jetons." % (MISE * 2))
		elif Reseau.ici.membres.has(id): verser(id, 0, "%s a perdu, et ta mise avec." % Table.nom_de(p[id]))

# ------------------------------------------------------------------ ce qu'on propose
func offres(q: Vector3) -> Array:
	if Reseau.seul(): return []
	for s: Stand in jeu.stands.slice(0, 3):
		var n := str(s.name); if s.inscrit() or not _vus.has(n) or _vus[n] > OUVERT or mon_pari.has(n) or int(Carnet.d.jetons) < MISE: continue
		var o := s.ou(); if Vector2(q.x - o.x, q.z - o.z).length() > 3.4: continue
		var l := []; for i in mini(s.e.l.size(), 2): var id: int = s.e.l[i]; l.append(["choix2" if i == 0 else "choix3", "Miser %d sur %s" % [MISE, Table.nom_de(id)], func() -> void: mon_pari[n] = id; demande.rpc_id(1, "pari", [n, id])])
		return [.6, o + Vector3(0, .35, 0), l]
	for id: int in jeu.invites:
		var g: Invite = jeu.invites[id]; if g.global_position.distance_to(q) > 1.5: continue
		var l := []; var nom := Reseau.nom(id)
		if int(Carnet.d.dettes.get(nom, 0)) > 0 and int(Carnet.d.jetons) >= PRET: l.append(["choix2", "Rendre %d jetons à %s" % [PRET, nom], demande.rpc_id.bind(1, "rembourser", id)])
		elif _bourse(id) < 100 and int(Carnet.d.jetons) >= PRET + 100: l.append(["choix2", "Prêter %d jetons à %s" % [PRET, nom], demande.rpc_id.bind(1, "preter", id)])
		if not l.is_empty(): return [.7, g.global_position + Vector3(0, g.taille * .7, 0), l]
	return []
