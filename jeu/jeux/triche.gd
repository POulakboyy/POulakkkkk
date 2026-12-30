class_name Triche extends Node3D
## Tricher, se faire voir, accuser. L'hote tire au sort et juge ; la chance depend de qui regarde, de ce qu'on a deja tente et du bruit autour.
const GESTE := 23; const DUREE := 2.3; const APRES := 1.3; const RATE := 4.5; const FAUX := 40
var jeu: Jeu; var en := {}; var chaleur := {}; var _calme := {}; var bruit := -99.; var _t := 0.; var _bots := 25.   # chez l'hote
var ouvert := false; var vue := {}; var moi_t := -1.; var _ferme := -1; var _demande := 0.; var verdict := {}; var _seau: Node3D; var _chute := -1.; var _sur: Marcheur
func _init(j: Jeu) -> void: jeu = j; name = "Triche"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _seau = Materiel.seau(); _seau.visible = false; add_child(_seau)
func occupe() -> bool: return ouvert or _ferme >= Engine.get_process_frames()
func fermer() -> void: if ouvert: ouvert = false; _ferme = Engine.get_process_frames() + 1

# ------------------------------------------------------------------ de quoi on parle
func sujet(id: int) -> Node3D:   # la partie ou ce joueur est engage
	for t in jeu.tables:
		if Reseau.maitre():
			if t.partie != null and t._pret and t.partie.rang(id) >= 0: return t
		elif not t.vue.is_empty() and t.vue.p.any(func(p: Dictionary) -> bool: return p.id == id): return t
	var g := jeu.qui(id); if g == null: return null
	for s in jeu.stands: if id in s.e.l and s.e.l.size() > 1 and not s.e.fini and g.global_position.distance_to(s.ou()) < 5.: return s
	return null
func ruses(id: int) -> Array:   # [[nom, texte, chance de base]]
	var s := sujet(id); if s == null: return []
	if s is Table: var p: Partie = s.partie; return p.triches(p.joueurs[p.rang(id)])
	return (s as Stand).triches(s.e.l.find(id))
func regardeurs(id: int) -> Array:   # ceux dont le regard tombe sur lui
	var g := jeu.qui(id); var r := []; if g == null: return r
	var ou := g.global_position + Vector3(0, g.taille * .7, 0)
	for x: int in presents():
		var a := jeu.qui(x); if x == id or a == null or a.p.chute != null: continue
		var de := a.global_position + Vector3(0, a.taille * .8, 0); if de.distance_to(ou) > 7.: continue
		var d: Vector3 = -jeu.joueur.cam.global_basis.z if a == jeu.joueur else (a.p.regard as Vector3) - de if a.p.regard != null else a.p.global_basis.z
		if d.normalized().dot((ou - de).normalized()) > .94: r.append(x)
	return r
func presents() -> Array:
	var l := [Reseau.moi()] + jeu.invites.keys(); for i in jeu.potes.size(): l.append(-i - 1)
	return l
func chance(id: int, base: float, vus: int) -> float:
	var autres := 0.; for x: int in jeu.invites: if x != id: autres += .02
	return clampf(base + (.18 if _t - bruit < 5. else 0.) - .12 * vus - float(chaleur.get(id, 0.)) + autres * .5, .06, .93)

# ------------------------------------------------------------------ chez l'hote
@rpc("any_peer", "call_local", "reliable") func demande(a: String, n: int) -> void:
	if not Reseau.maitre(): return
	var id := multiplayer.get_remote_sender_id(); if id == 0: id = 1
	match a:
		"voir":
			var l := ruses(id); var v := regardeurs(id); _a(id, prive, [{"l": l.map(func(x: Array) -> Array: return [x[0], x[1], roundi(chance(id, x[2], v.size()) * 100.)]), "vus": v, "calme": _t - bruit < 5.}])
		"tenter": tenter(id, n)
		"accuser": accuser(id, n)
func _a(id: int, f: Callable, a: Array) -> void:
	if id == Reseau.moi(): f.callv(a)
	elif Reseau.ici.membres.has(id): f.rpc_id.callv([id] + a)
