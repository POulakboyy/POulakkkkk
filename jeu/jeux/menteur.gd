class_name JeuMenteur extends Partie
## Le Seau : on pose des cartes face cachee en jurant que ce sont les bonnes. Qui se fait prendre tire la chainette ; une fois sur six, c'est le seau d'eau.
const ENTREE := 50; const FIG := {10: "Valets", 11: "Dames", 12: "Rois"}; const JOKER := 52
var figure := 12; var pose: Array = []; var auteur := -1; var tas := 0; var _montre := false; var _perd := -1; var _mouille := false
func nom_jeu() -> String: return "Le Seau"
func commencer() -> void:
	installer(); pot = 0
	for j in joueurs: j.dehors = false; j.mise = 0; j.tire = 0; j.seau = g.randi_range(1, 6); var e := mini(ENTREE, j.jetons); payer(j, -e); pot += e
	ev("jetons"); _donner(g.randi_range(0, joueurs.size() - 1))
func _donner(i: int) -> void:
	var l := []; var v := vivants().size(); var n := 6 if v <= 4 else 9
	for f: int in FIG: for k in n: l.append(f + 13 * (k % 4))
	for k in (2 if v <= 4 else 3): l.append(JOKER)
	for a in range(l.size() - 1, 0, -1): var b := g.randi_range(0, a); var x: int = l[a]; l[a] = l[b]; l[b] = x
	for j in joueurs: j.main = []; j.sait = {}; j.parle = ""; for k in (0 if j.dehors else 5): j.main.append(l.pop_back())
	figure = FIG.keys()[g.randi_range(0, 2)]; pose = []; auteur = -1; tas = 0; centre = []; _montre = false; _perd = -1; phase = "pose"; annonce = "On joue les %s" % FIG[figure]; ev("melange"); ev("carte_glisse"); a_toi(i)
func bonne(c: int) -> bool: return c == JOKER or c % 13 == figure
func agir(id: int, a: String, n: int) -> void:
	if phase != "pose" or tour < 0 or joueurs[tour].id != id: return
	var j := joueurs[tour]
	if a == "poser" and not _force():
		var l := []; for i in j.main.size(): if n & 1 << i: l.append(i)
		if l.is_empty() or l.size() > 3: return
		pose = l.map(func(i: int) -> int: return j.main[i]); l.reverse(); for i: int in l: j.main.remove_at(i)
		tas += pose.size(); auteur = tour; centre = pose.map(func(_c: int) -> int: return -1); var s: String = FIG[figure]; dire(j, "%d %s" % [pose.size(), s if pose.size() > 1 else s.left(-1)]); for x in joueurs: x.sait = {}
		ev("carte", id, "pose", pose.size()); a_toi(suivant(tour, func(x: Dictionary) -> bool: return not x.main.is_empty()))
	elif a == "menteur" and auteur >= 0:
		var ment := not pose.all(bonne); _montre = true; centre = pose; _perd = auteur if ment else tour; tour = -1; dire(j, "Menteur !"); phase = "montre"; annonce = "{%d} mentait !" % joueurs[_perd].id if ment else "C'était vrai. {%d} s'est trompé." % joueurs[_perd].id; annonce = annonce.replace("s'est trompé", "tire la chaînette"); ev("carte", id, "retourne"); ev("foule" if ment else "rire", joueurs[_perd].id, "perd"); reste = 4.
func _force() -> bool: return auteur >= 0 and joueurs.filter(func(x: Dictionary) -> bool: return not x.dehors and not x.main.is_empty()).size() <= 1   # plus personne derriere : il faut croire ou accuser
func au_bout() -> void:
	match phase:
		"pose": if tour >= 0: agir(joueurs[tour].id, "menteur", 0) if _force() else agir(joueurs[tour].id, "poser", 1)
		"montre":
			var j := joueurs[_perd]; j.tire += 1; _mouille = j.tire >= j.seau; phase = "chaine"; annonce = "{%d} tire la chaînette… (%d sur 6)" % [j.id, j.tire]; ev("tic", j.id, "chaine"); reste = 2.6
		"chaine":
			var j := joueurs[_perd]
			if _mouille: j.dehors = true; j.main = []; annonce = "Plouf. {%d} est trempé." % j.id; dire(j, "Trempé"); ev("plouf", j.id, "seau"); ev("rire", j.id)
			else: annonce = "Rien. Encore sec."; dire(j, "Sec"); ev("souffle", j.id)
			phase = "suite"; reste = 3.4
		"suite": if not _fini(): _donner(_perd if not joueurs[_perd].dehors else suivant(_perd))
		"fin": finie = true
