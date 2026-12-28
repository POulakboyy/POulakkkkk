class_name Hud extends CanvasLayer
## Presque rien : la touche a cote de l'objet qu'on peut utiliser, la feuille de score, et a table ce qu'il faut pour jouer.
var _eau := ColorRect.new(); var jeu: Jeu; var bulle := Control.new(); var mot := Control.new(); var _a := 0.0; var _q := Vector2.ZERO; var _l: Array = []; var _m := 0.0; var _duree := 13.0; var actif := false; var _dits: Array = []; var _gain := 0; var _gt := -1.0; var _pieces: Array = []; var _jetons := -1.0; var _reste := 0.0; var _cle := ""; var _pan := 0.0; var _panneau := {}
const CREME := Color(1., .95, .84); const AMBRE := Color(1., .74, .34)
func _init(j: Jeu) -> void:
	jeu = j; layer = 5; _eau.set_anchors_preset(Control.PRESET_FULL_RECT); _eau.mouse_filter = Control.MOUSE_FILTER_IGNORE; var me := ShaderMaterial.new(); me.shader = load("res://menu/gouttes.gdshader"); _eau.material = me; _eau.visible = false; add_child(_eau); bulle.set_anchors_preset(Control.PRESET_FULL_RECT); bulle.mouse_filter = Control.MOUSE_FILTER_IGNORE; bulle.draw.connect(_dessine); add_child(bulle); mot.mouse_filter = Control.MOUSE_FILTER_IGNORE; mot.draw.connect(_papier); add_child(mot); add_child(Roue.new(j)); jeu.hud_touche = _touche; jeu.gagne.connect(_fete)
func dire(t: String) -> void: _dits.append([t, 5.5 + t.length() * .03, 0.]); if _dits.size() > 3: _dits.pop_front()
func _ech() -> float: return bulle.size.y / 1080. * Reglages.TEXTES[Reglages.d.textes]
static func large_touche(k: String, e: float) -> float: return Manette.large(k, e) if k.begins_with("@") else maxf(46. * e, large(k, 25 * e) + 26 * e)
func _touche(c: Control, q: Vector2, k: String, e: float, a: float) -> float:   # une vraie touche de clavier : flancs, dessus creuse, lettre serigraphiee
	if k.begins_with("@"): return Manette.dessiner(c, q, k, e, a)
	var f := Platine.police("sansita-gras"); var h := 46. * e; var l := maxf(h, f.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * e)).x + 26 * e); var s := StyleBoxFlat.new(); s.set_corner_radius_all(int(9 * e)); s.anti_aliasing_size = 1.
	s.bg_color = Color(.02, .012, .01, .55 * a); s.shadow_color = Color(0, 0, 0, .35 * a); s.shadow_size = int(9 * e); c.draw_style_box(s, Rect2(q + Vector2(0, 3) * e, Vector2(l, h + 3 * e))); s.shadow_size = 0; s.bg_color = Color(.60, .53, .42, a); c.draw_style_box(s, Rect2(q, Vector2(l, h + 2 * e))); s.bg_color = Color(.95, .90, .79, a); s.set_corner_radius_all(int(7 * e)); c.draw_style_box(s, Rect2(q + Vector2(4, 1.5) * e, Vector2(l - 8 * e, h - 7 * e)))
	s.bg_color = Color(.99, .96, .88, a); c.draw_style_box(s, Rect2(q + Vector2(6, 5) * e, Vector2(l - 12 * e, h - 13 * e))); c.draw_string(f, q + Vector2(0, 30 * e), k, HORIZONTAL_ALIGNMENT_CENTER, l, int(25 * e), Color(.16, .10, .08, a)); return l
static func large(t: String, n: float, police := "sansita-gras") -> float: return Platine.police(police).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n)).x
func ecrit(q: Vector2, t: String, n: float, c: Color, centre := 0., police := "sansita-gras") -> void:   # centre : 0 a gauche, .5 au milieu, 1 a droite
	var f := Platine.police(police); q.x -= large(t, n, police) * centre; q = q.round(); bulle.draw_string_outline(f, q + Vector2(0, n * .07), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), int(n * .30), Color(.04, .02, .015, .46 * c.a)); bulle.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), c)