func tenter(id: int, n: int) -> bool:
	var l := ruses(id); if en.has(id) or n < 0 or n >= l.size(): return false
	var p := chance(id, l[n][2], regardeurs(id).size()); en[id] = {"n": l[n][0], "t": 0., "ok": randf() < p, "fait": false, "s": sujet(id)}; chaleur[id] = float(chaleur.get(id, 0.)) + .20
	if id < 0: jeu.qui(id).p.gesticuler(GESTE)
	else: _a(id, commence, [])
	return true
func _tenir(dt: float) -> void:
	_t += dt
	for id: int in chaleur.keys(): chaleur[id] = maxf(chaleur[id] - dt * .006, 0.)
	for id: int in en.keys():
		var x: Dictionary = en[id]; x.t += dt; var g := jeu.qui(id)
		if g == null or not is_instance_valid(x.s) or sujet(id) != x.s: en.erase(id); _a(id, prive, [{"fin": "Trop tard, la partie a changé."}]) if id > 0 else null; continue
		if not x.fait and g.p.chute != null:
			en.erase(id); if id > 0: _a(id, prive, [{"fin": "Raté : tu es par terre."}])
		elif not x.fait and x.t > DUREE:
			x.fait = true
			if x.ok:
				var dit: String = (x.s as Table).partie.tricher((x.s as Table).partie.joueurs[(x.s as Table).partie.rang(id)], x.n) if x.s is Table else (x.s as Stand).tricher(x.s.e.l.find(id), x.n)
				if x.s is Table: x.s.partie.change = true
				if id > 0: _a(id, prive, [{"fin": dit if dit != "" else "Trop tard, la partie a changé.", "ok": dit != ""}])
			else:
				tombe.rpc(id); var bots := presents().filter(func(b: int) -> bool: return b < 0 and b != id and jeu.qui(b).global_position.distance_to(g.global_position) < 5.)
				if not bots.is_empty() and randf() < .8: x.bot = bots.pick_random(); x.quand = x.t + randf_range(1.1, 2.6)
				elif x.s is Table and x.s.name == "Blackjack" and randf() < .7: x.bot = 0; x.quand = x.t + randf_range(1.1, 2.)
		if en.has(id) and x.has("quand") and x.t > x.quand: _pris(id, x.bot)
		elif x.fait and x.t > DUREE + (APRES if x.ok else RATE): en.erase(id)
	if Reseau.seul(): _bots -= dt; if _bots < 0.: _bots = randf_range(28., 60.); _bot()
func _bot() -> void:   # les habitues trichent aussi : a toi de les prendre
	for t in jeu.tables: if t.partie != null and t.essai and t._pret: var l: Array = t.partie.joueurs.filter(func(j: Dictionary) -> bool: return j.id < 0 and not j.dehors); l.shuffle(); for j: Dictionary in l: if tenter(j.id, randi() % 2): return
func accuser(id: int, a: int) -> void:
	var g := jeu.qui(id); var v := jeu.qui(a); if id == a or g == null or v == null or g.global_position.distance_to(v.global_position) > 9. or _t < _calme.get(id, -9.): return
	_calme[id] = _t + 5.
	if en.has(a): _pris(a, id); return
	if sujet(a) == null: return
	var n := payer(id, -FAUX); payer(a, -n); juge.rpc({"g": false, "qui": a, "par": id, "n": -n})
func _pris(id: int, par: int) -> void:
	var x: Dictionary = en[id]; en.erase(id); var s: Node3D = x.s; var b := bourse(id); var n := -payer(id, -mini(clampi(b / 10, 40, 300) / 10 * 10, b)); if par != 0: payer(par, n)
	if s is Table:
		var p: Partie = s.partie; if p != null and p.rang(id) >= 0: p.punir(p.rang(id)); p.change = true
	elif id in s.e.l: (s as Stand).punir(s.e.l.find(id)); s.envoyer()
	chaleur[id] = float(chaleur.get(id, 0.)) + .25; juge.rpc({"g": true, "qui": id, "par": par, "n": n})
