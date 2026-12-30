class_name Partie extends RefCounted
## Une partie autour d'une table, sans rien d'affiche : regles pures, tenues par l'hote. Chaque jeu en herite.
var joueurs: Array[Dictionary] = []; var attente: Array[Dictionary] = []; var phase := ""; var tour := -1; var reste := 0.0; var annonce := ""; var centre: Array = []; var pot := 0; var change := true; var evts: Array = []; var gains := {}; var finie := false; var bilan: Array = []; var g := RandomNumberGenerator.new()   # gains : ce que chacun gagne ou perd, preleve par la table ; bilan : [id, gagne]
func nom_jeu() -> String: return ""
func mini_joueurs() -> int: return 2
func duree_tour() -> float: return 30.
func commencer() -> void: pass
func agir(_id: int, _a: String, _n: int) -> void: pass
func au_bout() -> void: pass   # le temps est ecoule
func bot(_j: Dictionary) -> Array: return []
func actions(_j: Dictionary) -> Array: return []
func vue_joueur(_j: Dictionary, _moi: bool) -> Dictionary: return {}
func plus(_j: Dictionary) -> Dictionary: return {}
func quitte(_i: int) -> void: pass
func rendre() -> void:   # la soiree s'arrete en pleine partie : chacun reprend ce qu'il avait mis
	var l := vivants(); if phase == "fin" or pot <= 0 or l.is_empty(): return
	for j: Dictionary in l: payer(j, pot / l.size())
	pot = 0
func triches(_j: Dictionary) -> Array: return []   # [nom, texte, chance de base]
func tricher(_j: Dictionary, _n: String) -> String: return ""   # ce que le tricheur apprend ; vide si ce n'est plus possible
func punir(_i: int) -> void: pass
func voisin(j: Dictionary, champ: String) -> Dictionary:   # celui dont il reste le plus a decouvrir
	var l := vivants().filter(func(x: Dictionary) -> bool: return x.id != j.id and x[champ].size() > (j.sait.get(x.id, {}) as Dictionary).size()); return {} if l.is_empty() else l[g.randi_range(0, l.size() - 1)]
func savoir(j: Dictionary, x: Dictionary, k: int, v: int) -> void:
	if not j.sait.has(x.id): j.sait[x.id] = {}
	j.sait[x.id][k] = v

static func joueur(id: int, siege: int, jetons: int) -> Dictionary: return {"id": id, "s": siege, "jetons": jetons, "mise": 0, "main": [], "des": [], "dehors": false, "parle": "", "vu": false, "sait": {}}
func entrer(id: int, siege: int, jetons: int) -> void: attente.append(joueur(id, siege, jetons)); change = true
func installer() -> void: joueurs.append_array(attente); attente.clear(); joueurs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s)
func sortir(id: int) -> void:
	attente = attente.filter(func(j: Dictionary) -> bool: return j.id != id); var i := rang(id)
	if i >= 0: quitte(i); change = true
func retirer(i: int) -> void:
	joueurs.remove_at(i)
	if tour > i: tour -= 1
	if tour >= 0 and not joueurs.is_empty(): tour = posmod(tour, joueurs.size())
func rang(id: int) -> int:
	for i in joueurs.size(): if joueurs[i].id == id: return i
	return -1
func dans(id: int) -> bool: return rang(id) >= 0 or attente.any(func(j: Dictionary) -> bool: return j.id == id)
func vivants() -> Array: return joueurs.filter(func(j: Dictionary) -> bool: return not j.dehors)
func suivant(i: int, ok := Callable()) -> int:
	for k in range(1, joueurs.size() + 1): var q := (i + k) % joueurs.size(); if not joueurs[q].dehors and (not ok.is_valid() or ok.call(joueurs[q])): return q
	return -1
func payer(j: Dictionary, n: int) -> void: j.jetons += n; gains[j.id] = int(gains.get(j.id, 0)) + n; change = true
func ev(son: String, id := 0, x := "", n := 0) -> void: evts.append([son, id, x, n]); change = true
func dire(j: Dictionary, t: String) -> void: j.parle = t; change = true
func a_toi(i: int) -> void: tour = i; reste = duree_tour(); change = true
func temps(dt: float) -> void: if reste > 0.: reste -= dt; if reste <= 0.: reste = 0.; au_bout()
func vue(id: int) -> Dictionary:
	var l := []; var moi := {}
	for i in joueurs.size(): var j := joueurs[i]; var v := vue_joueur(j, j.id == id); v.merge({"id": j.id, "s": j.s, "jetons": j.jetons, "mise": j.mise, "dehors": j.dehors, "parle": j.parle, "tour": i == tour}); l.append(v); if j.id == id: moi = j
	if not moi.is_empty(): for v: Dictionary in l: if moi.sait.has(v.id): for k: int in moi.sait[v.id]: var q: String = "des" if v.has("des") else "main"; if k < v[q].size(): v[q] = v[q].duplicate(); v[q][k] = moi.sait[v.id][k]; v.cache = false; v.sait = true
	var r := {"j": nom_jeu(), "ph": phase, "p": l, "c": centre, "pot": pot, "txt": annonce, "reste": reste, "act": actions(moi) if not moi.is_empty() else [], "ev": evts}
	if not moi.is_empty(): r.merge(plus(moi))
	if attente.any(func(j: Dictionary) -> bool: return j.id == id): r.txt2 = "Tu entres à la prochaine manche."
	return r