func _rangee(l: Array, q: Vector2, e: float, a: float) -> void:   # [[touche, texte], ...] cote a cote, centre sur q
	var tot := 0.; for x: Array in l: tot += large_touche(x[0], e) + 13 * e + large(x[1], 30 * e) + 44 * e
	q.x -= (tot - 44 * e) * .5; for x: Array in l: var w := _touche(bulle, q.round(), x[0], e, a); ecrit(q + Vector2(w + 13 * e, 33 * e), x[1], 30 * e, Color(CREME, a)); q.x += w + 13 * e + large(x[1], 30 * e) + 44 * e
func _jauge(q: Vector2, l: float, h: float, k: float, c: Color) -> void: var s := StyleBoxFlat.new(); s.set_corner_radius_all(int(h * .5)); s.bg_color = Color(.03, .02, .015, .62); bulle.draw_style_box(s, Rect2(q, Vector2(l, h))); if k > .02: s.bg_color = c; bulle.draw_style_box(s, Rect2(q, Vector2(maxf(l * k, h), h)))

func _dessine() -> void:
	var e := _ech(); var w := bulle.size; if w.y < 200.: return
	if actif:
		_noms(e); if jeu.a_table != null: _table(jeu.a_table, e)
		elif jeu.mode != null: _mode(e)
		if _a > .01 and not _l.is_empty(): _offres(e)
		if _pan > .01 and jeu.a_table == null: _score(e)
		_micro(e)
	var y := 64 * e
	for d: Array in _dits: var a := clampf(d[2] * 5., 0., 1.) * clampf(d[1] * 2., 0., 1.); ecrit(Vector2(w.x * .5, y + (1. - a) * -14 * e), d[0], 29 * e, Color(CREME, a), .5); y += 42 * e * a
	if actif: _tricher(e)
	_verdict(e); _gagner(e); _qr(e)
func _tricher(e: float) -> void:
	var T := jeu.triche; var w := bulle.size
	if T.moi_t >= 0.: var q := Vector2(w.x * .5 - 150 * e, w.y * .70); _jauge(q, 300 * e, 11 * e, clampf(T.moi_t / Triche.DUREE, 0., 1.), Color(.86, .30, .20)); ecrit(q + Vector2(150, -14) * e, "Reste naturel…", 29 * e, CREME, .5)
	elif T.ouvert and not T.vue.is_empty():
		var l: Array = T.vue.l; var h := (96 + 58 * l.size()) * e; var la := 560. * e; for x: Array in l: la = maxf(la, large(x[1], 30 * e) + 230 * e)
		var o := Vector2(w.x * .5 - la * .5, w.y * .62 - h * .5); var s := StyleBoxFlat.new(); s.bg_color = Color(.07, .035, .03, .90); s.set_corner_radius_all(int(10 * e)); s.shadow_color = Color(0, 0, 0, .35); s.shadow_size = int(16 * e); bulle.draw_style_box(s, Rect2(o, Vector2(la, h)))
		for i in l.size(): var q := o + Vector2(26, 22 + 58 * i) * e; var p: int = l[i][2]; var c := Color(.55, .80, .45).lerp(Color(.95, .32, .20), clampf((65. - p) / 45., 0., 1.)); var k := _touche(bulle, q, Jeu.touche("choix%d" % (i + 1)), e, 1.); ecrit(q + Vector2(k + 14 * e, 33 * e), l[i][1], 30 * e, CREME); ecrit(Vector2(o.x + la - 26 * e, q.y + 34 * e), "%d %%" % p, 35 * e, c, 1.)
		var v: Array = T.vue.vus; var t := "Personne ne te regarde." if v.is_empty() else ", ".join(v.map(func(id: int) -> String: return Table.nom_de(id))) + (" te regarde." if v.size() == 1 else " te regardent."); if T.vue.calme: t = "Tout le monde regarde ailleurs, c'est le moment."
		ecrit(o + Vector2(28 * e, h - 24 * e), t, 26 * e, AMBRE)
