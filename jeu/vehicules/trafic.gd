class_name Trafic extends Node3D
## Les gens du quartier : trois conducteurs qui font le tour en boucle, trois passants, Gustave a sa friterie. L'hote conduit les voitures ; les passants suivent la meme horloge chez tout le monde.
const HX := 62.; const HY := 20.; const RC := 14.; const CX := 0.; const CZ := 38.5; const LX := HX - RC; const LZ := HY - RC; const TOUR := 4. * (LX + LZ) + TAU * RC; const N0 := 101
const GENS := [
	{"nom": "Raymond", "e": "canard", "t": ["h_chemise", "avantbras", "b_short", "mollets", "pieds", "c_bonnet"], "c": {"haut": "8a5a34"}, "engin": 6, "sens": 1, "v": 7.4, "s": 40.}, {"nom": "Monique", "e": "cochon", "t": ["h_veste", "b_jean", "chaussures", "l_soleil"], "c": {"haut": "c2517a"}, "engin": 7, "sens": -1, "v": 6.2, "s": 150.}, {"nom": "Kévin", "e": "lapin", "t": ["h_hoodie", "b_jean", "chaussures", "c_casquette", "a_chaine"], "c": {"haut": "2f6f9a"}, "engin": 8, "sens": 1, "v": 10.5, "s": 210.},
	{"nom": "Josiane", "e": "chat", "t": ["h_chemise", "avantbras", "b_jean", "chaussures", "l_rondes"], "c": {"haut": "4f7f5a"}, "sens": 1, "v": 1.05, "s": 20., "cote": 3.85}, {"nom": "Fernand", "e": "ours", "t": ["h_chemise", "avantbras", "b_short", "mollets", "chaussures", "c_feutre", "m_guidon"], "c": {"haut": "b88a3a"}, "sens": -1, "v": .9, "s": 170., "cote": 3.85}, {"nom": "Le petit Lucas", "e": "lapin", "t": ["h_tshirt", "avantbras", "b_short", "mollets", "chaussures", "c_bonnet"], "c": {"haut": "c8452f"}, "sens": 1, "v": 1.25, "s": 250., "cote": -3.85},
	{"nom": "Gustave", "e": "cochon", "t": ["h_tshirt", "avantbras", "b_jean", "chaussures", "m_guidon", "x_visiere"], "c": {"haut": "e9e2d2"}, "ou": Vector3(-4.5, .47, 27.25), "cap": PI}]
const MOTS := {"Raymond": ["J'ai connu cette rue avant le goudron.", "Quarante ans de permis, jamais freiné.", "Le clignotant, c'est pour les faibles."], "Monique": ["Je cherche une place depuis mardi.", "Mon mari dit que je roule trop vite. Il est resté au rond-point.", "Touchez pas à la peinture."], "Kévin": ["T'as vu l'aileron ? Moi non plus, il est tombé.", "Je fais le tour en trente secondes, juré.", "C'est ma mère qui paie l'essence."],
	"Josiane": ["Moi, je ne dis rien. Mais j'ai tout noté.", "Vous faites encore la fête, là-bas ?", "Quelqu'un a encore garé une voiture dans la piscine.", "Raymond ne met jamais son clignotant."], "Fernand": ["À la pétanque, je suis imbattable. Je ne joue plus, du coup.", "Vous n'auriez pas vu mes clés ? C'est pour rentrer hier.", "Le secret, c'est la sauce andalouse."], "Le petit Lucas": ["Maman dit que chez vous c'est louche.", "Je peux tenir ta cigarette ? Non ? Bon.", "Les canards, ils ont bu dans ta piscine."], "Gustave": ["Les frites, c'est cuit deux fois. Comme moi.", "La grande sauce, elle pique. Je préviens."]}
var jeu: Jeu; var gens: Array[Passant] = []; var _ia := {}; var _t := 0.
func _init(j: Jeu) -> void: jeu = j; name = "Trafic"; process_priority = -2
func _ready() -> void:
	for i in GENS.size():
		var d: Dictionary = GENS[i]; var g := Passant.new(self, i, d); add_child(g); gens.append(g); jeu.gens.append(g); jeu._brancher(g)
		if d.has("ou"): g.aller(Transform3D(Basis(Vector3.UP, d.cap), d.ou))
		elif d.has("engin"): _ia[i] = {"s": d.s, "attend": 0., "ecart": 0., "recule": 0., "vide": 0., "d": 0.}; g.aller(Transform3D(Basis(), point(d.s, 7. * d.sens)))
		else: g.aller(Transform3D(Basis(), g.but()))
	installer()
