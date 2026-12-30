class_name Hud extends CanvasLayer
## Presque rien : la touche a cote de l'objet qu'on peut utiliser, la feuille de score, et a table ce qu'il faut pour jouer.
var _eau := ColorRect.new(); var jeu: Jeu; var bulle := Control.new(); var mot := Control.new(); var _a := 0.0; var _q := Vector2.ZERO; var _l: Array = []; var _m := 0.0; var _duree := 13.0; var actif := false; var _dits: Array = []; var _gain := 0; var _gt := -1.0; var _pieces: Array = []; var _jetons := -1.0; var _reste := 0.0; var _cle := ""; var _pan := 0.0; var _panneau := {}
const CREME := Color(1., .95, .84); const AMBRE := Color(1., .74, .34)
func _init(j: Jeu) -> void:
	jeu = j; layer = 5; _eau.set_anchors_preset(Control.PRESET_FULL_RECT); _eau.mouse_filter = Control.MOUSE_FILTER_IGNORE; var me := ShaderMaterial.new(); me.shader = load("res://menu/gouttes.gdshader"); _eau.material = me; _eau.visible = false; add_child(_eau); bulle.set_anchors_preset(Control.PRESET_FULL_RECT); bulle.mouse_filter = Control.MOUSE_FILTER_IGNORE; bulle.draw.connect(_dessine); add_child(bulle); mot.mouse_filter = Control.MOUSE_FILTER_IGNORE; mot.draw.connect(_papier); add_child(mot); bord = Bord.new(self); add_child(bord); add_child(Roue.new(j)); carte = Carte.new(self); add_child(carte); jeu.hud_touche = _touche; jeu.gagne.connect(_fete)
var _defi_a := 0.; var bord: Bord; var carte: Carte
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
# ------------------------------------------------------------------ la matiere de l'affichage : papier dechire, bande gravee, allumette, pinte
const ENCRE := Color(.17, .09, .07); const ROUGE := Color(.66, .15, .10)
static var _papier_t: Texture2D
func bout(q: Vector2, l: float, h: float, a: float, graine := 0, incl := 0., teinte := Color(.97, .92, .81)) -> void:   # une bande de papier, dechiree a droite
	if _papier_t == null: _papier_t = load("res://menu/ecrans/papier.png")
	var p := PackedVector2Array([Vector2.ZERO, Vector2(l, 0)]); var n := 6; for i in range(1, n): p.append(Vector2(l + (((i * 7 + graine * 13) % 9) - 4.) * h * .022, h * i / n))
	p.append(Vector2(l - h * .05, h)); p.append(Vector2(((graine % 5) - 2) * h * .012, h)); var om := PackedVector2Array(); for v in p: om.append(v + Vector2(h * .05, h * .09))
	var uv := PackedVector2Array(); for v in p: uv.append(Vector2(.08 + (graine % 7) * .04, .10 + (graine % 5) * .11) + v / (h * 9.))
	bulle.draw_set_transform(q, incl); bulle.draw_colored_polygon(om, Color(.02, .01, .005, .34 * a)); bulle.draw_polygon(p, PackedColorArray([Color(teinte, a)]), uv, _papier_t); bulle.draw_line(Vector2(0, h - 1), Vector2(l - h * .06, h - 1), Color(.55, .42, .28, .5 * a), 1.4, true); bulle.draw_set_transform(Vector2.ZERO)
func encre(q: Vector2, t: String, n: float, c: Color, centre := 0., police := "sansita-gras") -> void: var f := Platine.police(police); q.x -= large(t, n, police) * centre; bulle.draw_string(f, q.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(n), 1), c)
func signe(q: Vector2, k: String, t: String, e: float, a: float) -> float:   # la touche, posee sur sa bande de papier ; rend la largeur
	var lt := large_touche(k, e); var l := lt * .5 + large(t, 28 * e) + 36 * e; bout(q + Vector2(lt * .5, 3 * e), l, 42 * e, a, absi(t.hash()) % 97); encre(q + Vector2(lt + 13 * e, 33 * e), t, 28 * e, Color(ENCRE, a)); _touche(bulle, q.round(), k, e, a); return lt * .5 + l
static func large_signe(k: String, t: String, e: float) -> float: return large_touche(k, e) + large(t, 28 * e) + 36 * e
func _rangee(l: Array, q: Vector2, e: float, a: float) -> void:   # [[touche, texte], ...] cote a cote, centre sur q
	var tot := -18. * e; for x: Array in l: tot += large_signe(x[0], x[1], e) + 18 * e
	if tot > bulle.size.x * .94: e *= bulle.size.x * .94 / tot; tot = bulle.size.x * .94
	q.x -= tot * .5; for x: Array in l: signe(q, x[0], x[1], e, a); q.x += large_signe(x[0], x[1], e) + 18 * e
func gravure(q: Vector2, t: String, n: float, a: float, c := Color(.12, .10, .11), vif := 0.) -> void:   # le nom, frappe sur une bande de plastique
	if t == "": return
	var l := large(t, n) + n * 1.1; var h := n * 1.42; var o := (q - Vector2(l * .5, h * .74)).round(); var s := StyleBoxFlat.new(); s.set_corner_radius_all(maxi(int(h * .10), 1)); s.bg_color = Color(c.lerp(AMBRE.darkened(.25), vif), .94 * a); s.shadow_color = Color(0, 0, 0, .30 * a); s.shadow_size = int(h * .16); s.border_width_top = maxi(int(h * .05), 1); s.border_color = Color(1, 1, 1, .20 * a); bulle.draw_style_box(s, Rect2(o, Vector2(l, h)))
	var f := Platine.police("sansita-gras"); var b := o + Vector2(n * .55, h * .74); bulle.draw_string(f, b + Vector2(0, n * .06), t, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(n), 1), Color(0, 0, 0, .5 * a)); bulle.draw_string(f, b, t, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(n), 1), Color(.98, .96, .92, a))
