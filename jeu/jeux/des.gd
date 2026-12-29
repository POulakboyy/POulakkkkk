class_name JeuDes extends Partie
## Des menteurs : cinq des caches chacun, on annonce combien il y en a sur toute la table. Les as comptent pour n'importe quelle face.
const ENTREE := 50
var q := 0; var f := 0; var auteur := -1; var _montre := false; var _perd := -1
func nom_jeu() -> String: return "Dés menteurs"
func commencer() -> void:
	installer(); pot = 0
	for j in joueurs: j.n = 5; j.dehors = false; j.mise = 0; var e := mini(ENTREE, j.jetons); payer(j, -e); pot += e
	tour = g.randi_range(0, joueurs.size() - 1); ev("jetons"); _lancer(tour)
func _lancer(i: int) -> void:
	q = 0; f = 0; auteur = -1; _montre = false; _perd = -1; phase = "annonces"; annonce = ""
	for j in joueurs: j.parle = ""; j.sait = {}; j.des = []; for k in (j.n if not j.dehors else 0): j.des.append(g.randi_range(1, 6))
	for j in vivants(): j.des.sort()
	ev("des_secoue", 0, "secoue"); a_toi(i)
func total() -> int: return vivants().reduce(func(n: int, j: Dictionary) -> int: return n + j.des.size(), 0)
func compte(x: int) -> int: return vivants().reduce(func(n: int, j: Dictionary) -> int: return n + j.des.filter(func(d: int) -> bool: return d == x or d == 1).size(), 0)
func valide(nq: int, nf: int) -> bool: return nf >= 2 and nf <= 6 and nq >= 1 and nq <= total() and (nq > q or nq == q and nf > f)
func agir(id: int, a: String, n: int) -> void:
	if phase != "annonces" or tour < 0 or joueurs[tour].id != id: return
	var j := joueurs[tour]
	if a == "annoncer" and valide(n / 10, n % 10): q = n / 10; f = n % 10; auteur = tour; dire(j, "%d fois %d" % [q, f]); ev("gobelet", id); a_toi(suivant(tour))
	elif a == "menteur" and auteur >= 0: _ouvrir(j)
func _ouvrir(j: Dictionary) -> void:
	var c := compte(f); var ment := c < q; _montre = true; phase = "montre"; _perd = auteur if ment else tour; tour = -1; dire(j, "Menteur !"); annonce = "Il y en a %d. {%d} perd un dé." % [c, joueurs[_perd].id]; ev("des", j.id, "ouvre"); ev("bravo" if ment else "rire", joueurs[_perd].id, "perd"); reste = 6.5
func au_bout() -> void:
	if phase == "annonces" and tour >= 0:
		var j := joueurs[tour]
		if auteur >= 0 and q >= total(): agir(j.id, "menteur", 0)
		else: agir(j.id, "annoncer", (q * 10 + f + 1) if f > 0 and f < 6 else (q + 1) * 10 + 2)
	elif phase == "montre":
		var i := _perd; joueurs[i].n -= 1
		if joueurs[i].n <= 0: joueurs[i].dehors = true; ev("perdu", joueurs[i].id, "sort")
		if not _fini(): _lancer(i if not joueurs[i].dehors else suivant(i))
	elif phase == "fin": finie = true
func _fini() -> bool:
	if vivants().size() > 1: return false
	phase = "fin"; tour = -1; reste = 6.
	if vivants().size() == 1: var j: Dictionary = vivants()[0]; payer(j, pot); annonce = "{%d} gagne la partie et %d jetons" % [j.id, pot]; ev("jetons_gagnes", j.id, "gagne", pot); for x in joueurs: bilan.append([x.id, x.id == j.id])
	pot = 0; change = true; return true
func quitte(i: int) -> void:
	joueurs[i].part = true; if phase == "fin": return
	joueurs[i].dehors = true; joueurs[i].des = []; if _fini(): return
	if phase == "montre":
		if i == _perd: _lancer(suivant(i))
	elif i == tour or i == auteur: _lancer(suivant(i))
func triches(j: Dictionary) -> Array: return [["regarder", "Soulever le gobelet du voisin", .66], ["retourner", "Retourner un de tes dés", .55]] if phase == "annonces" and not j.dehors else []
func tricher(j: Dictionary, n: String) -> String:
	if triches(j).is_empty(): return ""
	if n == "regarder":
		var x := voisin(j, "des"); if x.is_empty(): return ""
		for k in x.des.size(): savoir(j, x, k, x.des[k])
		return "Tu as vu les dés de {%d}." % x.id
	var mieux := f if f > 1 else 2; if f == 0: for y in range(2, 7): if j.des.count(y) > j.des.count(mieux): mieux = y
	for k in j.des.size():
		if j.des[k] != mieux and j.des[k] != 1:
			j.des[k] = mieux; for z in joueurs: z.sait.erase(j.id)
			return "Un dé de plus à %d." % mieux
	return "Tes dés étaient déjà bons."
func punir(i: int) -> void:
	if phase != "annonces" or joueurs[i].dehors: return
	_montre = true; phase = "montre"; _perd = i; tour = -1; f = 0; annonce = "{%d} trichait et perd un dé." % joueurs[i].id; ev("des", joueurs[i].id, "ouvre"); reste = 6.
func actions(j: Dictionary) -> Array:
	if phase != "annonces" or tour < 0 or joueurs[tour] != j: return []
	var r := []; if q < total() or f < 6: r.append(["annoncer", 1, "Annoncer"])
	if auteur >= 0: r.append(["menteur", 2, "Menteur !"])
	return r
func plus(j: Dictionary) -> Dictionary:
	var r := {"dit": [q, f, total()]}; if phase == "annonces" and tour >= 0 and joueurs[tour] == j: r.pari = [q if f < 6 and q > 0 else q + 1, f + 1 if f > 0 and f < 6 else 2]
	return r
func vue_joueur(j: Dictionary, moi: bool) -> Dictionary: return {"des": j.des if moi or _montre else j.des.map(func(_d: int) -> int: return 0), "bon": f if _montre else 0, "cache": not _montre}
func bot(j: Dictionary) -> Array:
	var mien := {}; for x in range(2, 7): mien[x] = j.des.filter(func(d: int) -> bool: return d == x or d == 1).size()
	var autres: int = total() - j.des.size()
	if auteur >= 0 and (q - mien[f] > autres / 3. + g.randf_range(.6, 1.9) or q >= total()): return ["menteur", 0]
	var mieux := 2; for x in range(2, 7): if mien[x] > mien[mieux] or mien[x] == mien[mieux] and g.randf() < .4: mieux = x
	if q == 0: return ["annoncer", maxi(1, mien[mieux] + int(autres / 3. * g.randf_range(.3, .9))) * 10 + mieux]
	var nq := q if mieux > f else q + 1; if nq > total(): return ["menteur", 0]
	return ["annoncer", nq * 10 + mieux]