func installer() -> void:
	# chacun dans sa voiture, au depart et quand l'hote recommence
	for i: int in _ia: remettre(i, false)
static func point(s: float, cote := 0.) -> Vector3:
	# l'axe de la rue, mesure en metres ; cote : a droite quand on avance dans le sens des s
	s = fposmod(s, TOUR); var l := [2. * LX, RC * PI / 2., 2. * LZ, RC * PI / 2.]; var r := RC + cote; var k := 0
	while s > l[k % 4]: s -= l[k % 4]; k += 1
	match k % 8:
		0: return Vector3(CX - LX + s, 0, CZ - LZ - r)
		1: return Vector3(CX + LX + sin(s / RC) * r, 0, CZ - LZ - cos(s / RC) * r)
		2: return Vector3(CX + LX + r, 0, CZ - LZ + s)
		3: return Vector3(CX + LX + cos(s / RC) * r, 0, CZ + LZ + sin(s / RC) * r)
		4: return Vector3(CX + LX - s, 0, CZ + LZ + r)
		5: return Vector3(CX - LX - sin(s / RC) * r, 0, CZ + LZ + cos(s / RC) * r)
		6: return Vector3(CX - LX - r, 0, CZ + LZ - s)
	return Vector3(CX - LX - cos(s / RC) * r, 0, CZ - LZ - sin(s / RC) * r)
static func ou_sur(p: Vector3) -> float:
	# le point de l'axe le plus proche
	var x := p.x - CX; var z := p.z - CZ
	if absf(x) <= LX and (absf(z) >= LZ or LX - absf(x) > RC): return x + LX if z < 0. else 2. * LX + PI * RC + 2. * LZ + (LX - x)
	if absf(z) <= LZ: return 2. * LX + RC * PI / 2. + z + LZ if x > 0. else 4. * LX + 2. * LZ + RC * PI * 1.5 + LZ - z
	var c := Vector2(signf(x) * LX, signf(z) * LZ); var v := Vector2(x, z) - c
	if x > 0. and z < 0.: return 2. * LX + RC * atan2(v.x, -v.y)
	if x > 0.: return 2. * LX + 2. * LZ + RC * PI / 2. + RC * atan2(v.y, v.x)
	if z > 0.: return 4. * LX + 2. * LZ + RC * PI + RC * atan2(-v.x, v.y)
	return 4. * LX + 4. * LZ + RC * PI * 1.5 + RC * atan2(-v.y, -v.x)
func qui(id: int) -> Passant: var i := -id - N0; return gens[i] if i >= 0 and i < gens.size() else null
static func nom(id: int) -> String: var i := -id - N0; return GENS[i].nom if i >= 0 and i < GENS.size() else "?"

# ------------------------------------------------------------------ les conducteurs, chez l'hote
func _pose(i: int, s: float) -> Transform3D: var d: Dictionary = GENS[i]; var a := point(s, 1.75 * -d.sens); var b := point(s + d.sens * 1.5, 1.75 * -d.sens) - a; return Transform3D(Basis(Vector3.UP, atan2(b.x, b.z)), a + Vector3(0, .06, 0))
func remettre(i: int, loin := true) -> void:
	# il repart d'un endroit que personne ne regarde
	if not Reseau.maitre(): return
	var a: Dictionary = _ia[i]; var v: Vehicule = jeu.garage.engins[GENS[i].engin]; var s: float = GENS[i].s; var m := -1.
	if loin:
		for k in 24:
			var q := point(k * TOUR / 24.); var d := 1e9; for g in _joueurs(): d = minf(d, g.global_position.distance_to(q))
			for w in jeu.garage.engins: if w != v: d = minf(d, w.global_position.distance_to(q) * 3.)
			if d > m: m = d; s = k * TOUR / 24.
	a.s = s; a.attend = 0.; a.recule = 0.; a.vide = 0.; a.ecart = 0.; var t := _pose(i, s)
	if is_inside_tree() and multiplayer.has_multiplayer_peer(): jeu.garage.teleporte.rpc(v.n, t); jeu.garage.places.rpc(v.n, [-i - N0] + v.occupants.slice(1), v.peinture)
	else: v.placer(t); jeu.garage._places(v.n, [-i - N0] + v.occupants.slice(1), v.peinture)
	gens[i].fache = 0.