func allumette(q: Vector2, l: float, k: float, e: float, a := 1.) -> void:   # le temps qui reste : une allumette se consume de droite a gauche
	k = clampf(k, 0., 1.); var x := l * k; var t := Time.get_ticks_msec() / 1000.; var ep := 7. * e; var cendre := PackedVector2Array(); for i in 9: var u := i / 8.; cendre.append(q + Vector2(lerpf(x, l, u), -sin(u * PI * .5) * (1. - k) * 26. * e + ep * .5))
	if k < .995: bulle.draw_polyline(cendre, Color(.10, .08, .07, .9 * a), 3.6 * e, true)
	bulle.draw_rect(Rect2(q + Vector2(2, 3) * e, Vector2(x, ep)), Color(0, 0, 0, .32 * a)); bulle.draw_rect(Rect2(q, Vector2(x, ep)), Color(.90, .73, .47, a)); bulle.draw_rect(Rect2(q + Vector2(0, ep * .6), Vector2(x, ep * .4)), Color(.68, .48, .27, a)); bulle.draw_rect(Rect2(q + Vector2(maxf(x - 26 * e, 0.), 0), Vector2(minf(26 * e, x), ep)), Color(.16, .09, .06, .75 * a))
	if k <= .01: return
	var h := (34. + 5. * sin(t * 13.) + 3. * sin(t * 29.)) * e * (1.25 if k < .27 else 1.); var o := q + Vector2(x, ep * .6); bulle.draw_circle(o - Vector2(0, h * .4), h * 1.3, Color(1., .55, .15, .10 * a), true, -1., true)
	for d: Array in [[1., Color(.98, .42, .10, .92)], [.70, Color(1., .72, .22, .95)], [.38, Color(1., .95, .75, 1.)]]:
		var g := PackedVector2Array(); for i in 15: var w := TAU * i / 15.; var y := -cos(w); var la: float = sin(w) * .30 * (1. - .55 * clampf(-y * .5 + .5, 0., 1.) if y < 0. else 1.); g.append(o + Vector2(la * h * d[0] + sin(t * 9. + y * 2.) * h * .05 * clampf(-y, 0., 1.), (y * .5 - .38) * h * d[0]))
		bulle.draw_colored_polygon(g, Color(d[1], (d[1] as Color).a * a))
func pinte(q: Vector2, h: float, k: float, a := 1., chaud := 0.) -> void:   # la force : une pinte qui se remplit ; q est le milieu du pied
	var e := h / 100.; var v := func(x: float, y: float) -> Vector2: return q + Vector2(x * lerpf(.66, 1., y / 100.), -y) * e
	var b := 6.; var n: float = lerpf(b, 82., clampf(k, 0., 1.)); var fond := PackedVector2Array([v.call(-31., 0.), v.call(31., 0.), v.call(31., 100.), v.call(-31., 100.)]); bulle.draw_colored_polygon(fond, Color(.06, .035, .02, .50 * a))
	if k > .01:
		var bi := Color(.93, .60, .12).lerp(Color(.92, .22, .10), chaud); bulle.draw_polygon(PackedVector2Array([v.call(-26., b), v.call(26., b), v.call(26.5, n), v.call(-26.5, n)]), PackedColorArray([Color(bi.darkened(.25), a), Color(bi.darkened(.25), a), Color(bi.lightened(.12), a), Color(bi.lightened(.12), a)])); var t := Time.get_ticks_msec() / 1000.
		for i in 9: var y := fposmod(t * (14. + i * 3.) + i * 31., 100.); if y < n - 6. and y > b: bulle.draw_circle(v.call(-20. + (i * 17) % 40, y), (1.1 + (i % 3) * .5) * e, Color(1., .92, .65, .7 * a), true, -1., true)
		for i in 5: bulle.draw_circle(v.call(-21. + i * 10.5, n + 2.), (7.4 + (i % 2) * 1.5) * e, Color(1., .97, .89, a), true, -1., true)
	bulle.draw_polyline(PackedVector2Array([v.call(-31., 100.), v.call(-31., 0.), v.call(31., 0.), v.call(31., 100.)]), Color(1., .98, .92, .85 * a), 3.4 * e, true); bulle.draw_line(v.call(-22., 88.), v.call(-22., 18.), Color(1, 1, 1, .30 * a), 4. * e, true)

