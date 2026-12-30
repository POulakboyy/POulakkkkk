class_name JeuPoker extends Partie
## Texas hold'em sans limite, blindes 10 et 20, pots separes quand quelqu'un est a tapis.
const PB := 10; const GB := 20
var donneur := -1; var paquet: Array = []; var haut := 0; var pas := GB; var _total := {}; var _montre := false
func nom_jeu() -> String: return "Poker"
func commencer() -> void: installer(); _main()
func _peut(j: Dictionary) -> bool: return j.jetons > 0
func _main() -> void:
	for i in range(joueurs.size() - 1, -1, -1): if joueurs[i].get("part", false): retirer(i)
	installer(); centre = []; pot = 0; haut = 0; pas = GB; _total = {}; _montre = false; annonce = ""
	for j in joueurs: j.main = []; j.mise = 0; j.parle = ""; j.vu = false; j.sait = {}; j.dehors = j.jetons <= 0
	if vivants().size() < 2: phase = "attente"; finie = true; change = true; return
	phase = "encheres"; paquet = Cartes.paquet(g); donneur = suivant(donneur); ev("melange")
	for k in 2: for j in vivants(): j.main.append(paquet.pop_back())
	var deux := vivants().size() == 2; var p := donneur if deux else suivant(donneur); var q := suivant(p); _miser(joueurs[p], PB); _miser(joueurs[q], GB); haut = GB; dire(joueurs[p], "Petite blinde"); dire(joueurs[q], "Grosse blinde"); ev("carte_glisse"); _passer(q)
func rendre() -> void:
	if phase == "fin" or phase == "": return
	for j in joueurs: payer(j, int(_total.get(j.id, 0)))
	_total = {}
func _miser(j: Dictionary, n: int) -> int: n = mini(n, j.jetons); payer(j, -n); j.mise += n; _total[j.id] = int(_total.get(j.id, 0)) + n; return n
func _passer(i: int) -> void:   # au suivant qui doit encore parler, sinon carte suivante
	if vivants().size() == 1: _gagne_seul(); return
	var k := suivant(i, func(j: Dictionary) -> bool: return j.jetons > 0 and (not j.vu or j.mise < haut))
	var actifs := vivants().filter(func(j: Dictionary) -> bool: return j.jetons > 0)
	if k < 0 or (actifs.size() == 1 and actifs[0].mise >= haut): _rue()
	else: a_toi(k)
func _rue() -> void:
	for j in joueurs: pot += j.mise; j.mise = 0; j.vu = false; if not j.dehors and j.jetons > 0: j.parle = ""
	haut = 0; pas = GB; tour = -1; ev("jetons")
	if centre.size() == 5: _abattage(); return
	var n := 3 if centre.is_empty() else 1; paquet.pop_back()
	for i in n: centre.append(paquet.pop_back())
	ev("carte", 0, "", n); change = true
	if vivants().filter(func(j: Dictionary) -> bool: return j.jetons > 0).size() < 2: _montre = true; phase = "tapis"; reste = 2.2; return
	phase = "encheres"; _passer(donneur)
func _gagne_seul() -> void:
	for j in joueurs: pot += j.mise; j.mise = 0
	var j: Dictionary = vivants()[0]; payer(j, pot); annonce = "%s prend %d" % ["{%d}" % j.id, pot]; bilan.append([j.id, true]); _perdants([j.id]); ev("jetons_gagnes", j.id, "gagne", pot); pot = 0; phase = "fin"; tour = -1; reste = 4.
func _rendre_trop() -> void:   # ce que personne n'a pu suivre revient a celui qui l'a mis : ce n'est pas un gain
	var l := _total.values(); l.sort(); if l.size() < 2 or l[-1] == l[-2]: return
	var j := joueurs[rang(_total.find_key(l[-1]))]; if j.dehors: return
	var n: int = l[-1] - l[-2]; payer(j, n); _total[j.id] -= n; pot -= n
func _perdants(gagne: Array) -> void: for id: int in _total: if not id in gagne and int(_total[id]) > 0 and rang(id) >= 0: bilan.append([id, false])
func _abattage() -> void:
	_montre = true; phase = "fin"; tour = -1; var f := {}; var v := vivants()
	for j: Dictionary in v: f[j.id] = Cartes.force(j.main + centre); dire(j, f[j.id][1])
	_rendre_trop()
	var recu := {}; var niveaux := _total.values(); niveaux.sort(); var bas := 0
	for n: int in niveaux:
		if n <= bas: continue
		var part := 0; for id: int in _total: part += clampi(int(_total[id]) - bas, 0, n - bas)
		var l := v.filter(func(j: Dictionary) -> bool: return _total[j.id] >= n); if l.is_empty(): l = v
		var m: int = l.map(func(j: Dictionary) -> int: return f[j.id][0]).max(); var w := l.filter(func(j: Dictionary) -> bool: return f[j.id][0] == m)
		for i in w.size(): recu[w[i].id] = int(recu.get(w[i].id, 0)) + part / w.size() + (1 if i < part % w.size() else 0)
		bas = n
	var t := []
	for id: int in recu: payer(joueurs[rang(id)], recu[id]); t.append("{%d} %d" % [id, recu[id]]); bilan.append([id, true]); ev("jetons_gagnes", id, "gagne", recu[id])
	_perdants(recu.keys()); annonce = "Gagne : " + ", ".join(t); pot = 0; reste = 8.