func _joueurs() -> Array[Marcheur]:
	var l: Array[Marcheur] = []; if jeu.joueur != null: l.append(jeu.joueur)
	for id: int in jeu.invites: l.append(jeu.invites[id])
	return l
func _physics_process(dt: float) -> void:
	if not Reseau.maitre() or jeu.joueur == null: return
	for i: int in _ia: _conduire(i, _ia[i], jeu.garage.engins[GENS[i].engin], dt)
func _conduire(i: int, a: Dictionary, v: Vehicule, dt: float) -> void:
	var moi := -i - N0; var d: Dictionary = GENS[i]
	if v.pilote() != moi:   # on lui a pris sa voiture : il la retrouve quand plus personne n'y touche
		a.vide = a.vide + dt if v.vide() and _joueurs().all(func(g: Marcheur) -> bool: return g.global_position.distance_to(v.global_position) > 16.) else 0.; if a.vide > 25. and gens[i].p.chute == null: remettre(i)
		return
	if v.renversee > 2.5 or v.noyee or v.global_position.y < -2.: a.vide += dt; if a.vide > 5.: remettre(i)
	if v.renversee > .5 or v.noyee: return
	var o := v.global_position; var z := v.global_basis.z; var va := v.linear_velocity.dot(z); var s := ou_sur(o); a.s = s; var but: Dictionary = jeu.course.pilote_de(moi) if jeu.course != null else {}; var vmax: float = but.get("v", d.v); var sens: float = d.sens
	var devant := _obstacle(v, va); var cible := 0.
	if devant.d < 90.:
		cible = minf(vmax, sqrt(maxf(devant.d - 2.2, 0.) * 7.)); if devant.d < 3.4: cible = 0.
	else: cible = vmax
	var cv := v.global_basis.z.cross(point(s + sens * (6. + va)) - point(s + sens * (2. + va))).length() / 4.; cible = minf(cible, lerpf(vmax, 5.5 if but.is_empty() else 10.6, clampf(cv * 1.6, 0., 1.)))   # il leve le pied avant le virage
	a.attend = a.attend + dt if cible < .6 and absf(va) < .8 else maxf(a.attend - dt * 2., 0.); v.klaxon = a.attend > 1.8 and fmod(a.attend, 1.7) < (.22 if fmod(a.attend, 3.4) < 1.7 else .7)
	if a.attend > 4. and int(a.attend * 60.) % 200 < 1 and gens[i].p.geste == 0: gestes.rpc(i, [8, 9, 14, 4].pick_random())
	if a.attend > 6.5 and devant.fixe: a.ecart = -3.5; a.attend = 2.; a.d = 5.   # il double ce qui ne bougera pas
	a.d -= dt; if a.d < 0.: a.ecart = move_toward(a.ecart, 0., dt * 1.2)
	var bloque: bool = absf(va) < .35 and cible > 2.; a.recule = a.recule + dt if bloque else (a.recule if a.recule > 100. else maxf(a.recule - dt, 0.))
	if a.recule > 2.5 and a.recule < 100.: a.recule = 101.6
	var lac := 3.6 + va * .55; var p := point(s + sens * lac, (1.75 + a.ecart) * -sens); var q := v.global_transform.affine_inverse() * p; var ang := atan2(q.x, maxf(q.z, .2) if q.z > 0. else q.z)
	if absf(ang) > 2.:
		a.vide += dt
		if a.vide > 4.: remettre(i); return
	else: a.vide = maxf(a.vide - dt, 0.)
	v.frein_main = false; v.phares = true; v.braque = move_toward(v.braque, clampf(ang * 1.25 / float(v.T.braque), -1., 1.), dt * 5.)
	if a.recule > 100.:
		a.recule -= dt; v.gaz = -.55; v.braque = clampf(-ang * 1.5, -1., 1.)
		if a.recule < 100.: a.recule = 0.
	else: v.gaz = clampf((cible - va) * .5, -1., 1.) if cible > .3 or va > .5 else 0.; v.frein_main = cible < .3 and va < .8