func _dessine() -> void:
	var e := _ech(); var w := bulle.size; if w.y < 200.: return
	if actif:
		_noms(e); if jeu.a_table != null: _table(jeu.a_table, e)
		elif jeu.mode != null: _mode(e)
		elif jeu.armes.genre_de(Reseau.moi()) == "revolver" and jeu.joueur.monture == null and jeu.joueur.siege == null: var m := bulle.size * .5; bulle.draw_circle(m, 5.4 * e, Color(0, 0, 0, .55), true, -1., true); bulle.draw_circle(m, 3.6 * e, CREME, true, -1., true)
		if _a > .01 and not _l.is_empty(): _offres(e)
		if _pan > .01 and jeu.a_table == null: _score(e)
		_micro(e)
	var y := 64 * e; if actif: y = _defi(e, y)
	for d: Array in _dits: var a := clampf(d[2] * 5., 0., 1.) * clampf(d[1] * 2., 0., 1.); var g := absi(str(d[0]).hash()) % 97; var l := large(d[0], 28 * e) + 48 * e; var q := Vector2((w.x - l) * .5, y - 38 * e + (1. - a) * -26 * e); bout(q, l, 48 * e, a, g, (g % 5 - 2) * .004); encre(q + Vector2(24, 34) * e, d[0], 28 * e, Color(ENCRE, a)); y += 54 * e * a
	if actif: _tricher(e); jeu.oeufs.dessiner(self, e); jeu.figures.dessiner(self, e); jeu.livraison.dessiner(self, e); jeu.rallye.dessiner(self, e)
	_verdict(e); _gagner(e); _qr(e); _soiree(e)
func _tricher(e: float) -> void:
	var T := jeu.triche; var w := bulle.size
	if T.moi_t >= 0.: var q := Vector2(w.x * .5 - 150 * e, w.y * .70); allumette(q + Vector2(0, 26) * e, 300 * e, 1. - clampf(T.moi_t / Triche.DUREE, 0., 1.), e); var lr := large("Reste naturel…", 29 * e) + 44 * e; bout(q + Vector2(150 * e - lr * .5, -46 * e), lr, 48 * e, 1., 3); encre(q + Vector2(150, -12) * e, "Reste naturel…", 29 * e, ENCRE, .5)
	elif T.ouvert and not T.vue.is_empty():
		var l: Array = T.vue.l; var h := (96 + 58 * l.size()) * e; var la := 560. * e; for x: Array in l: la = maxf(la, large(x[1], 30 * e) + 230 * e)
		h += 44 * e; var o := Vector2(w.x * .5 - la * .5, w.y * .60 - h * .5); bulle.draw_set_transform(o, -.012); bulle.draw_rect(Rect2(Vector2(6, 11) * e, Vector2(la, h)), Color(0, 0, 0, .34)); bulle.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(Vector2.ZERO, Vector2(la, h)), false, Color(.96, .91, .80)); bulle.draw_set_transform(Vector2.ZERO)
		encre(o + Vector2(28, 50) * e, "Entre nous…", 40 * e, ROUGE, 0., "main-pinceau")
		for i in l.size():
			var q := o + Vector2(26, 72 + 58 * i) * e; var p: int = l[i][2]; var c := Color(.13, .42, .20).lerp(Color(.76, .13, .07), clampf((65. - p) / 45., 0., 1.)); var k := _touche(bulle, q, Jeu.touche("choix%d" % (i + 1)), e, 1.); encre(q + Vector2(k + 14 * e, 33 * e), l[i][1], 29 * e, ENCRE); encre(Vector2(o.x + la - 34 * e, q.y + 37 * e), "%d %%" % p, 44 * e, c, 1., "main-pinceau")
			if i < l.size() - 1: bulle.draw_dashed_line(q + Vector2(0, 52) * e, Vector2(o.x + la - 30 * e, q.y + 52 * e), Color(.5, .36, .24, .45), 1.6 * e, 7 * e)
		var v: Array = T.vue.vus; var t := "Personne ne te regarde." if v.is_empty() else ", ".join(v.map(func(id: int) -> String: return Table.nom_de(id))) + (" te regarde." if v.size() == 1 else " te regardent."); if T.vue.calme: t = "Tout le monde regarde ailleurs, c'est le moment."
		encre(o + Vector2(30 * e, h - 26 * e), t, 34 * e, Color(.10, .12, .28), 0., "main-stylo")
func _defi(e: float, y: float) -> float:   # le defi, ou la photo qui se prepare : une bande en haut, et l'allumette qui se consume
	var D: Dictionary = jeu.defis.d; var s := jeu.souvenirs; var t := ""; var k := 1.; var bas := ""
	if s.fin != 0: t = "Photo au bord de la piscine dans %d" % ceili(s.reste()); k = s.reste() * 1000. / Souvenirs.ATTENTE
	elif D.has("bilan"): t = D.bilan; k = 0.
	elif D.has("t"): t = D.t; k = clampf((int(D.fin) - Reseau.horloge()) / 1000. / float(D.dur), 0., 1.); bas = "%d jetons" % int(D.p)
	if t == "": _defi_a = 0.; return y
	_defi_a = move_toward(_defi_a, 1., get_process_delta_time() * 4.); var u := 1. - pow(1. - _defi_a, 3.); var f := "main-pinceau"; var n := 50. * e; var l := large(t, n, f) + 70 * e; var h := 78. * e; var w := bulle.size.x; if l > w * .86: n *= w * .86 / l; l = w * .86
	var q := Vector2((w - l) * .5, 22 * e - (1. - u) * 130 * e); bout(q, l, h, 1., 5, -.006, Color(.98, .86, .52) if not D.has("bilan") or s.fin != 0 else Color(.97, .92, .81)); encre(q + Vector2(l * .5, 54 * e), t, n, Color(.52, .09, .07) if not D.has("bilan") else ENCRE, .5, f)
	if k > 0.: allumette(q + Vector2(l * .5 - 170 * e, h + 16 * e), 340 * e, k, e)
	if bas != "": ecrit(q + Vector2(l * .5 + 190 * e, h + 26 * e), bas, 27 * e, CREME)
	return y + (112 if k > 0. else 78) * e