func _verdict(e: float) -> void:   # un coup de tampon
	var v: Dictionary = jeu.triche.verdict; if v.is_empty(): return
	var t: float = v.t; var a := clampf((5. - t) * 2., 0., 1.); var u := 1. + .9 * exp(-t * 14.) * cos(t * 22.); var c := Color(.80, .13, .09, a) if v.g else Color(.16, .30, .62, a); var m := "Flagrant délit" if v.g else "Fausse accusation"; var f := "main-pinceau"; var l := large(m, 104 * e, f) + 90 * e; var h := 152. * e; var o := Vector2(bulle.size.x * .5, bulle.size.y * .64)
	bulle.draw_set_transform(o, -.055, Vector2.ONE * u); var s := StyleBoxFlat.new(); s.bg_color = Color(.95, .90, .79, .93 * a); s.set_corner_radius_all(int(12 * e)); s.shadow_color = Color(0, 0, 0, .4 * a); s.shadow_size = int(20 * e); bulle.draw_style_box(s, Rect2(Vector2(-l, -h) * .5, Vector2(l, h))); s.shadow_size = 0; s.draw_center = false; s.border_color = c; s.set_border_width_all(int(7 * e)); bulle.draw_style_box(s, Rect2(Vector2(-l, -h) * .5 + Vector2(11, 11) * e, Vector2(l, h) - Vector2(22, 22) * e))
	bulle.draw_string(Platine.police(f), Vector2(-l * .5, 35 * e), m, HORIZONTAL_ALIGNMENT_CENTER, l, maxi(int(104 * e), 1), c); bulle.draw_set_transform(Vector2.ZERO)
	var qui := Table.nom_de(v.qui); var par := "la maison" if v.par == 0 else Table.nom_de(v.par); var n: int = v.n; var moi := Reseau.moi(); var d := "Tu trichais. Tu verses %d jetons à %s." % [n, par] if v.g and v.qui == moi and n > 0 else "%s trichait. %d jetons pour toi." % [qui, n] if v.g and v.par == moi and n > 0 else "Tu lui dois %d jetons." % n if not v.g and v.par == moi and n > 0 else "%s trichait. %d jetons pour %s." % [qui, n, par] if v.g and n > 0 else "%s trichait." % qui if v.g else "%s n'avait rien fait. %s lui doit %d jetons." % [qui, par, n] if n > 0 else "%s n'avait rien fait." % qui
	ecrit(o + Vector2(0, h * .5 + 54 * e), d, 33 * e, Color(CREME, a), .5)
func _offres(e: float) -> void:
	var l := 0.; for x: Array in _l: l = maxf(l, large(x[1], 30 * e) + 58 * e)
	for i in _l.size(): var q := (_q + Vector2(-l * .5, (i - (_l.size() - 1) * .5) * 56 * e - 23 * e)).round(); var k := _touche(bulle, q, _l[i][0], e, _a); ecrit(q + Vector2(k + 12 * e, 33 * e), _l[i][1], 30 * e, Color(CREME, _a))