func bourse(id: int) -> int:
	for t in jeu.tables: if t.partie != null: var i := t.partie.rang(id); if i >= 0: return t.partie.joueurs[i].jetons
	return int(Reseau.ici.membres[id].jetons) if Reseau.ici.membres.has(id) else 0
func payer(id: int, n: int) -> int:   # rend ce qui a vraiment bouge
	for t in jeu.tables: if t.partie != null: var i := t.partie.rang(id); if i >= 0: var j: Dictionary = t.partie.joueurs[i]; n = maxi(n, -int(j.jetons)); t.partie.payer(j, n); return n
	if id <= 0 or Reseau.seul() or not Reseau.ici.membres.has(id): return n if id <= 0 else 0
	n = maxi(n, -int(Reseau.ici.membres[id].jetons)); Reseau.ici.membres[id].jetons = int(Reseau.ici.membres[id].jetons) + n; _a(id, compte, [n]); return n
@rpc("authority", "reliable") func compte(n: int) -> void: Carnet.gagner(n)

# ------------------------------------------------------------------ chez chacun
@rpc("authority", "reliable") func commence() -> void: moi_t = 0.; fermer(); jeu.joueur.p.gesticuler(GESTE); Carnet.d.triches += 1; Carnet.ecrire()
@rpc("authority", "reliable") func prive(v: Dictionary) -> void:
	if v.has("fin"): moi_t = -1.; Reseau.ici.dit.emit(Table.lire(v.fin)); Son.bruit("cran" if v.get("ok", false) else "clic_vide", jeu.joueur.global_position + Vector3.UP, .4)
	else: vue = v; if v.l.is_empty(): fermer()