func _soiree(e: float) -> void:   # l'eclair de la photo, puis la feuille du palmares
	var s := jeu.souvenirs; if s.eclair > 0.: bulle.draw_rect(Rect2(Vector2.ZERO, bulle.size), Color(1, .97, .9, pow(s.eclair, 2.) * .9))
	if s.palm.is_empty() or s.palm.t < .9: return
	var t: float = s.palm.t - .9; var u := 1. - pow(1. - clampf(t * 2.2, 0., 1.), 3.); var v := clampf((15.1 - t) * 2., 0., 1.); var z := e * .86; var l := 760. * z; var h: float = (190. + 140. * s.palm.l.size()) * z; var o := Vector2(bulle.size.x - (l + 60 * e) * u * v, (bulle.size.y - h) * .5); bulle.draw_set_transform(o, .018); bulle.draw_rect(Rect2(Vector2(7, 12) * e, Vector2(l, h)), Color(0, 0, 0, .35)); Souvenirs.dessiner(bulle, {"j": "", "l": s.palm.l}, l, h, z); bulle.draw_set_transform(Vector2.ZERO)
func _verdict(e: float) -> void:   # un coup de tampon
	var v: Dictionary = jeu.triche.verdict; if v.is_empty(): return
	var t: float = v.t; var a := clampf((5. - t) * 2., 0., 1.); var u := 1. + .9 * exp(-t * 14.) * cos(t * 22.); var c := Color(.80, .13, .09, a) if v.g else Color(.16, .30, .62, a); var m := "Flagrant délit" if v.g else "Fausse accusation"; var f := "main-pinceau"; var l := large(m, 104 * e, f) + 90 * e; var h := 152. * e; var o := Vector2(bulle.size.x * .5, bulle.size.y * .64)
	bulle.draw_set_transform(o, -.055, Vector2.ONE * u); var s := StyleBoxFlat.new(); s.bg_color = Color(.95, .90, .79, .93 * a); s.set_corner_radius_all(int(12 * e)); s.shadow_color = Color(0, 0, 0, .4 * a); s.shadow_size = int(20 * e); bulle.draw_style_box(s, Rect2(Vector2(-l, -h) * .5, Vector2(l, h))); s.shadow_size = 0; s.draw_center = false; s.border_color = c; s.set_border_width_all(int(7 * e)); bulle.draw_style_box(s, Rect2(Vector2(-l, -h) * .5 + Vector2(11, 11) * e, Vector2(l, h) - Vector2(22, 22) * e))
	bulle.draw_string(Platine.police(f), Vector2(-l * .5, 35 * e), m, HORIZONTAL_ALIGNMENT_CENTER, l, maxi(int(104 * e), 1), c); bulle.draw_set_transform(Vector2.ZERO)
	var qui := Table.nom_de(v.qui); var par := "la maison" if v.par == 0 else Table.nom_de(v.par); var n: int = v.n; var moi := Reseau.moi(); var d := "Tu trichais. Tu verses %d jetons à %s." % [n, par] if v.g and v.qui == moi and n > 0 else "%s trichait. %d jetons pour toi." % [qui, n] if v.g and v.par == moi and n > 0 else "Tu lui dois %d jetons." % n if not v.g and v.par == moi and n > 0 else "%s trichait. %d jetons pour %s." % [qui, n, par] if v.g and n > 0 else "%s trichait." % qui if v.g else "%s n'avait rien fait. %s lui doit %d jetons." % [qui, par, n] if n > 0 else "%s n'avait rien fait." % qui
	ecrit(o + Vector2(0, h * .5 + 54 * e), d, 33 * e, Color(CREME, a), .5)
var _calme := 0.   # au volant, l'aide s'efface d'elle-meme : la route d'abord
func _offres(e: float) -> void:
	if jeu.joueur.monture != null:
		var f := e * .84; var a := _a * clampf(2.2 - _calme * .4, 0., 1.); if a < .02 or carte.ouverte: return
		for i in _l.size(): signe(Vector2(34 * e - (1. - a) * 60 * e, bulle.size.y - (84 + (_l.size() - 1 - i) * 47) * e).round(), _l[i][0], _l[i][1], f, a)
		return
	var l := 0.; for x: Array in _l: l = maxf(l, large_signe(x[0], x[1], e))
	for i in _l.size(): signe((_q + Vector2(-l * .5, (i - (_l.size() - 1) * .5) * 55 * e - 23 * e + (1. - _a) * 9 * e)).round(), _l[i][0], _l[i][1], e, _a)