func _noms(e: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null or jeu.a_table != null: return
	for id: int in jeu.invites:
		var g: Invite = jeu.invites[id]; var o := g.p.monde(g.p.P[g.p.N.tete]) + Vector3(0, .42 * g.p.ech, 0); var d := o.distance_to(c.global_position); if c.is_position_behind(o): continue
		var a := smoothstep(9., 5., d) * smoothstep(.6, 1.1, d) if Reglages.d.noms else 0.; if g.parle > .05: a = maxf(a, .85 * smoothstep(14., 9., d))
		if a > .02: var q := c.unproject_position(o); var n := clampf(30. - d * 1.6, 19., 28.) * e; ecrit(q, g.nom, n, Color(CREME.lerp(AMBRE, clampf(g.parle * 1.4, 0., 1.)), a), .5)
func _mode(e: float) -> void:
	var p := jeu.mode.panneau(); var w := bulle.size; var q := Vector2(w.x * .5, w.y * .87)
	if p.get("force", 0.) > .0: _jauge(q + Vector2(-150, 34) * e, 300 * e, 11 * e, p.force, AMBRE.lerp(Color(1., .28, .14), p.force))
	if jeu.mode is Flechettes: var f: Flechettes = jeu.mode; if f.serre > 0.: _jauge(q + Vector2(-150, 34) * e, 300 * e, 11 * e, f.serre, CREME)
	ecrit(q, p.get("bas", ""), 28 * e, CREME, .5); _touche(bulle, Vector2(w.x - 200 * e, w.y - 76 * e), Jeu.touche("utiliser"), e, .9); ecrit(Vector2(w.x - 142 * e, w.y - 43 * e), "Lâcher", 28 * e, Color(CREME, .9))
func _score(e: float) -> void:   # la feuille de score, posee en haut a gauche
	var p := _panneau; var l: Array = p.get("lignes", []); var u := 1. - pow(1. - _pan, 3.); var s := "main-stylo"
	if l.is_empty(): ecrit(Vector2(bulle.size.x * .5, bulle.size.y * .16), p.get("txt", ""), (38 if p.get("alerte", false) else 30) * e, Color(Color(1., .45, .25) if p.get("alerte", false) else CREME, u), .5); return
	var h := (112 + 50 * l.size() + (46 if p.txt != "" else 0)) * e; var la := maxf(330. * e, large(p.txt, 34 * e, s) + 60 * e); var o := Vector2(lerpf(-la - 40 * e, 44 * e, u), 44 * e); bulle.draw_set_transform(o, -.022); bulle.draw_rect(Rect2(Vector2(4, 7) * e, Vector2(la, h)), Color(0, 0, 0, .3)); bulle.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(Vector2.ZERO, Vector2(la, h)), false, Color(.95, .90, .79))
	bulle.draw_string(Platine.police("main-pinceau"), Vector2(26, 58) * e, p.titre, HORIZONTAL_ALIGNMENT_LEFT, -1, int(42 * e), Color(.45, .12, .10)); var y := 108. * e
	for x: Array in l:
		var c := Color(.10, .12, .28); bulle.draw_string(Platine.police(s), Vector2(26 * e, y), x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(41 * e), c); bulle.draw_string(Platine.police(s), Vector2(26 * e, y), x[1], HORIZONTAL_ALIGNMENT_RIGHT, la - 52 * e, int(44 * e), c)
		if x[2]: bulle.draw_polyline(PackedVector2Array([Vector2(24 * e, y + 8 * e), Vector2(24 * e + large(x[0], 41 * e, s) * .5, y + 12 * e), Vector2(30 * e + large(x[0], 41 * e, s), y + 7 * e)]), Color(.72, .16, .12), 3.2 * e, true)
		y += 50 * e
	if p.txt != "": bulle.draw_string(Platine.police(s), Vector2(26 * e, y + 2 * e), p.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * e), Color(.45, .12, .10))
	bulle.draw_set_transform(Vector2.ZERO)