func au_bout() -> void:
	if phase == "fin": _main()
	elif phase == "tapis": _rue()
	elif tour >= 0: agir(joueurs[tour].id, "suivre" if joueurs[tour].mise >= haut else "coucher", 0)
func agir(id: int, a: String, n: int) -> void:
	if phase != "encheres" or tour < 0 or joueurs[tour].id != id: return
	var j := joueurs[tour]; var d: int = haut - j.mise
	match a:
		"coucher": j.dehors = true; j.main = []; dire(j, "Se couche"); ev("carte_glisse", id)
		"suivre":
			if d <= 0: dire(j, "Parole"); ev("pouce", id, "toc")
			else: _miser(j, d); dire(j, "Tapis !" if j.jetons == 0 else "Suit"); ev("jeton", id)
		"relancer":
			var cible := clampi(n, mini(haut + pas, j.mise + j.jetons), j.mise + j.jetons); if cible <= haut: agir(id, "suivre", 0); return
			pas = maxi(pas, cible - haut); _miser(j, cible - j.mise); haut = cible
			for x in joueurs: if x.id != id: x.vu = false
			dire(j, "Tapis !" if j.jetons == 0 else "Relance à %d" % haut); ev("jetons", id)
		_: return
	j.vu = true; _passer(tour)
func quitte(i: int) -> void:
	var j := joueurs[i]; j.part = true
	if phase in ["encheres", "tapis"] and not j.dehors:
		if i == tour: agir(j.id, "coucher", 0)
		else: j.dehors = true; j.main = []; if vivants().size() == 1: _gagne_seul()
	elif phase == "attente": retirer(i)
func triches(j: Dictionary) -> Array: return [["regarder", "Regarder une carte du voisin", .70], ["manche", "Sortir un as de la manche", .45]] if phase == "encheres" and not j.dehors and j.main.size() == 2 else []
func tricher(j: Dictionary, n: String) -> String:
	if triches(j).is_empty(): return ""
	if n == "regarder":
		var x := voisin(j, "main"); if x.is_empty(): return ""
		var k: int = 0 if not j.sait.get(x.id, {}).has(0) else 1; savoir(j, x, k, x.main[k]); return "Tu as vu une carte de {%d}." % x.id
	var a := -1; for i in paquet.size(): if Cartes.rang(paquet[i]) == 14: a = i
	if a < 0: a = range(paquet.size()).reduce(func(m: int, i: int) -> int: return i if Cartes.rang(paquet[i]) > Cartes.rang(paquet[m]) else m, 0)
	var f := 0 if Cartes.rang(j.main[0]) < Cartes.rang(j.main[1]) else 1; var c: int = j.main[f]; j.main[f] = paquet[a]; paquet[a] = c; return "La carte est passée."
func punir(i: int) -> void:
	var j := joueurs[i]; if j.dehors or not phase in ["encheres", "tapis"]: return
	if i == tour: agir(j.id, "coucher", 0)
	else: j.dehors = true; j.main = []; if vivants().size() == 1: _gagne_seul()
	dire(j, "Main annulée")
func actions(j: Dictionary) -> Array:
	if phase != "encheres" or tour < 0 or joueurs[tour] != j: return []
	var d: int = haut - j.mise; var r := [["suivre", 1, "Parole" if d <= 0 else "Suivre %d" % mini(d, j.jetons)]]; if j.jetons > d: r.append(["relancer", 2, "Relancer à"])
	r.append(["coucher", 3, "Se coucher"]); return r
func plus(j: Dictionary) -> Dictionary:
	var r := {}; if centre.size() >= 3 and j.main.size() == 2 and not j.dehors: r.txt2 = Cartes.force(j.main + centre)[1]
	if phase == "encheres" and tour >= 0 and joueurs[tour] == j: var m: int = j.mise + j.jetons; r.choix = [mini(haut + pas, m), m, GB / 2]
	return r
func vue_joueur(j: Dictionary, moi: bool) -> Dictionary: return {"main": j.main if moi or _montre and not j.dehors else j.main.map(func(_c: int) -> int: return -1), "d": joueurs.find(j) == donneur}
func bot(j: Dictionary) -> Array:
	var d: int = haut - j.mise; var f := .0
	if centre.is_empty(): var a := Cartes.rang(j.main[0]); var b := Cartes.rang(j.main[1]); f = (a + b) / 30. + (.35 if a == b else 0.) + (.08 if j.main[0] / 13 == j.main[1] / 13 else 0.)
	else: var c: int = Cartes.force(j.main + centre)[0] >> 20; var seul: int = Cartes.force(centre + ([] if centre.size() == 5 else []))[0] >> 20 if centre.size() == 5 else 0; f = .32 + .22 * (c - seul)
	f += g.randf_range(-.18, .18); var cher := float(d) / maxf(pot + haut * 2., 1.)
	if f > .85 and j.jetons > d: return ["relancer", haut + maxi(pas, int((pot + haut) * g.randf_range(.4, .9)) / 10 * 10)]
	return ["suivre", 0] if d <= 0 or f > .30 + cher * .55 else ["coucher", 0]
