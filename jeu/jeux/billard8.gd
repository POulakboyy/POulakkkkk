class_name Billard8 extends Stand
## Les regles du billard a huit billes et le partage des coups. Chaque machine calcule le meme coup ; l'hote tranche a la fin.
var b: Billard; var _joue := false; var _tireur := 0
func _init(j: Jeu, t: Billard) -> void: super(j, "Billard8"); b = t; neuf()
func ou() -> Vector3: return b.position
func titre() -> String: return "Billard"
func places_max() -> int: return 2
func libre() -> bool: return e.l.size() < 2
func neuf() -> void: e.t = 0; e.g = [0, 0]; e.fini = false; e.r = int(e.get("r", 0)) + 1; e.b = []; _joue = false   # g : 1 pleines, 2 rayees
static func juger(g: Array, t: int, tombees: Array, premiere: int, restent: Array) -> Dictionary:   # restent : billes encore sur la table apres le coup
	var gr := g.duplicate(); var mien: int = gr[t]; var avant := restent + tombees; var faute := ""; var noire := mien > 0 and not avant.any(func(n: int) -> bool: return camp(n) == mien)
	if 0 in tombees: faute = "la blanche est tombée"
	elif premiere < 0: faute = "aucune bille touchée"
	elif mien > 0 and camp(premiere) != mien and not (premiere == 8 and noire): faute = "mauvaise bille touchée"
	elif mien == 0 and premiere == 8: faute = "la noire touchée en premier"
	if 8 in tombees: return {"g": gr, "t": t, "gagne": t if faute == "" and noire else 1 - t, "txt": "la noire"}
	var bonnes := tombees.filter(func(n: int) -> bool: return n != 0)
	if mien == 0 and faute == "" and not bonnes.is_empty(): mien = camp(bonnes[0]); gr[t] = mien; gr[1 - t] = 3 - mien
	var rejoue: bool = faute == "" and bonnes.any(func(n: int) -> bool: return camp(n) == mien); return {"g": gr, "t": t if rejoue else 1 - t, "gagne": -1, "txt": faute, "rejoue": rejoue}
static func camp(n: int) -> int: return 0 if n == 8 or n == 0 else 1 if n < 8 else 2
func traiter(id: int, a: String, v: Variant) -> void:
	if a == "encore" and e.fini: neuf(); e.txt = ""; envoyer(); return
	if a == "tirer" and v is Array and v.size() == 2 and not e.fini and not _joue and not b.bouge and e.l[e.t % e.l.size()] == id: coup.rpc(id, float(v[0]), clampf(float(v[1]), .02, 1.), b.p.duplicate(), b.dedans.duplicate())
@rpc("authority", "call_local", "reliable") func coup(id: int, a: float, f: float, p: Array, d: Array) -> void:
	for i in 16: b.p[i] = p[i]; b.dedans[i] = d[i]
	b.tombees = []; b.premiere = -1; b.reste = 0.; b.tirer(Vector2(cos(a), sin(a)), f); _joue = true; _tireur = id
func _process(_dt: float) -> void:
	if not _joue or b.bouge: return
	_joue = false; if not Reseau.maitre() or e.l.is_empty(): return
	var restent := range(1, 16).filter(func(i: int) -> bool: return b.dedans[i]); e.b = [b.p.duplicate(), b.dedans.duplicate()]
	if e.l.size() == 1:
		e.txt = ""; if restent.is_empty(): neuf()
	else:
		var r := juger(e.g, e.t, b.tombees, b.premiere, restent); e.g = r.g; e.t = r.t; var qui_ := Reseau.nom(_tireur)
		if r.gagne >= 0: e.txt = ""; gagnant(e.l[r.gagne], "Billard"); return
		e.txt = "Faute : %s." % r.txt if r.txt != "" else "%s rejoue." % qui_ if r.rejoue else "À %s." % Reseau.nom(e.l[e.t])
	envoyer()
func recu(a: Dictionary) -> void:
	if e.r != a.get("r", 0): b.placer(); b.bouge = false; _joue = false
	elif e.b.size() == 2 and not b.bouge: for i in 16: b.p[i] = e.b[0][i]; b.dedans[i] = e.b[1][i]
	b._montrer()
func offres(q: Vector3) -> Array:
	var bd := (Vector2(q.x, q.z) - Vector2(b.position.x, b.position.z)).abs() - Vector2(b.a, b.b); var d := maxf(bd.x, bd.y); if d > .78 or actif: return []
	var l := []; var ou := Vector3(clampf(q.x, b.position.x - b.a, b.position.x + b.a), 1.08, clampf(q.z, b.position.z - b.b, b.position.z + b.b))
	if not inscrit():
		if e.l.size() < 2: l.append(["utiliser", "Jouer au billard", func() -> void: demander("entrer")])
	elif e.fini: l.append(["utiliser", "Encore une", func() -> void: demander("encore")])
	elif a_moi() and not b.bouge: l.append(["utiliser", "À toi de jouer", prendre])
	if inscrit(): l.append(["choix2", "Quitter la partie", func() -> void: demander("sortir")])
	return [d, ou, l] if not l.is_empty() else []
func prendre() -> void:
	super(); jeu.au_billard = true; jeu.mains.poser(); if jeu.mains.fume != null: jeu.mains.allumer()
	jeu.angle = (Vector2(b.a * .5, 0) - b.p[0]).angle(); jeu.tir = 0.
func quitter() -> void: jeu.au_billard = false; jeu.queue.visible = false; jeu.ligne.visible = false; jeu.joueur.p.accroupi = 0.; super(); jeu.joueur.lacet = jeu.joueur.cam.global_rotation.y
func jouer(dt: float) -> void:
	jeu.jouer_billard(dt); if Input.is_action_just_pressed("utiliser") or (not a_moi() and not b.bouge and jeu.tir >= 0.): quitter()
func panneau() -> Dictionary:
	if e.l.is_empty() or e.l.size() < 2 and not actif: return {}
	var x := []
	for i in e.l.size():
		var c: int = e.g[i]; var n := range(1, 16).filter(func(k: int) -> bool: return b.dedans[k] and k != 8 and (c == 1 and k < 8 or c == 2 and k > 8)).size() if c > 0 else 7; x.append([Reseau.nom(e.l[i]) + ["", ", pleines", ", rayées"][c], (str(n) if n > 0 else "la noire") if c > 0 or e.l.size() > 1 else "", i == e.t and not e.fini and e.l.size() > 1])
	return {"titre": titre() if e.l.size() > 1 else "Billard, seul", "lignes": x if e.l.size() > 1 else [], "txt": e.txt, "bas": "Maintiens le clic, relâche pour tirer" if actif and not b.bouge else "", "force": maxf(jeu.tir, 0.) if actif else 0.}