const BANDES: Array[Color] = [Color(.46, .10, .09), Color(.10, .22, .36), Color(.11, .30, .20), Color(.36, .20, .08), Color(.28, .12, .30), Color(.12, .11, .12)]
func _noms(e: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null or jeu.a_table != null: return
	for id: int in jeu.invites:
		var g: Invite = jeu.invites[id]; var o := g.p.monde(g.p.P[g.p.N.tete]) + Vector3(0, .42 * g.p.ech, 0); var d := o.distance_to(c.global_position); if c.is_position_behind(o): continue
		var a := smoothstep(9., 5., d) * smoothstep(.6, 1.1, d) if Reglages.d.noms else 0.; if g.parle > .05: a = maxf(a, .85 * smoothstep(14., 9., d))
		if a > .02: var q := c.unproject_position(o); var n := clampf(30. - d * 1.6, 19., 28.) * e; gravure(q, g.nom, n, a, BANDES[absi(id) % 6], clampf(g.parle * 1.4, 0., 1.))
func _mode(e: float) -> void:
	var p := jeu.mode.panneau(); if p.is_empty(): return
	if p.get("bourse", false): _bourse(e)
	var w := bulle.size; var q := Vector2(w.x * .5, w.y * .87)
	if p.get("force", 0.) > .0: pinte(q + Vector2(-400, 26) * e, 132 * e, p.force, 1., smoothstep(.7, 1., p.force))
	if jeu.mode is Flechettes: var f: Flechettes = jeu.mode; if f.serre > 0.: pinte(q + Vector2(0, -52) * e, 132 * e, f.serre)
	var b: String = p.get("bas", ""); if b != "": var lb := large(b, 28 * e) + 48 * e; bout(q - Vector2(lb * .5, 34 * e), lb, 48 * e, 1., 11); encre(q, b, 28 * e, ENCRE, .5)
	if jeu.mode is Billard8 or jeu.mode is Petanque or jeu.mode is Flechettes or jeu.mode is Pong:
		if jeu.triche.a_portee() and not jeu.triche.ouvert: for i in 2: _coin(["Tricher", "J'accuse"][i], Jeu.touche(["tricher", "accuser"][i]) if not Manette.active or i == 0 else Jeu.touche("roue"), i + 1, e)
	if p.has("touches"): _rangee(p.touches, Vector2(w.x * .5, w.y - 84 * e), e * .94, 1.)
	if p.has("pres"): var c := get_viewport().get_camera_3d(); if c != null and not c.is_position_behind(p.pres[0]): var o := c.unproject_position(p.pres[0]); _note(o, p.pres[1], 30 * e)
	if p.has("sortir"): var ks := Jeu.touche("tomber"); signe(Vector2(w.x - 40 * e - large_signe(ks, p.sortir, e), w.y - 142 * e), ks, p.sortir, e, 1.); return
	var kl := Jeu.touche("utiliser"); signe(Vector2(w.x - 40 * e - large_signe(kl, "Lâcher", e), w.y - 80 * e), kl, "Lâcher", e, 1.)
func _score(e: float) -> void:   # la feuille de score, posee en haut a gauche
	var p := _panneau; var l: Array = p.get("lignes", []); var u := 1. - pow(1. - _pan, 3.); var s := "main-stylo"
	if l.is_empty(): ecrit(Vector2(bulle.size.x * .5, bulle.size.y * .16), p.get("txt", ""), (38 if p.get("alerte", false) else 30) * e, Color(Color(1., .45, .25) if p.get("alerte", false) else CREME, u), .5); return
	var h: float = (112 + 50 * l.size() + (46 if p.txt != "" else 0)) * e; var la := maxf(330. * e, large(p.txt, 34 * e, s) + 60 * e)
	for x: Array in l: la = maxf(la, large(x[0], 41 * e, s) + large(x[1], 44 * e, s) + 92 * e)
	var o := Vector2(lerpf(-la - 40 * e, 44 * e, u), 44 * e); bulle.draw_set_transform(o, -.022); bulle.draw_rect(Rect2(Vector2(4, 7) * e, Vector2(la, h)), Color(0, 0, 0, .3)); bulle.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(Vector2.ZERO, Vector2(la, h)), false, Color(.95, .90, .79))
	bulle.draw_string(Platine.police("main-pinceau"), Vector2(26, 58) * e, p.titre, HORIZONTAL_ALIGNMENT_LEFT, -1, int(42 * e), Color(.45, .12, .10)); var y := 108. * e
	for x: Array in l:
		var c := Color(.10, .12, .28); bulle.draw_string(Platine.police(s), Vector2(26 * e, y), x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(41 * e), c); bulle.draw_string(Platine.police(s), Vector2(26 * e, y), x[1], HORIZONTAL_ALIGNMENT_RIGHT, la - 52 * e, int(44 * e), c)
		if x[2]: bulle.draw_polyline(PackedVector2Array([Vector2(24 * e, y + 8 * e), Vector2(24 * e + large(x[0], 41 * e, s) * .5, y + 12 * e), Vector2(30 * e + large(x[0], 41 * e, s), y + 7 * e)]), Color(.72, .16, .12), 3.2 * e, true)
		y += 50 * e
	if p.txt != "": bulle.draw_string(Platine.police(s), Vector2(26 * e, y + 2 * e), p.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * e), Color(.45, .12, .10))
	bulle.draw_set_transform(Vector2.ZERO)
const REGLES := {"Le Seau": "Le Seau : pose tes cartes en jurant que ce sont les bonnes. Pris à mentir, tu tires la chaînette.", "Dés menteurs": "Dés menteurs : annonce toujours plus haut, ou crie au menteur.", "Blackjack": "Blackjack : approche 21 sans dépasser, bats la banque."}
func _large_rangee(l: Array, e: float) -> float:
	var tot := -18. * e; for x: Array in l: tot += large_signe(x[0], x[1], e) + 18 * e
	return minf(tot, bulle.size.x * .94)