@rpc("authority", "call_local", "reliable") func tombe(id: int) -> void:   # rate : une carte glisse de la manche, tout le monde peut la voir
	var g := jeu.qui(id); if g == null: return
	var o := g.p.monde(g.p.P[g.p.N.mainD]); Son.bruit("carte", o, 1.); Son.bruit("stupeur", o, .5)
	for i in 3:
		var c := Objets.piece(Materiel.carte([0, 38, 12][i]), Materiel.mat_carte()); add_child(c); c.global_position = o; c.scale = Vector3.ONE * 1.6; var sol := Vector3(o.x, 0., o.z) + g.global_basis.z * randf_range(.05, .3) + g.global_basis.x * randf_range(-.45, .45); sol.y = g.global_position.y - (.47 if g.siege != null else 0.) + .012; sol.y = maxf(sol.y, .012)
		var w := create_tween(); w.set_parallel(); w.tween_property(c, "global_position", sol, .75 + i * .12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.tween_property(c, "rotation", Vector3(TAU * (i + 1), randf() * TAU, 0), .75 + i * .12); w.chain().tween_interval(6.); w.chain().tween_callback(c.queue_free)
	if id == Reseau.moi(): moi_t = -1.; Reseau.ici.dit.emit("Une carte t'échappe. Pourvu que personne ne parle…"); Manette.vibre(.5, .7, .3)
	elif jeu.joueur.global_position.distance_to(g.global_position) < 6.: Reseau.ici.dit.emit("Des cartes tombent de la manche de %s." % Table.nom_de(id))
@rpc("authority", "call_local", "reliable") func juge(v: Dictionary) -> void:
	v.t = 0.; verdict = v; var g := jeu.qui(v.qui); var a := jeu.qui(v.par) if v.par != 0 else null; if g == null: return
	var ou := g.p.monde(g.p.P[g.p.N.tete]); var pres := jeu.joueur.global_position.distance_to(ou) < 9.
	if a != null and a.p.chute == null and (a == jeu.joueur or v.par < 0): a.p.gesticuler(5)
	jeu.emotion("honte" if v.g else "rire", ou, g)
	if v.g:
		jeu.defis.compte(v.qui, "pris"); Son.bruit("coup_theatre", ou, .9); Son.bruit("foule", ou, .6); _chute = 0.; _sur = g; if moi_t >= 0.: moi_t = -1.
		if v.qui == Reseau.moi(): Carnet.d.pris += 1; Carnet.ecrire()
		elif v.par == Reseau.moi(): Carnet.d.denonces += 1; Carnet.ecrire()
		if pres and Reglages.d.ralenti: Engine.time_scale = .30; await get_tree().create_timer(.55, true, false, true).timeout; Engine.time_scale = 1.
	else: Son.bruit("rire", ou, .8); if a != null and v.par == Reseau.moi(): Manette.vibre(.3, .3, .2)
	if v.g and g.p.chute == null and (g == jeu.joueur or v.qui < 0): g.p.gesticuler(12)
func cible() -> int:   # celui que je regarde
	var c := jeu.joueur.cam; var r := 0; var m := .90
	for x: int in presents():
		var g := jeu.qui(x); if x == Reseau.moi() or g == null: continue
		var d := g.global_position + Vector3(0, g.taille * .7, 0) - c.global_position; if d.length() > 8.: continue
		var k := (-c.global_basis.z).dot(d.normalized()); if k > m: m = k; r = x
	return r
func denoncer() -> void:
	var c := cible(); if c == 0: Reseau.ici.dit.emit("Regarde celui que tu veux accuser."); return
	jeu.joueur.p.gesticuler(5); demande.rpc_id(1, "accuser", c)
func _process(dt: float) -> void:
	if Reseau.maitre(): _tenir(dt)
	if moi_t >= 0.: moi_t += dt; if moi_t > DUREE + 1.5: moi_t = -1.
	if not verdict.is_empty(): verdict.t += dt / maxf(Engine.time_scale, .1); if verdict.t > 5.: verdict = {}
	_verser(dt)
	var j := jeu.joueur; if j == null or not j.actif: fermer(); return
	var roue: bool = Roue.ici != null and Roue.ici.ouverte
	if Input.is_action_just_pressed("accuser") and not Manette.active or roue and Manette.active and Input.is_action_just_pressed("choix3"): denoncer()
	if roue: fermer(); return
	if Input.is_action_just_pressed("tricher") and (not Manette.active or a_portee()):
		if ouvert: fermer()
		elif moi_t < 0. and sujet(Reseau.moi()) != null: ouvert = true; vue = {}; _demande = 0.; Son.bruit("carte", j.global_position + Vector3.UP, .3)
	if not ouvert: return
	_demande -= dt; if _demande <= 0.: _demande = .3; demande.rpc_id(1, "voir", 0)
	if Input.is_action_just_pressed("tomber"): fermer(); return
	for i in vue.get("l", []).size(): if Input.is_action_just_pressed("choix%d" % (i + 1)): demande.rpc_id(1, "tenter", i); fermer(); return
func a_portee() -> bool: return sujet(Reseau.moi()) != null
func _verser(dt: float) -> void:   # le seau de la maison, pour les tricheurs
	if _chute < 0. or not is_instance_valid(_sur): _seau.visible = false; return
	_chute += dt; var h := _sur.p.monde(_sur.p.P[_sur.p.N.tete]) + Vector3(0, .62, 0); var av := _sur.global_basis.orthonormalized().z; var e := smoothstep(0., .18, _chute) * (1. - smoothstep(1.9, 2.3, _chute)); _seau.visible = true; _seau.scale = Vector3.ONE * maxf(e, .01); _seau.global_position = h - av * .05; _seau.rotation = Vector3(0, atan2(av.x, av.z), 0); _seau.rotate_object_local(Vector3.RIGHT, 2.2 * smoothstep(.12, .36, _chute))
	if _chute > .20 and _chute < .85: jeu.eau.verser(h + av * .06, int(dt * 260.))
	if _chute > .42 and _chute - dt <= .42: _sur.p.mouiller(); _sur.p.tasse.v -= 3.; Son.bruit("plouf", h, .8); if _sur == jeu.joueur: Carnet.d.trempe += 1; Carnet.ecrire(); Manette.vibre(.7, .7, .4)
	if _chute > 2.4: _chute = -1.; _seau.visible = false