func _table(t: Table, e: float) -> void:
	var w := bulle.size; var c := get_viewport().get_camera_3d(); var v := t.vue; var bas := w.y - 92 * e
	ecrit(Vector2(w.x - 40 * e, 62 * e), _nombre(int(_jetons)), 40 * e, AMBRE, 1.); _pion(Vector2(w.x - 62 * e - large(_nombre(int(_jetons)), 40 * e), 49 * e), 15 * e, 0., Color("a82a22"))
	if v.is_empty():
		var n := t.assises().size(); if not Reseau.seul() and n < 2 and t.name != "Blackjack": ecrit(Vector2(w.x * .5, bas - 26 * e), "Il manque quelqu'un à cette table", 30 * e, CREME, .5)
		elif Reseau.seul(): ecrit(Vector2(w.x * .5, bas - 26 * e), "Seul, tu t'entraînes contre les habitués, sans jetons", 28 * e, Color(CREME, .85), .5)
		var l := []; if Reseau.seul() or n > 1 or t.name == "Blackjack": for i in t.choix.size(): l.append([Jeu.touche("n%d" % (i + 1)), t.choix[i]])
		l.append([Jeu.touche("tomber"), "Se lever"]); _rangee(l, Vector2(w.x * .5, bas), e, 1.); return
	var m := Vector2(w.x * .5, w.y * .47)   # les messages sont poses sur le tapis, juste devant le milieu : les visages restent libres
	for p: Dictionary in v.p:
		if p.id == Reseau.moi() and c != null: var o := t.place(p.s, .12 if t.demi else -.12 if v.j == "Dés menteurs" else -.36); m = c.unproject_position(o).clamp(w * Vector2(.25, .12), w * Vector2(.75, .56)) if not c.is_position_behind(o) else m
		if p.id == Reseau.moi() or c == null: continue
		var o := t.place(p.s, 1.0) + Vector3(0, .11, 0); if c.is_position_behind(o): continue
		var q := c.unproject_position(o); q = q.clamp(Vector2(90, 70) * e, w - Vector2(90, 260) * e); var a := .42 if p.dehors else 1.; ecrit(q, Table.nom_de(p.id), 27 * e, Color(AMBRE if p.tour else CREME, a), .5); if v.j in ["Poker", "Blackjack"]: ecrit(q + Vector2(0, 27 * e), _nombre(p.jetons), 21 * e, Color(CREME, .8 * a), .5)
		if p.parle != "": ecrit(q + Vector2(0, -32 * e), p.parle, 31 * e, Color(1., .90, .70, a), .5)
		if p.tour and t._reste > 0.: _jauge(q + Vector2(-46, 9 if not v.j in ["Poker", "Blackjack"] else 36) * e, 92 * e, 5 * e, clampf(t._reste / 30., 0., 1.), AMBRE)
	m.y -= 20 * e; if v.txt != "": ecrit(m, Table.lire(v.txt), 38 * e, CREME, .5)
	if v.pot > 0: ecrit(m + Vector2(0, 36 * e if v.txt != "" else -6 * e), "Pot : %s" % _nombre(v.pot), 29 * e, AMBRE, .5)
	var l := []; var h := bas - 24 * e
	for a: Array in v.get("act", []):
		var x: String = a[2]; if a[0] in ["relancer", "miser"]: x = "%s %d" % [a[2], t.montant]
		elif a[0] == "annoncer": x = "Annoncer %d × %d" % t.pari
		l.append([Jeu.touche("choix%d" % a[1]), x])
	if not l.is_empty():
		var plus := []   # sur la meme rangee que les actions, sinon l'aide tombe sur les cartes
		if v.has("choix") and v.choix[1] > v.choix[0]: plus = [[Jeu.paire("avancer", "reculer"), "changer la mise"]]
		elif v.has("pari"): plus = [[Jeu.paire("avancer", "reculer"), "combien"], [Jeu.paire("gauche", "droite"), "quelle face"]]
		elif v.get("prendre", 0) > 0: plus = [["1 à 5" if not Manette.active else "@b13", "choisir une à trois cartes"]]
		l = plus + l
		_rangee(l, Vector2(w.x * .5, bas), e, 1.); if t._reste > 0.: _jauge(Vector2(w.x * .5 - 170 * e, w.y - 30 * e), 340 * e, 7 * e, clampf(t._reste / 30., 0., 1.), AMBRE if t._reste > 8. else Color(1., .35, .2))
	elif v.ph != "": ecrit(Vector2(w.x * .5, bas + 34 * e), v.get("txt2", ""), 28 * e, Color(CREME, .85), .5)
	if not l.is_empty() and v.has("txt2"): ecrit(Vector2(42 * e, w.y - 42 * e), v.txt2, 30 * e, Color(CREME, .95))
	if v.has("dit") and v.dit[0] > 0 and v.ph == "annonces": ecrit(m + Vector2(0, (76 if v.pot > 0 else 40) * e), "Dernière annonce : %d × %d" % [v.dit[0], v.dit[1]], 34 * e, CREME, .5)
	if v.ph != "" and not jeu.triche.ouvert:
		for i in 2: var y := w.y - (132 + 56 * i) * e; _touche(bulle, Vector2(w.x - 200 * e, y), Jeu.touche(["tricher", "accuser"][i]) if not Manette.active or i == 0 else Jeu.touche("roue"), e * .9, .8); ecrit(Vector2(w.x - 146 * e, y + 31 * e), ["Tricher", "J'accuse"][i], 25 * e, Color(CREME, .8))
	_touche(bulle, Vector2(w.x - 200 * e, w.y - 76 * e), Jeu.touche("tomber"), e * .9, .8); ecrit(Vector2(w.x - 146 * e, w.y - 45 * e), "Se lever", 25 * e, Color(CREME, .8))