func _table(t: Table, e: float) -> void:
	var w := bulle.size; var c := get_viewport().get_camera_3d(); var v := t.vue; var bas := w.y - 92 * e
	_bourse(e)
	if v.is_empty():
		var n := t.assises().size(); var r := 0; for i in t.choix.size(): if REGLES.has(t.choix[i]): _note(Vector2(w.x * .5, bas - (96 + 52 * r) * e), REGLES[t.choix[i]], 26 * e); r += 1
		if not Reseau.seul() and n < 2 and t.name != "Blackjack": _note(Vector2(w.x * .5, bas - 34 * e), "Il manque quelqu'un à cette table", 28 * e)
		elif Reseau.seul(): _note(Vector2(w.x * .5, bas - 34 * e), "Seul, tu t'entraînes contre les habitués, sans jetons", 27 * e)
		var l := []; if Reseau.seul() or n > 1 or t.name == "Blackjack": for i in t.choix.size(): l.append([Jeu.touche("n%d" % (i + 1)), t.choix[i]])
		l.append([Jeu.touche("tomber"), "Se lever"]); _rangee(l, Vector2(w.x * .5, bas), e, 1.); return
	var m := Vector2(w.x * .5, w.y * .47)   # les messages sont poses sur le tapis, juste devant le milieu : les visages restent libres
	for p: Dictionary in v.p:
		if p.id == Reseau.moi() and c != null: var o := t.place(p.s, .12 if t.demi else -.12 if v.j == "Dés menteurs" else -.36); m = c.unproject_position(o).clamp(w * Vector2(.25, .12), w * Vector2(.75, .56)) if not c.is_position_behind(o) else m
		if p.id == Reseau.moi() or c == null: continue
		var o := t.place(p.s, 1.0) + Vector3(0, .11, 0); if c.is_position_behind(o): continue
		var q := c.unproject_position(o); q = q.clamp(Vector2(90, 70) * e, w - Vector2(90, 260) * e); var a := .42 if p.dehors else 1.; gravure(q, Table.nom_de(p.id), 24 * e, a, BANDES[absi(p.id) % 6], .8 if p.tour else 0.); if v.j in ["Poker", "Blackjack"]: _pion(q + Vector2(-large(_nombre(p.jetons), 22 * e) * .5 - 12 * e, 26 * e), 9 * e, 0., Color("a82a22")); ecrit(q + Vector2(5 * e, 34 * e), _nombre(p.jetons), 22 * e, Color(CREME, a), .5)
		if p.parle != "": _note(q + Vector2(0, -36 * e), p.parle, 28 * e, a)
		if p.tour and t._reste > 0.: allumette(q + Vector2(-46, 26 if not v.j in ["Poker", "Blackjack"] else 50) * e, 92 * e, clampf(t._reste / 30., 0., 1.), e * .55)
	m.y -= 20 * e; if v.txt != "": ecrit(m, Table.lire(v.txt), 46 * e, CREME, .5, "main-pinceau")
	if v.pot > 0: ecrit(m + Vector2(0, 36 * e if v.txt != "" else -6 * e), "Pot : %s" % _nombre(v.pot), 40 * e, AMBRE, .5, "main-pinceau")
	var l := []; var h := bas - 24 * e
	for a: Array in v.get("act", []):
		var x: String = a[2]; if a[0] in ["relancer", "miser"]: x = "%s %d" % [a[2], t.montant]
		elif a[0] == "annoncer": x = "Annoncer %d × %d" % t.pari
		l.append([Jeu.touche("choix%d" % a[1]), x])
	if not l.is_empty():
		var plus := []   # sur la meme rangee que les actions, sinon l'aide tombe sur les cartes
		if v.has("choix") and v.choix[1] > v.choix[0]: plus = [[Jeu.paire("avancer", "reculer"), "changer la mise"]]
		elif v.has("pari"): plus = [[Jeu.paire("avancer", "reculer"), "combien"], [Jeu.paire("gauche", "droite"), "quelle face"]]
		elif v.get("prendre", 0) > 0:   # le signe est sur la carte elle-meme
			for k in 5:
				var o: Dictionary = t._cartes.get("%d_%d" % [Reseau.moi(), k], {}); if o.is_empty() or c == null: break
				var s := Jeu.touche("n%d" % (k + 1)); var f := e * .74; _touche(bulle, (c.unproject_position((o.n as Node3D).global_position + (o.n as Node3D).global_basis.z.normalized() * -.055) - Vector2(large_touche(s, f) * .5, 52 * f)).round(), s, f, 1. if t.pris & 1 << k else .82)
		l = plus + l
		_rangee(l, Vector2(w.x * .5, bas), e, 1.); if t._reste > 0.: allumette(Vector2(w.x * .5 - 170 * e, w.y - 24 * e), 340 * e, clampf(t._reste / 30., 0., 1.), e * .9)
	elif v.ph != "": _note(Vector2(w.x * .5, bas + 34 * e), v.get("txt2", ""), 27 * e)
	if not l.is_empty() and v.has("txt2"): _note(Vector2(42 * e + large(v.txt2, 28 * e) * .5 + 22 * e, w.y - 42 * e - (62 * e if w.x * .5 - _large_rangee(l, e) * .5 < large(v.txt2, 28 * e) + 100 * e else 0.)), v.txt2, 28 * e)
	if v.has("dit") and v.dit[0] > 0 and v.ph == "annonces": ecrit(m + Vector2(0, (76 if v.pot > 0 else 40) * e), "Dernière annonce : %d × %d" % [v.dit[0], v.dit[1]], 42 * e, CREME, .5, "main-pinceau")
	if v.ph != "" and not jeu.triche.ouvert:
		for i in 2: _coin(["Tricher", "J'accuse"][i], Jeu.touche(["tricher", "accuser"][i]) if not Manette.active or i == 0 else Jeu.touche("roue"), i + 1, e)
	_coin("Se lever", Jeu.touche("tomber"), 0, e)
