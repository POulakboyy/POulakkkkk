extends SceneTree
## Regles des jeux de table : des milliers de parties jouees par des bots, rien ne se perd et rien ne se bloque. godot --headless --path jeu -s outils/essai_jeux.gd
var rate := 0
func ok(t: String, b: bool) -> void:
	rate += int(not b)
	print("ok   " if b else "RATE ", t)
func _init() -> void:
	ok("code aller-retour", Reseau.depuis_code(Reseau.vers_code("86.212.7.91", 24547)) == ["86.212.7.91", 24547] and Reseau.depuis_code(Reseau.joli(Reseau.vers_code("255.0.10.1", 24545)).to_lower()) == ["255.0.10.1", 24545])
	var c := Reseau.vers_code("86.212.7.91", 24545); var faux := 0; for i in 8: for l in 31: var x := c; x[i] = Reseau.LETTRES[(Reseau.LETTRES.find(c[i]) + l + 1) % 32]; faux += int(not Reseau.depuis_code(x).is_empty())
	ok("faute de frappe reperee (%d sur 248 passent)" % faux, faux < 16)
	var f := func(l: Array) -> int: return Cartes.force(l)[0]
	var nm := func(l: Array) -> String: return Cartes.force(l)[1]
	ok("mains : " + ", ".join([nm.call([0, 12, 11, 10, 9, 20, 33]), nm.call([0, 13, 26, 39, 5, 6, 7]), nm.call([0, 13, 26, 5, 18, 7, 9]), nm.call([0, 1, 15, 29, 43, 8, 22]), nm.call([13, 1, 15, 29, 43, 8, 22])]), nm.call([0, 12, 11, 10, 9, 20, 33]) == "Quinte flush royale" and nm.call([0, 13, 26, 39, 5, 6, 7]) == "Carré d'as" and nm.call([0, 13, 26, 5, 18, 7, 9]) == "Full aux as par les six" and nm.call([0, 14, 15, 29, 43, 8, 22]) == "Suite")
	ok("ordre des mains", f.call([0, 1, 2, 3, 17]) < f.call([0, 2, 4, 6, 9]) and f.call([0, 13, 1, 2, 4]) > f.call([12, 25, 11, 10, 9]) and f.call([0, 13, 12, 2, 4]) > f.call([0, 13, 11, 10, 9]))
	ok("vingt et un", Cartes.vingtetun([0, 12])[0] == 21 and Cartes.vingtetun([0, 13, 8])[0] == 21 and Cartes.vingtetun([12, 11, 5])[0] == 26)
	var q := OS.get_cmdline_user_args(); for i in 4: if q.is_empty() or str(i) in q: _jouer([JeuPoker, JeuDes, JeuMenteur, JeuBlackjack][i])
	print("FIN ", rate, " rate"); quit(rate)
func _jouer(cl: Variant) -> void:
	var g := RandomNumberGenerator.new(); g.seed = 4; var pas_tot := 0; var manches := 0; var bloque := 0; var perdu := 0; var gagne := {}; var fuite := 0; var triche := 0; var punis := 0; var su := false; var nom := ""; var t0 := Time.get_ticks_msec()
	for k in (150 if cl != JeuPoker else 60):
		var p: Partie = cl.new(); p.g.seed = k; nom = p.nom_jeu(); var n := g.randi_range(2, 6) if cl != JeuBlackjack else g.randi_range(1, 4); var avant := 0
		for i in n: p.entrer(i + 1, i, 1000); avant += 1000
		p.commencer(); var pas := 0; var etait := -1
		while not p.finie and pas < 3000:
			pas += 1; for j: Dictionary in p.joueurs.duplicate():
				if p.finie: break
				var a := p.actions(j); if a.is_empty(): continue
				var b := p.bot(j); if g.randf() < .03: b = ["n'importe quoi", 999]
				if b.is_empty(): continue
				if not a.any(func(x: Array) -> bool: return x[0] == b[0]) and b[0] != "n'importe quoi": bloque += 1
				p.agir(j.id, b[0], b[1])
				if g.randf() < .05: var t := p.triches(j); if not t.is_empty(): triche += int(p.tricher(j, t[g.randi_range(0, t.size() - 1)][0]) != ""); su = su or not j.sait.is_empty()
				if g.randf() < .02 and p.rang(j.id) >= 0: p.punir(p.rang(j.id)); punis += 1
			if g.randf() < .002 and p.joueurs.size() > 1: p.sortir(p.joueurs[g.randi_range(0, p.joueurs.size() - 1)].id)
			for j: Dictionary in p.joueurs:   # un joueur ne voit jamais le jeu des autres
				var v := p.vue(j.id); p.evts = []; if v.act.size() > 4: fuite += 1
				for q: Dictionary in v.p: if q.id != j.id and j.sait.is_empty() and cl in [JeuDes, JeuMenteur] and p.phase in ["annonces", "pose"] and (q.get("des", []).any(func(d: int) -> bool: return d > 0) or q.get("main", []).any(func(d: int) -> bool: return d >= 0)): fuite += 1
			if p is JeuPoker and p.phase == "encheres":
				var toutes: Array = p.centre + p.paquet; for j: Dictionary in p.joueurs: toutes += j.main
				var vues := {}; for c: int in toutes: fuite += int(vues.has(c)); vues[c] = 1
			p.temps(1.)
			if p is JeuPoker and p.phase == "fin": manches += 1; if manches > 40 * (k + 1): break
		pas_tot += pas; if pas >= 3000 and cl != JeuBlackjack: bloque += 1
		if cl != JeuBlackjack:   # ce que les uns perdent, les autres le gagnent
			var parti := p.pot
			for id: int in p.gains: parti += p.gains[id]
			if cl == JeuPoker: for j: Dictionary in p.joueurs: parti += j.mise
			perdu += int(parti != 0)
		for b: Array in p.bilan: if b[1]: gagne[b[0]] = int(gagne.get(b[0], 0)) + 1
	ok("%s : %d tours, bloque %d, jetons perdus %d, fuites %d, triches %d, punis %d, victoires %s, %d ms" % [nom, pas_tot, bloque, perdu, fuite, triche, punis, gagne, Time.get_ticks_msec() - t0], bloque == 0 and perdu == 0 and fuite == 0 and triche > 20 and punis > 20)