static func _nombre(n: int) -> String:
	var s := str(absi(n)); var r := ""; for i in s.length(): r += s[i] + (" " if (s.length() - i) % 3 == 1 and i < s.length() - 1 else "")
	return ("-" if n < 0 else "") + r
func _pion(q: Vector2, r: float, tour: float, c: Color) -> void:   # un jeton vu de trois quarts, qui tourne
	var k := absf(cos(tour)); bulle.draw_set_transform(q, tour * .3, Vector2(maxf(k, .16), 1.)); bulle.draw_circle(Vector2(r * .10, r * .08), r, c.darkened(.45), true, -1., true); bulle.draw_circle(Vector2.ZERO, r, c, true, -1., true)
	for i in 6: var a := TAU * i / 6.; bulle.draw_arc(Vector2.ZERO, r * .88, a - .2, a + .2, 5, Color(.93, .87, .74), r * .22)
	bulle.draw_circle(Vector2.ZERO, r * .60, Color(.93, .87, .74), false, r * .08, true); bulle.draw_set_transform(Vector2.ZERO)
func _fete(n: int) -> void:
	_gain = n; _gt = 0. if n > 0 else -1.; if n <= 0: return
	for i in mini(12 + n / 20, 46): _pieces.append({"q": Vector2(randf_range(-.06, .06), 0), "v": Vector2(randf_range(-.42, .42), randf_range(-1.15, -.55)), "t": randf() * TAU, "w": randf_range(5., 13.), "c": Color(Materiel.JETONS[randi() % 6][1]), "r": randf_range(13., 21.), "d": randf() * .25})
func _gagner(e: float) -> void:   # le compte monte pendant que les jetons retombent
	var w := bulle.size; for p: Dictionary in _pieces: if p.d <= 0.: _pion(Vector2(w.x * .5, w.y * .62) + p.q * w.y, p.r * e, p.t, p.c)
	if _gt < 0.: return
	var u := clampf(_gt / 1.1, 0., 1.); var n := int(_gain * (1. - pow(1. - u, 3.))); var saute := 1. + .35 * exp(-_gt * 7.) * absf(cos(_gt * 16.)) + .12 * exp(-absf(_gt - 1.1) * 14.); ecrit(Vector2(w.x * .5, w.y * .42), "+" + _nombre(n), 92 * e * saute, Color(AMBRE, clampf((3.2 - _gt) * 2., 0., 1.)), .5)
func _micro(e: float) -> void:
	if Reseau.ici == null or not Reseau.ici.en_ligne or Reglages.d.micro == 0 and _duree < 0.: return
	var q := Vector2(38, bulle.size.y - 40 * 1.) if false else Vector2(34 * e, bulle.size.y * .5); var v := Voix.ici; var on: bool = v != null and v.parle > .05; var c := AMBRE if on else Color(CREME, .55); if Reglages.d.micro == 0: c = Color(1., .4, .3, .7)
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(7 * e)); bulle.draw_style_box(s, Rect2(q + Vector2(-6, -17) * e, Vector2(12, 22) * e)); bulle.draw_arc(q + Vector2(0, -4) * e, 11 * e, .2, PI - .2, 14, c, 2.4 * e, true); bulle.draw_line(q + Vector2(0, 7) * e, q + Vector2(0, 14) * e, c, 2.4 * e, true)
	if Reglages.d.micro == 0: bulle.draw_line(q + Vector2(-13, -17) * e, q + Vector2(13, 13) * e, c, 3. * e, true)
	if on: for i in 2: bulle.draw_arc(q + Vector2(0, -5) * e, (17 + i * 6 + v.parle * 4) * e, -.6, .6, 10, Color(AMBRE, v.parle), 2.2 * e, true)
