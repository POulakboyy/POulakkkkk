class_name Figures extends Node
## Ce qu'on fait de beau au volant : derapages, sauts, roues arriere, frolements, tonneaux. Tout s'enchaine tant qu'on ne s'arrete pas ; un choc et la serie est perdue. Chacun compte pour soi.
var jeu: Jeu; var pts := 0.; var genres := {}; var _silence := 0.; var _vol := 0.; var _de := Vector3.ZERO; var _tour := Vector3.ZERO; var _froles := {}; var _bilan := {}; var _a := 0.; var _bond := 0.; var _vite := 0.; var _pres := {}
const NOMS := {"derape": "Dérapage", "roue": "Roue arrière", "saut": "Saut", "frole": "Ça frôle", "tonneau": "Tonneau", "salto": "Salto", "quilles": "Quilles"}
func _init(j: Jeu) -> void: jeu = j; name = "Figures"
func fois() -> float: return 1. + .5 * maxf(genres.size() - 1, 0.)
func total() -> int: return roundi(pts * fois())
func ajoute(g: String, n: float, d := "") -> void:
	if n <= 0.: return
	if pts <= 0.: _bilan = {}
	if not genres.has(g): genres[g] = ""; _bond = 1.
	pts += n; _silence = 0.; if d != "": genres[g] = d; _bond = 1.
func rate() -> void:   # un choc : la feuille se dechire
	if total() >= 60: _bilan = {"n": total(), "t": 0., "ok": false, "l": _noms()}; Son.bruit("casse", jeu.joueur.global_position, .5)
	_vider()
func _vider() -> void: pts = 0.; genres = {}; _silence = 0.
func _noms() -> String: return "  +  ".join(genres.keys().map(func(k: String) -> String: return str(genres[k]) if genres[k] != "" else NOMS[k]))
func _encaisse() -> void:
	var n := total(); if n < 60: _vider(); return
	var g := mini(n / 25, 80); var r := int(Carnet.d.get("record_figures", 0)); var rec := n > r and n >= 300; _bilan = {"n": n, "t": 0., "ok": true, "l": _noms(), "g": g, "r": rec}; Carnet.gagner(g); Son.bruit("tirelire", jeu.joueur.global_position + Vector3.UP, .6)
	if rec: Carnet.d.record_figures = n; Carnet.ecrire(); Son.bruit("bravo", jeu.joueur.global_position + Vector3.UP, .5)
	if not Reseau.seul() and (rec or n >= 1500): exploit.rpc(n)
	if n >= 200: points.rpc_id(1, n)
	_vider()
@rpc("any_peer", "call_remote", "reliable") func exploit(n: int) -> void: if n > 0 and n < 1000000: Reseau.ici.dit.emit("%s : %s points de pilotage d'une traite." % [Reseau.nom(multiplayer.get_remote_sender_id()), Hud._nombre(n)])
@rpc("any_peer", "call_local", "reliable") func points(n: int) -> void: var id := multiplayer.get_remote_sender_id(); if n > 0 and n < 1000000: jeu.defis.compte(1 if id == 0 else id, "pilote", n)

func _physics_process(dt: float) -> void:
	var j := jeu.joueur; if j == null: return
	var m := j.monture; if m == null or j.place != 0 or m.freeze and pts <= 0.:
		if pts > 0.: _encaisse()
		_vol = 0.; return
	var b := m.global_basis; var v := m.linear_velocity; var s := v.length(); _vite = maxf(s, _vite * exp(-dt * 2.)); _silence += dt
	if m.en_air > 0. and not m.noyee and m._bu <= 0.:
		if _vol <= 0.: _de = Voyage.carte(m.global_position); _tour = Vector3.ZERO
		_vol += dt; var w := b.inverse() * m.angular_velocity; _tour += w * dt; if _vol > .35: _silence = 0.
	elif _vol > 0.:
		var o := Voyage.carte(m.global_position); var d := Vector2(o.x - _de.x, o.z - _de.z).length(); var t := _vol; _vol = 0.
		if t > .5 and d > 7. and b.y.y > .3 and m._bu <= 0.:
			ajoute("saut", d * 6. + t * 40., "Saut de %d m" % roundi(d)); jeu.acrobaties.atterri(_de, o, d); Manette.vibre(.6, 1., .2)
			if absf(_tour.z) > 4.7: ajoute("tonneau", 400. * roundf(absf(_tour.z) / TAU))
			if absf(_tour.x) > 4.7: ajoute("salto", 500. * roundf(absf(_tour.x) / TAU))
	elif absf(m.angle) > 13. and absf(m.angle) < 120. and s > 5.5 and not m.deux: ajoute("derape", s * dt * clampf(absf(m.angle) / 28., .5, 1.6) * 2.)
	elif m.deux and m._cab > .3 and b.z.y > .22 and s > 3.: ajoute("roue", s * dt * 2.4)
	if s > 9.:   # passer a un cheveu de quelqu'un, sans le toucher
		for g: Marcheur in jeu.gens: if g != j and g.monture == null and g.p.chute == null: _frole(g.get_instance_id(), g.global_position, 1.0, m, dt)
		for x in jeu.garage.engins: if x != m and x.actif: _frole(x.get_instance_id(), x.global_position, 1.0 + (x.T.demi as Vector3).x, m, dt)
	for k: int in _froles: _froles[k] -= dt
	if pts > 0. and (_silence > 1.7 or s < 1. and _silence > .6): _encaisse()