func _coin(t: String, k: String, i: int, e: float) -> void: var f := e * .86; signe(Vector2(bulle.size.x - 36 * e - large_signe(k, t, f), bulle.size.y - (74 + 52 * i) * e), k, t, f, .95)
func _note(q: Vector2, t: String, n: float, a := 1.) -> void:   # un mot sur un bout de papier, centre sur q
	if t == "": return
	var l := large(t, n) + n * 1.6; bout(q - Vector2(l * .5, n * 1.17), l, n * 1.68, a, absi(t.hash()) % 97); encre(q, t, n, Color(ENCRE, a), .5)
func _bourse(e: float) -> void:   # mes jetons : une vraie pile, et le compte a cote
	var t := _nombre(int(_jetons)); var l := large(t, 36 * e) + 74 * e; var q := Vector2(bulle.size.x - 36 * e - l, 26 * e); bout(q, l, 54 * e, 1., 5); encre(q + Vector2(l - 22 * e, 40 * e), t, 36 * e, ENCRE, 1.); var n := clampi(1 + int(log(maxf(_jetons, 1.)) / log(3.2)), 1, 8); var C := [Color("a82a22"), Color("1f3f7a"), Color("1d5a35"), Color("202024")]
	for i in n: var o := q + Vector2(8, 44 - i * 6.5) * e; var c: Color = C[i % 4]; bulle.draw_set_transform(o, 0., Vector2(1., .36)); bulle.draw_circle(Vector2(0, 15) * e, 25 * e, c.darkened(.5), true, -1., true); bulle.draw_circle(Vector2.ZERO, 25 * e, c, true, -1., true); for k in 6: bulle.draw_arc(Vector2.ZERO, 21 * e, TAU * k / 6. - .22, TAU * k / 6. + .22, 5, Color(.95, .90, .78), 6 * e)
	bulle.draw_set_transform(Vector2.ZERO)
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
	if Reglages.d.direct: _note(Vector2(bulle.size.x * .5, bulle.size.y * .3), "Code du téléphone caché : tu es en direct", 32 * e); return
	var a := clampf(t.montre * 3., 0., 1.); var air: bool = Airplay.ici != null and Airplay.ici.visible_; var h := 178. if air else 0.; var s := Vector2(430, 520 + h) * e; var o := Vector2(bulle.size.x - s.x - 60 * e, (bulle.size.y - s.y) * .5); bulle.draw_rect(Rect2(o + Vector2(5, 9) * e, s), Color(0, 0, 0, .35 * a)); bulle.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(o, s), false, Color(.97, .94, .87, a)); bulle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; bulle.draw_texture_rect(t.image, Rect2(o + Vector2(35, 30 + h) * e, Vector2(360, 360) * e), false, Color(1, 1, 1, a)); var c := Color(.12, .09, .09, a)
	if air:   # le plus simple d'abord : la liste AirPlay de l'iPhone
		bulle.draw_string(Platine.police("sansita-gras"), o + Vector2(0, 58) * e, "Sur ton iPhone, ouvre AirPlay", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(25 * e), c); bulle.draw_string(Platine.police("sansita-gras"), o + Vector2(0, 88) * e, "et choisis", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(21 * e), Color(c, .7 * a)); var fn := Platine.police("main-stylo"); var tn := int(46 * e)
		while tn > 12 and fn.get_string_size(Airplay.ici.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, tn).x > s.x - 50. * e: tn -= 1
		bulle.draw_string(fn, o + Vector2(0, 134) * e, Airplay.ici.nom, HORIZONTAL_ALIGNMENT_CENTER, s.x, tn, Color(.50, .12, .09, a)); bulle.draw_dashed_line(o + Vector2(30, 170) * e, o + Vector2(400, 170) * e, Color(c, .45 * a), 2. * e, 9. * e); o += Vector2(0, h) * e
	bulle.draw_string(Platine.police("sansita-gras"), o + Vector2(0, 424) * e, "Ou vise ce code avec ton téléphone" if air else "Vise ce code avec ton téléphone", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(25 * e), c); bulle.draw_string(Platine.police("sansita-gras"), o + Vector2(0, 456) * e, "Même Wi-Fi que ce PC", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(21 * e), Color(c, .7 * a)); bulle.draw_string(Platine.police("machine"), o + Vector2(0, 492) * e, t.adresse, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(16 * e), Color(c, .8 * a))
