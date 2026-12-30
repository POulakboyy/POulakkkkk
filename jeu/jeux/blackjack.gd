class_name JeuBlackjack extends Partie
## Blackjack contre la maison : elle tire jusqu'a 17, un blackjack paie trois pour deux.
var sabot: Array = []; var _cache := true; var _k := 0
func nom_jeu() -> String: return "Blackjack"
func mini_joueurs() -> int: return 1
func commencer() -> void: _mises()
func _mises() -> void:
	for i in range(joueurs.size() - 1, -1, -1): if joueurs[i].get("part", false): retirer(i)
	installer(); if joueurs.is_empty(): finie = true; return
	if sabot.size() < 80: sabot = Cartes.paquet(g, 4); ev("melange")
	centre = []; _cache = true; phase = "mises"; annonce = "Faites vos jeux"; tour = -1; reste = 20.
	for j in joueurs: j.main = []; j.mise = 0; j.parle = ""; j.dehors = false; j.vu = false; j.bj = false; j.sait = {}
	change = true
func agir(id: int, a: String, n: int) -> void:
	var i := rang(id); if i < 0: return
	var j := joueurs[i]
	if phase == "mises" and a == "miser" and j.mise == 0 and j.jetons > 0:
		var m := clampi(n, mini(10, j.jetons), mini(500, j.jetons)); payer(j, -m); j.mise = m; dire(j, "Mise %d" % m); ev("jetons", id); if joueurs.all(func(x: Dictionary) -> bool: return x.mise > 0 or x.jetons <= 0): reste = minf(reste, .8)
	elif phase == "tours" and i == tour:
		match a:
			"carte":
				j.main.append(sabot.pop_back()); ev("carte", id); var t: int = Cartes.vingtetun(j.main)[0]; dire(j, str(t)); reste = duree_tour()
				if t > 21: j.dehors = true; dire(j, "%d, sauté" % t); ev("perdu", id); _suite()
				elif t == 21: _suite()
			"rester": dire(j, "Reste à %d" % Cartes.vingtetun(j.main)[0]); ev("pouce", id, "toc"); _suite()
			"doubler":
				if j.main.size() != 2 or j.jetons < j.mise: return
				payer(j, -j.mise); j.mise *= 2; j.main.append(sabot.pop_back()); ev("jetons", id); ev("carte", id); var t: int = Cartes.vingtetun(j.main)[0]; dire(j, "Double, %d" % t); if t > 21: j.dehors = true; dire(j, "Double, %d, sauté" % t); ev("perdu", id)
				_suite()
func _suite() -> void:
	var k := -1; for i in range(tour + 1, joueurs.size()): if joueurs[i].mise > 0 and not joueurs[i].dehors and not joueurs[i].bj: k = i; break
	if k >= 0: a_toi(k)
	else: tour = -1; phase = "maison"; _cache = false; ev("carte", 0, "retourne"); reste = 1.3
func au_bout() -> void:
	match phase:
		"mises":
			if not joueurs.any(func(j: Dictionary) -> bool: return j.mise > 0):
				_k += 1; if _k > 2: finie = true
			else:
				_k = 0; phase = "tours"; annonce = ""; for x in 2: for j in joueurs: if j.mise > 0: j.main.append(sabot.pop_back())
				centre = [sabot.pop_back(), sabot.pop_back()]; ev("carte_glisse")
				for j in joueurs: if j.mise > 0: var t: int = Cartes.vingtetun(j.main)[0]; j.bj = t == 21; dire(j, "Blackjack !" if j.bj else str(t)); if j.bj: ev("clochette", j.id)
				_suite(); return
			if not finie: _mises()
		"tours": if tour >= 0: agir(joueurs[tour].id, "rester", 0)
		"maison":
			var t: int = Cartes.vingtetun(centre)[0]
			if t < 17 and joueurs.any(func(j: Dictionary) -> bool: return j.mise > 0 and not j.dehors and not j.bj): centre.append(sabot.pop_back()); ev("carte"); reste = .9; annonce = "La maison a %d" % Cartes.vingtetun(centre)[0]
			else: _payer_tous(t)
		"fin": _mises()
func _payer_tous(t: int) -> void:
	var bjm := t == 21 and centre.size() == 2; annonce = "La maison saute à %d" % t if t > 21 else "Blackjack de la maison" if bjm else "La maison a %d" % t; phase = "fin"; reste = 5.5
	for j in joueurs:
		if j.mise == 0: continue
		var m: int = j.mise; var n: int = Cartes.vingtetun(j.main)[0]; var r := 0
		if j.bj: r = m if bjm else m + m * 3 / 2
		elif not j.dehors and not bjm: r = m * 2 if t > 21 or n > t else m if n == t else 0
		if r > 0: payer(j, r)
		dire(j, "Égalité" if r == m else "+%d" % (r - m) if r > m else "−%d" % m); if r > m: ev("jetons_gagnes", j.id, "gagne", r - m)
		bilan.append([j.id, r > m]); j.mise = 0
func rendre() -> void:
	for j in joueurs: payer(j, j.mise); j.mise = 0
func quitte(i: int) -> void:
	joueurs[i].part = true
	if phase == "tours" and i == tour: joueurs[i].dehors = true; _suite()
	elif phase == "mises": payer(joueurs[i], joueurs[i].mise); joueurs[i].mise = 0; retirer(i)   # rien n'est distribue : il reprend sa mise
	else: joueurs[i].dehors = true
func triches(j: Dictionary) -> Array: return [["cachee", "Voir la carte cachée", .64], ["miser", "Grossir ta mise en douce", .46]] if phase == "tours" and j.mise > 0 and not j.dehors else []
func tricher(j: Dictionary, n: String) -> String:
	if triches(j).is_empty(): return ""
	if n == "cachee": j.sait[0] = [1]; return "La maison cache un total de %d." % Cartes.vingtetun(centre)[0]
	var m := mini(maxi(j.mise / 2, 10), j.jetons); if m <= 0: return ""
	payer(j, -m); j.mise += m; return "%d jetons de plus sur ta mise." % m
func punir(i: int) -> void:
	if not phase in ["tours", "maison"] or joueurs[i].mise == 0: return
	joueurs[i].dehors = true; joueurs[i].bj = false; dire(joueurs[i], "Mise confisquée"); if phase == "tours" and i == tour: _suite()
func actions(j: Dictionary) -> Array:
	if phase == "mises" and j.mise == 0 and j.jetons > 0: return [["miser", 1, "Miser"]]
	if phase != "tours" or tour < 0 or joueurs[tour] != j: return []
	var r := [["carte", 1, "Carte"], ["rester", 2, "Rester"]]; if j.main.size() == 2 and j.jetons >= j.mise: r.append(["doubler", 3, "Doubler"])
	return r
func plus(j: Dictionary) -> Dictionary: return {"choix": [mini(10, j.jetons), mini(500, j.jetons), 10]} if phase == "mises" and j.mise == 0 else {}
func vue(id: int) -> Dictionary:
	var r := super(id); if _cache and centre.size() == 2: r.c = [centre[0], -1] if rang(id) < 0 or not joueurs[rang(id)].sait.has(0) else centre
	return r
func vue_joueur(j: Dictionary, _moi: bool) -> Dictionary: return {"main": j.main}
func bot(j: Dictionary) -> Array:
	if phase == "mises": return ["miser", g.randi_range(1, 6) * 10] if j.mise == 0 else []
	var t: int = Cartes.vingtetun(j.main)[0]; var m := mini(Cartes.rang(centre[0]), 10); return ["carte", 0] if t < 12 or t < 17 and m > 6 else ["rester", 0]