func _frole(k: int, o: Vector3, r: float, m: Vehicule, _dt: float) -> void:
	var q := m.global_transform.affine_inverse() * o; var d: Vector3 = m.T.demi; var e := absf(q.x) - d.x; if absf(q.y) > 2.5: return
	if absf(q.z) < d.z + 1.2 and e < r + .55 and e > .05: _pres[k] = true
	elif _pres.has(k): _pres.erase(k); if float(_froles.get(k, 0.)) <= 0. and (m.linear_velocity - _v_de(k)).length() > 8.: _froles[k] = 6.; ajoute("frole", 55.); Son.bruit("souffle", o, .5)
func _v_de(k: int) -> Vector3: var o := instance_from_id(k); return (o as Vehicule).vitesse if o is Vehicule else Vector3.ZERO
func _process(dt: float) -> void:
	_a = move_toward(_a, 1. if pts >= 25. else 0., dt * 5.); _bond = move_toward(_bond, 0., dt * 3.); if not _bilan.is_empty(): _bilan.t += dt; if _bilan.t > 3.2: _bilan = {}

# ------------------------------------------------------------------ a l'ecran : une feuille de notes qui monte, qu'on tamponne ou qui se dechire
func dessiner(h: Hud, e: float) -> void:
	var w := h.bulle.size; var c := h.bulle; var f := "main-pinceau"
	if pts >= 25.:
		var u := 1. - pow(1. - _a, 3.); var t := Hud._nombre(total()); var n := (66. + 12. * _bond) * e; var s := _noms(); var l := maxf(Hud.large(t, n, f) + 90 * e, Hud.large(s, 26 * e) + 50 * e); var q := Vector2(w.x * .5, 236 * e - (1. - u) * 40 * e)
		var pe := -.02 + .012 * sin(Time.get_ticks_msec() * .004) * (1. + _bond); h.bout(q + Vector2(-l * .5, -62 * e).rotated(pe), l, 116 * e, u, 7, pe); c.draw_set_transform(q, pe); h.encre(Vector2(-12 * e, -2 * e), t, n, Color(Hud.ROUGE, u), .5, f)
		if fois() > 1.: h.encre(Vector2(Hud.large(t, n, f) * .5 + 2 * e, -20 * e), "×" + String.num(fois(), 1).replace(".", ","), 27 * e, Color(Hud.ENCRE, u))
		h.encre(Vector2(0, 36 * e), s, 26 * e, Color(Hud.ENCRE, u * .85), .5); c.draw_set_transform(Vector2.ZERO)
		if _silence > .5: h.allumette(q + Vector2(-90 * e, 72 * e), 180 * e, clampf((1.7 - _silence) / 1.2, 0., 1.), e * .8)
	elif not _bilan.is_empty():
		var t: float = _bilan.t; var a := clampf((3.2 - t) * 2.5, 0., 1.); var n := Hud._nombre(_bilan.n); var s: String = _bilan.l; var l := maxf(Hud.large(n, 66 * e, f) + 90 * e, Hud.large(s, 26 * e) + 50 * e); var q := Vector2(w.x * .5, 236 * e)
		if _bilan.ok:
			var u := 1. + .7 * exp(-t * 13.) * cos(t * 20.); h.bout(q + Vector2(-l * .5, -62 * e).rotated(-.02), l, 116 * e, a, 7, -.02); c.draw_set_transform(q, -.02); h.encre(Vector2(0, -2 * e), n, 66 * e, Color(Hud.ROUGE, a), .5, f); h.encre(Vector2(0, 36 * e), s, 26 * e, Color(Hud.ENCRE, a * .85), .5)
			var m := "Record !" if _bilan.r else "+%d jetons" % _bilan.g; var lm := Hud.large(m, 34 * e, f) + 34 * e; c.draw_set_transform(q + Vector2(l * .5 + lm * .5 - 6 * e, 40 * e), -.11, Vector2.ONE * u); var sb := StyleBoxFlat.new(); sb.bg_color = Color(.97, .92, .81, a); sb.border_color = Color(.13, .36, .24, a) if not _bilan.r else Color(.76, .13, .09, a); sb.set_border_width_all(int(4 * e)); sb.set_corner_radius_all(int(7 * e)); c.draw_style_box(sb, Rect2(-lm * .5, -30 * e, lm, 56 * e)); h.encre(Vector2(0, 11 * e), m, 34 * e, sb.border_color, .5, f)
		else:   # deux moities qui tombent
			for k: float in [-1., 1.]:
				var o := q + Vector2(k * (l * .25 + 10 * e + t * 60 * e), t * t * 190 * e); h.bout(o + Vector2(-l * .25, -62 * e).rotated(k * t * .35), l * .5, 116 * e, a, 7 + int(k), k * t * .35); c.draw_set_transform(o, k * t * .35); if k < 0.: h.encre(Vector2(0, 0), n, 50 * e, Color(Hud.ENCRE, a * .55), .5, f)
				else: h.encre(Vector2(0, 0), "Perdu", 50 * e, Color(Hud.ROUGE, a), .5, f)
		c.draw_set_transform(Vector2.ZERO)