func texte_aide() -> String:
	var t := func(n: String) -> String: return Manette.mot(Jeu.touche(n))
	if Manette.active: return "%s  marcher     %s  courir\n%s  sauter     %s  utiliser\n%s  frapper, boire, fumer\n%s  bousculer     %s  gifler\n%s  réactions et danses\n%s  danser     %s  se lever, tomber\n%s  la carte ; garde-le : ce mot" % [Manette.mot("@s0h"), t.call("courir"), t.call("sauter"), t.call("utiliser"), t.call("agir"), t.call("pousser"), t.call("gifler"), t.call("roue"), t.call("danser"), t.call("tomber"), t.call("aide")]
	var l := "%s%s%s%s  marcher\n%s  courir     %s  sauter\n%s  utiliser     %s  se lever, tomber\n" % [t.call("avancer"), t.call("gauche"), t.call("reculer"), t.call("droite"), t.call("courir"), t.call("sauter"), t.call("utiliser"), t.call("tomber")]
	if Reglages.d.tabac: l += "%s  cigarette     %s  cigare\n" % [t.call("fumer"), t.call("cigare")]
	l += "%s  boire, frapper\n%s  bousculer\n%s  gifler     %s  poser\n%s  réactions, danses\n%s  la carte des environs\n" % [t.call("agir"), t.call("pousser"), t.call("gifler"), t.call("ranger"), t.call("roue"), t.call("carte")]
	if Reseau.ici != null and Reseau.ici.en_ligne: l += "%s  micro     code  %s" % [t.call("parler"), "caché" if Reglages.d.direct else Reseau.joli(Reseau.ici.code)]
	else: l += "%s  revoir ce mot" % t.call("aide")
	return l
var _mot_cle := []; var _mot_t := 0.
func _verifier_mot(e: float, dt: float) -> void:   # le papier n'est redessine que si son texte ou sa taille change
	_mot_t -= dt; if _mot_t > 0. and not _mot_cle.is_empty() and _mot_cle[1] == e: return
	_mot_t = .3; var k := [texte_aide(), e]; if k != _mot_cle: _mot_cle = k; mot.queue_redraw()
func _papier() -> void:
	var e := _ech(); var s := Vector2(520, 430) * e; var f := Platine.police("main-stylo"); mot.draw_rect(Rect2(Vector2(5, 9) * e, s), Color(0, 0, 0, .30)); mot.draw_texture_rect(load("res://menu/ecrans/papier.png"), Rect2(Vector2.ZERO, s), false, Color(.93, .88, .78)); var t := texte_aide(); var n := int(40 * e)
	while n > 8 and (f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > 460. * e or f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).y > 360. * e): n -= 1
	mot.draw_multiline_string(f, Vector2(34, 66) * e, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, -1, Color(.10, .12, .28))
	mot.draw_colored_polygon(PackedVector2Array([Vector2(188, -16) * e, Vector2(292, -21) * e, Vector2(294, 15) * e, Vector2(190, 20) * e]), Color(.93, .86, .62, .55))
func _process(dt: float) -> void:
	var l := []; if actif: for o: Array in jeu.offres: l.append([Jeu.touche(o[0]), o[1]])
	if l.is_empty() and actif and jeu.mode == null and jeu.a_table == null and jeu.invite != "": l = [[Jeu.touche("utiliser"), jeu.invite]]
	var on := not l.is_empty(); _a = move_toward(_a, 1. if on else 0., dt * 7.); var c := get_viewport().get_camera_3d()
	if on:
		if str(l) != _cle: _cle = str(l); _l = l; _a = minf(_a, .3); _calme = 0.
		_calme = _calme + dt if jeu.joueur.monture != null and jeu.joueur.monture.vitesse.length() > 3. else maxf(_calme - dt * 6., 0.)
		var but := Vector2(bulle.size.x * .5, bulle.size.y * .86)
		if jeu.invite_ou != Vector3.INF and c != null and not c.is_position_behind(jeu.invite_ou): but = c.unproject_position(jeu.invite_ou).clamp(bulle.size * Vector2(.18, .12), bulle.size * Vector2(.82, .86))
		var j := jeu.joueur; var dos := c.unproject_position(j.global_position + Vector3(0, j.taille * .6, 0)) if c != null and j.siege == null else Vector2(-1e4, 0); var la := 0.; for x: Array in _l: la = maxf(la, large(x[1], 30 * _ech()) + 58 * _ech())
		if absf(but.x - dos.x) < la * .5 + 60. * _ech() and but.y > dos.y - bulle.size.y * .22: but.x = dos.x + la * .5 + 78. * _ech()   # a cote du personnage, jamais sur son dos
		_q = but if _a < .35 else _q.lerp(but, 1. - exp(-dt * 16.))
	var p := {}
	if actif and jeu.joueur != null: for s in jeu.stands:
		var loin := jeu.joueur.global_position.distance_to(s.ou()); if loin > 5. and Reseau.seul() and s.inscrit() and jeu.mode != s: s.demander("sortir")
		if jeu.mode != null and jeu.mode != s or loin > 9. and not s.a_moi(): continue
		var x := s.panneau() if s.inscrit() or s is Petard or jeu.mode == s or not s.offres(jeu.joueur.global_position).is_empty() else {}; if not x.is_empty() and (x.lignes.size() > 0 or x.txt != ""): p = x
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
	bulle.queue_redraw(); _duree -= dt if actif else 0.; var montre := actif and jeu.a_table == null and jeu.mode == null and (_duree > 0. or Input.is_action_pressed("aide")); _m = move_toward(_m, 1. if montre else 0., dt * 2.6); var e := _ech(); var u := 1. - pow(1. - _m, 3.); mot.position = Vector2(lerpf(-620. * e, 52. * e, u), bulle.size.y - 510. * e); mot.rotation = lerpf(-.22, -.035, u); mot.visible = _m > 0.; 
	if mot.visible: _verifier_mot(e, dt)