func _qr(e: float) -> void:
	var t := Radio.telephone; if t == null or t.montre <= 0. or t.image == null: return
	var a := clampf(t.montre * 3., 0., 1.); var s := Vector2(430, 520) * e; var o := Vector2(bulle.size.x - s.x - 60 * e, (bulle.size.y - s.y) * .5); bulle.draw_rect(Rect2(o + Vector2(5, 9) * e, s), Color(0, 0, 0, .35 * a)); bulle.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(o, s), false, Color(.97, .94, .87, a)); bulle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; bulle.draw_texture_rect(t.image, Rect2(o + Vector2(35, 30) * e, Vector2(360, 360) * e), false, Color(1, 1, 1, a)); var c := Color(.12, .09, .09, a)
	bulle.draw_string(Platine.police("sansita-gras"), o + Vector2(0, 424) * e, "Vise ce code avec ton téléphone", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(25 * e), c); bulle.draw_string(Platine.police("sansita-gras"), o + Vector2(0, 456) * e, "Même Wi-Fi que ce PC", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(21 * e), Color(c, .7 * a)); bulle.draw_string(Platine.police("machine"), o + Vector2(0, 492) * e, t.adresse, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(16 * e), Color(c, .8 * a))
func texte_aide() -> String:
	var t := func(n: String) -> String: return Manette.mot(Jeu.touche(n))
	if Manette.active: return "%s  marcher     %s  courir\n%s  sauter     %s  utiliser\n%s  frapper, boire, fumer\n%s  bousculer     %s  gifler\n%s  réactions et danses\n%s  danser     %s  se lever, tomber\n%s  revoir ce mot" % [Manette.mot("@s0h"), t.call("courir"), t.call("sauter"), t.call("utiliser"), t.call("agir"), t.call("pousser"), t.call("gifler"), t.call("roue"), t.call("danser"), t.call("tomber"), t.call("aide")]
	var l := "%s%s%s%s  marcher\n%s  courir     %s  sauter\n%s  utiliser     %s  se lever, tomber\n" % [t.call("avancer"), t.call("gauche"), t.call("reculer"), t.call("droite"), t.call("courir"), t.call("sauter"), t.call("utiliser"), t.call("tomber")]
	if Reglages.d.tabac: l += "%s  cigarette     %s  cigare\n" % [t.call("fumer"), t.call("cigare")]
	l += "clic  boire, frapper     clic droit  bousculer\n%s  gifler     %s  poser l'arme\n%s maintenue  réactions, danses\n" % [t.call("gifler"), t.call("ranger"), t.call("roue")]
	if Reseau.ici != null and Reseau.ici.en_ligne: l += "%s  micro     code  %s" % [t.call("parler"), Reseau.joli(Reseau.ici.code)]
	else: l += "%s  revoir ce mot" % t.call("aide")
	return l