func _fini() -> bool:
	if vivants().size() > 1: return false
	phase = "fin"; tour = -1; reste = 6.; if vivants().is_empty() and _perd >= 0: joueurs[_perd].dehors = false   # le dernier au sec est parti : le trempe garde la mise
	if vivants().size() == 1: var j: Dictionary = vivants()[0]; payer(j, pot); annonce = "{%d} reste au sec et prend %d jetons" % [j.id, pot]; ev("jetons_gagnes", j.id, "gagne", pot); for x in joueurs: bilan.append([x.id, x.id == j.id])
	pot = 0; change = true; return true
func quitte(i: int) -> void:
	joueurs[i].part = true; if phase == "fin": return
	joueurs[i].dehors = true; joueurs[i].main = []; if _fini(): return
	if phase == "pose":
		if i == tour or i == auteur: _donner(suivant(i))
	elif i == _perd and phase != "suite": _donner(suivant(i))
func triches(j: Dictionary) -> Array: return [["retourner", "Soulever les cartes posées", .64], ["changer", "Changer une mauvaise carte", .52]] if phase == "pose" and not j.dehors else []
func tricher(j: Dictionary, n: String) -> String:
	if triches(j).is_empty(): return ""
	if n == "retourner":
		if auteur < 0 or joueurs[auteur] == j or pose.is_empty(): return ""
		j.sait[0] = pose.duplicate(); return ("{%d} dit vrai." if pose.all(bonne) else "{%d} ment.") % joueurs[auteur].id
	for k in j.main.size(): if not bonne(j.main[k]): j.main[k] = figure + 13 * g.randi_range(0, 3); return "Une bonne carte de plus."
	return "Tes cartes étaient déjà bonnes."
func punir(i: int) -> void:
	if phase != "pose" or joueurs[i].dehors: return
	_montre = true; centre = pose; _perd = i; tour = -1; phase = "montre"; annonce = "{%d} trichait et tire la chaînette !" % joueurs[i].id; ev("foule", joueurs[i].id, "perd"); reste = 4.
func vue(id: int) -> Dictionary:
	var r := super(id); var i := rang(id); if i >= 0 and phase == "pose" and joueurs[i].sait.has(0): r.c = joueurs[i].sait[0]
	return r
func actions(j: Dictionary) -> Array:
	if phase != "pose" or tour < 0 or joueurs[tour] != j: return []
	var r := [] if _force() else [["poser", 1, "Poser"]]; if auteur >= 0: r.append(["menteur", 2, "Menteur !"])
	return r
func plus(j: Dictionary) -> Dictionary: return {"prendre": 3 if phase == "pose" and tour >= 0 and joueurs[tour] == j and not _force() else 0, "txt2": "Chaînette tirée %d fois sur 6" % j.tire if not j.dehors else "Tu es trempé. Regarde les autres mentir.", "fig": figure}
func vue_joueur(j: Dictionary, moi: bool) -> Dictionary: return {"main": j.main if moi else j.main.map(func(_c: int) -> int: return -1), "tire": j.tire}
func bot(j: Dictionary) -> Array:
	var b := []; var m := []
	for i in j.main.size():
		if bonne(j.main[i]): b.append(i)
		else: m.append(i)
	if auteur >= 0: var doute := .10 + .16 * pose.size() + (.25 if joueurs[auteur].main.is_empty() else 0.) + .08 * maxf(b.size() - 1, 0); if _force() or g.randf() < doute: return ["menteur", 0]
	var l := []
	if not b.is_empty() and g.randf() < .72: l = b.slice(0, g.randi_range(1, mini(b.size(), 2)))
	else: l = m.slice(0, g.randi_range(1, mini(maxi(m.size(), 1), 2)))
	if l.is_empty(): l = [0]
	return ["poser", l.reduce(func(a: int, i: int) -> int: return a | 1 << i, 0)]