func _obstacle(v: Vehicule, va: float) -> Dictionary:
	# ce qu'il y a devant le capot
	var t := v.global_transform.affine_inverse(); var m := 99.; var fixe := false; var loin := 6. + maxf(va, 0.) * 1.7; var l: Array[Marcheur] = _joueurs(); l.append_array(gens); l.append_array(jeu.potes); var av: float = (v.T.demi as Vector3).z
	for g in l:
		if g.monture != null: continue
		var q := t * (g.p.chute.centre() if g.p.chute != null else g.global_position); if q.z > 0. and q.z - av < loin and absf(q.x) < 1.35 + g.large and absf(q.y) < 2. and q.z - av < m: m = q.z - av
	for w in jeu.garage.engins:
		if w == v: continue
		var q := t * w.global_position; var r := q.z - av - 1.7; if q.z > 0. and r < loin and absf(q.x) < 1.9 and absf(q.y) < 2. and r < m: m = maxf(r, 0.); fixe = w.vitesse.length() < .4
	for q3: Vector3 in jeu.canards.places() if jeu.canards != null else []:
		var q := t * q3
		if q.z > 0. and q.z - av < loin and absf(q.x) < 1.5 and absf(q.y) < 1.5 and q.z - av < m: m = q.z - av; fixe = false
	return {"d": m, "fixe": fixe}
@rpc("authority", "call_local", "reliable") func gestes(i: int, g: int) -> void: if i >= 0 and i < gens.size(): gens[i].p.gesticuler(g); Son.bruit("voix_" + gens[i].p.espece, gens[i].p.levres(), .7)

# ------------------------------------------------------------------ ce qu'on peut leur faire
func offres(q: Vector3) -> Array:
	var m := 1e9; var r := []
	for i in gens.size():
		var g := gens[i]; if g.p.chute != null or not g.p.visible: continue
		var d := g.global_position.distance_to(q)
		if g.monture != null:
			var c := g.monture.siege(g.place).origin; d = Vector2(c.x - q.x, c.z - q.z).length(); if d < 1.7 and d < m and g.monture.vitesse.length() < 3.: m = d; r = [d * .7, c + Vector3(0, .8, 0), [["utiliser", "Virer %s de sa voiture" % GENS[i].nom, virer.bind(i)], ["choix2", "Parler", causer.bind(i)]]]
		elif not GENS[i].has("ou") and d < 1.6 and d < m: m = d; r = [d, g.global_position + Vector3(0, g.taille * .75, 0), [["utiliser", "Parler à %s" % GENS[i].nom, causer.bind(i)], ["choix2", "Lui faire les poches", poches.bind(i)]]]
	return r
func virer(i: int) -> void: jeu.joueur.p.gesticuler(6); jeu.garage.demander("virer", GENS[i].engin)
func causer(i: int) -> void:
	var g := gens[i]; var l: Array = MOTS[GENS[i].nom]; g.dit = (g.dit + 1) % l.size(); Reseau.ici.dit.emit("%s : « %s »" % [GENS[i].nom, l[g.dit]]); Son.bruit("voix_" + g.p.espece, g.p.levres(), .8); g._dit = 2.2; g._arret = 4.5; if g.p.geste == 0: g.p.gesticuler([5, 14, 10, 16].pick_random())
var _vole := {}
func poches(i: int) -> void:
	# tentant, risque, et jamais deux fois de suite sur la meme personne
	var g := gens[i]; var t := Time.get_ticks_msec(); jeu.joueur.p.gesticuler(7); g._arret = 3.
	if t < int(_vole.get(i, -1)): Reseau.ici.dit.emit("%s se méfie de toi." % GENS[i].nom); g.vexe(jeu.joueur, "gifle"); return
	_vole[i] = t + 240000; var dos := g.p.global_basis.orthonormalized().z.dot((jeu.joueur.global_position - g.global_position).normalized()) < .1; await get_tree().create_timer(.45).timeout
	if randf() < (.78 if dos else .38): var n := randi_range(12, 45); Carnet.gagner(n); Son.bruit("jetons", g.global_position + Vector3.UP, .8); Reseau.ici.dit.emit("%d jetons dans la poche de %s." % [n, GENS[i].nom])
	else: Reseau.ici.dit.emit("%s t'a vu." % GENS[i].nom); g.vexe(jeu.joueur, "gifle"); g._venge = .35