func _papier() -> void:
	var e := _ech(); var s := Vector2(520, 430) * e; var f := Platine.police("main-stylo"); mot.draw_rect(Rect2(Vector2(5, 9) * e, s), Color(0, 0, 0, .30)); mot.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(Vector2.ZERO, s), false, Color(.93, .88, .78)); mot.draw_multiline_string(f, Vector2(34, 66) * e, texte_aide(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(38 * e), -1, Color(.10, .12, .28))
	mot.draw_colored_polygon(PackedVector2Array([Vector2(188, -16) * e, Vector2(292, -21) * e, Vector2(294, 15) * e, Vector2(190, 20) * e]), Color(.93, .86, .62, .55))
func _process(dt: float) -> void:
	var l := []; if actif: for o: Array in jeu.offres: l.append([Jeu.touche(o[0]), o[1]])
	if l.is_empty() and actif and jeu.mode == null and jeu.a_table == null and jeu.invite != "": l = [[Jeu.touche("utiliser"), jeu.invite]]
	var on := not l.is_empty(); _a = move_toward(_a, 1. if on else 0., dt * 7.); var c := get_viewport().get_camera_3d()
	if on:
		if str(l) != _cle: _cle = str(l); _l = l; _a = minf(_a, .3)
		var but := Vector2(bulle.size.x * .5, bulle.size.y * .86)
		if jeu.invite_ou != Vector3.INF and c != null and not c.is_position_behind(jeu.invite_ou): but = c.unproject_position(jeu.invite_ou).clamp(bulle.size * Vector2(.18, .12), bulle.size * Vector2(.82, .86))
		var j := jeu.joueur; var dos := c.unproject_position(j.global_position + Vector3(0, j.taille * .6, 0)) if c != null and j.siege == null else Vector2(-1e4, 0); var la := 0.; for x: Array in _l: la = maxf(la, large(x[1], 30 * _ech()) + 58 * _ech())
		if absf(but.x - dos.x) < la * .5 + 60. * _ech() and but.y > dos.y - bulle.size.y * .22: but.x = dos.x + la * .5 + 78. * _ech()   # a cote du personnage, jamais sur son dos
		_q = but if _a < .35 else _q.lerp(but, 1. - exp(-dt * 16.))
	var p := {}
	if actif and jeu.joueur != null: for s in jeu.stands:
		var loin := jeu.joueur.global_position.distance_to(s.ou()); if loin > 5. and Reseau.seul() and s.inscrit() and jeu.mode != s: s.demander("sortir")
		if jeu.mode != null and jeu.mode != s or loin > 9. and not s.a_moi(): continue
		var x := s.panneau() if s.inscrit() or s is Petard or not s.offres(jeu.joueur.global_position).is_empty() else {}; if not x.is_empty() and (x.lignes.size() > 0 or x.txt != ""): p = x
	if not p.is_empty(): _panneau = p
	_pan = move_toward(_pan, 0. if p.is_empty() else 1., dt * 3.); if _jetons < 0.: _jetons = Carnet.d.jetons
	_jetons = lerpf(_jetons, Carnet.d.jetons, 1. - exp(-dt * 5.)); if absf(_jetons - Carnet.d.jetons) < .6: _jetons = Carnet.d.jetons
	for d: Array in _dits: d[1] -= dt; d[2] += dt
	_dits = _dits.filter(func(d: Array) -> bool: return d[1] > 0.); if _gt >= 0.: _gt += dt; if _gt > 3.3: _gt = -1.
	for x: Dictionary in _pieces: x.d -= dt; if x.d <= 0.: x.q += x.v * dt; x.v.y += 1.9 * dt; x.t += x.w * dt
	_pieces = _pieces.filter(func(x: Dictionary) -> bool: return x.q.y < .5)
	if actif and Input.is_action_just_pressed("aide") and Radio.telephone != null: Radio.telephone.fermer()
	var hu := smoothstep(.62, 1., jeu.joueur.p._humide) if actif and jeu.joueur != null and Reglages.d.secousse else 0.; _eau.visible = hu > .01   # l'eau seche en une dizaine de secondes
	if _eau.visible: _eau.material.set_shader_parameter("eau", hu); _eau.material.set_shader_parameter("t", Time.get_ticks_msec() / 1000.)
	bulle.queue_redraw(); _duree -= dt if actif else 0.; var montre := actif and jeu.a_table == null and (_duree > 0. or Input.is_action_pressed("aide")); _m = move_toward(_m, 1. if montre else 0., dt * 2.6); var e := _ech(); var u := 1. - pow(1. - _m, 3.); mot.position = Vector2(lerpf(-620. * e, 52. * e, u), bulle.size.y - 510. * e); mot.rotation = lerpf(-.22, -.035, u); mot.visible = _m > 0.; if mot.visible: mot.queue_redraw()
