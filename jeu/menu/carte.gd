class_name Carte extends Control
## La carte routiere : on la deplie, on voit qui est ou, on choisit ou aller. Le papier est peint par fabrique/carte.py ; par-dessus, l'encre du joueur.
const X0 := -2240.; const Z0 := -2140.; const COTE := 4200.; const BLEU := Color(.10, .16, .42); const ROUGE := Color(.72, .10, .07)
var hud: Hud; var jeu: Jeu; var ouverte := false; var _a := 0.; var vise := -1; var _t := 0.; var _tex: Texture2D
static var ici: Carte = null; const IMAGE := "res://menu/ecrans/carte.jpg"
func _init(h: Hud) -> void: hud = h; jeu = h.jeu; ici = self; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; visible = false; draw.connect(_dessine); ResourceLoader.load_threaded_request(IMAGE)   # lue pendant que le reste charge
func lieux() -> Array:   # [nom, point de la route, habite, maison]
	var r := []; var v := jeu.voyage; var h := Reseau.nom(1) if not Reseau.seul() else ""; r.append(["Chez toi" if Reseau.maitre() else "Chez %s" % h, Monde.PORTAIL, true, 0])
	for m in range(1, v.maisons.size()):
		var q: int = v.habitant(m) if not Reseau.seul() else 0; r.append(["Chez toi" if q == Reseau.moi() and q != 0 else "Chez %s" % Reseau.nom(q) if q != 0 else v.nom(m), v.maisons[m][1] + Vector3(14., 0., 18.5), q != 0, m])
	r.append(["La ville", Vector3(Monde.LX[3], -66., Monde.LZ[2]), false, -1]); return r
func basculer() -> void:
	if ouverte: fermer(); return
	if jeu.joueur == null or not hud.actif or jeu.mode != null or jeu.a_table != null or not jeu.joueur.actif: return
	if _tex == null: _tex = ResourceLoader.load_threaded_get(IMAGE) if ResourceLoader.load_threaded_get_status(IMAGE) in [ResourceLoader.THREAD_LOAD_LOADED, ResourceLoader.THREAD_LOAD_IN_PROGRESS] else load(IMAGE)
	ouverte = true; visible = true; vise = -1; jeu.joueur.actif = false; Son.bruit("carte_glisse", jeu.joueur.global_position, .8); if not Manette.active: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Input.warp_mouse(size * Vector2(.5, .55))
func fermer() -> void:
	if not ouverte: return
	ouverte = false; Son.bruit("carte_glisse", jeu.joueur.global_position, .6); if hud.actif: jeu.joueur.actif = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _choisir(k: int) -> void:
	var l := lieux(); if k < 0 or k >= l.size(): return
	Son.bruit("cran", jeu.joueur.global_position, .8)
	if jeu.guide.actif() and jeu.guide.but.distance_to(l[k][1]) < 5.: jeu.guide.oublier(); return
	if Voyage.carte(jeu.joueur.global_position).distance_to(l[k][1]) < 40.: hud.dire("Tu y es déjà."); return
	jeu.guide.vers(l[k][1], l[k][0]); hud.dire("%s, %s de route. Suis les pancartes." % [l[k][0], Guide.dit(jeu.guide.long[-1])]); fermer()
var _rep := 0
func _input(e: InputEvent) -> void:
	if not ouverte: return
	var l := lieux()
	if e is InputEventJoypadMotion and (absf(e.axis_value) < .55 or Time.get_ticks_msec() - _rep < 220): get_viewport().set_input_as_handled(); return   # le stick avance d'un lieu a la fois
	if e is InputEventMouseMotion:
		var p := _p(); var m := 62. * hud._ech(); var k := -1; for i in l.size(): var d := _ou(p, l[i][1]).distance_to(e.position); if d < m: m = d; k = i
		if k != vise: vise = k; if k >= 0: Son.bruit("effleure", jeu.joueur.global_position, .5)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _choisir(vise)
	elif e.is_action_pressed("choix2") and not Reseau.seul() and jeu.rallye.e.is_empty() and (vise >= 0 or not e is InputEventJoypadButton): _defier(vise)
	elif e.is_action_pressed("carte") or e.is_action_pressed("pause") or e.is_action_pressed("tomber") and not e is InputEventJoypadButton or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B: fermer()
	elif e.is_action_pressed("utiliser") or e.is_action_pressed("sauter") or e.is_action_pressed("ui_accept"): _choisir(vise)
	else:
		var s := Vector2.ZERO; for q: Array in [["gauche", Vector2.LEFT], ["droite", Vector2.RIGHT], ["avancer", Vector2.UP], ["reculer", Vector2.DOWN], ["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]: if e.is_action_pressed(q[0]): s = q[1]; break
		if s != Vector2.ZERO: _pousser(s, l); _rep = Time.get_ticks_msec()
	get_viewport().set_input_as_handled()
func _pousser(s: Vector2, l: Array) -> void:   # au clavier ou a la manette : le lieu le plus proche de ce cote
	var p := _p(); var de := _ou(p, l[vise][1]) if vise >= 0 else _ou(p, Voyage.carte(jeu.joueur.global_position)); var m := 1e9; var k := vise
	for i in l.size():
		if i == vise: continue
		var d := _ou(p, l[i][1]) - de; var c := d.normalized().dot(s); if c < .35: continue
		var n := d.length() * (2. - c); if n < m: m = n; k = i
	if k != vise: vise = k; Son.bruit("effleure", jeu.joueur.global_position, .5)
func _p() -> Array:   # le coin de la feuille et son cote
	var c := size.y * .94; return [Vector2((size.x - c) * .5, (size.y - c) * .5), c]
func _ou(p: Array, w: Vector3) -> Vector2: return (p[0] as Vector2) + Vector2(w.x - X0, w.z - Z0) / COTE * float(p[1])
func _process(dt: float) -> void:
	if ouverte and not hud.actif: ouverte = false
	_a = move_toward(_a, 1. if ouverte else 0., dt * 3.6); _t += dt; visible = _a > .001; if visible: queue_redraw()
func _dessine() -> void:
	var u := 1. - pow(1. - _a, 3.); var p := _p(); var c: float = p[1]; var e := hud._ech(); draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .015, .01, .52 * u)); var bas := (1. - u) * size.y * .22
	for i in 6:   # six volets qui se deplient
		var k := clampf(_a * 2.1 - absf(i - 2.5) * .22, 0., 1.); k = k * k * (3. - 2. * k); var x := size.x * .5 + (i - 3.) * c / 6. * u; var l := c / 6. * lerpf(.35, 1., k) * u; var o := (1. - k) * (.5 if i % 2 == 0 else .25); draw_rect(Rect2(x + 7 * e, p[0].y + bas + 12 * e, l, c), Color(0, 0, 0, .30 * u)); draw_texture_rect_region(_tex, Rect2(x, p[0].y + bas, l + 1., c), Rect2(i * 2048. / 6., 0, 2048. / 6., 2048), Color(1. - o, 1. - o, 1. - o, u))
	if _a < .82: return
	var a := clampf((_a - .82) / .18, 0., 1.); var g := jeu.guide; var f := Platine.police("main-stylo"); var F := Platine.police("main-pinceau")
	if g.actif() and g.l.size() > g.i + 1:   # le trajet, repasse au feutre
		var t := PackedVector2Array(); for k in range(g.i, g.l.size(), 2): t.append(_ou(p, g.l[k]))
		t.append(_ou(p, g.l[-1])); if t.size() > 1: draw_polyline(t, Color(.12, .30, .85, .50 * a), 11. * e, true); draw_polyline(t, Color(.10, .22, .70, .55 * a), 5. * e, true)
	var L := lieux()
	for i in L.size():
		var q := _ou(p, L[i][1]); var s := i == vise; var but: bool = g.actif() and g.but.distance_to(L[i][1]) < 5.
		if L[i][2]: _entoure(q, 26. * e, Color(ROUGE, a), i); var n := 46. * e; var w := F.get_string_size(L[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(n)).x; var d := Vector2(-w * .5, 66. * e if i != 0 else 92. * e); var v := (q + d).clamp(p[0] + Vector2(40, 60) * e, p[0] + Vector2(c - w - 40 * e, c - 40 * e)); draw_string_outline(F, v, L[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), int(11 * e), Color(.96, .92, .80, .85 * a)); draw_string(F, v, L[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(n), Color(ROUGE, a))
		if s: draw_arc(q, (34. + 3. * sin(_t * 6.)) * e, 0., TAU, 40, Color(BLEU, a), 4.5 * e, true)
		if but: draw_line(q + Vector2(-15, -15) * e, q + Vector2(15, 15) * e, Color(BLEU, a), 6. * e, true); draw_line(q + Vector2(15, -15) * e, q + Vector2(-15, 15) * e, Color(BLEU, a), 6. * e, true)
	for id: int in jeu.invites: if is_instance_valid(jeu.invites[id]): var n: Invite = jeu.invites[id]; _punaise(_ou(p, Voyage.carte(n.global_position)), n.nom, Hud.BANDES[absi(id) % 6].lightened(.25), n.p.cap if "cap" in n.p else n.cap, e, a)
	_punaise(_ou(p, Voyage.carte(jeu.joueur.global_position)), "Toi", Color("e8a51c"), jeu.joueur.cap, e, a)
	if vise >= 0 and vise < L.size():   # le mot sous la carte
		var but: bool = g.actif() and g.but.distance_to(L[vise][1]) < 5.; var w := Voyage.carte(jeu.joueur.global_position); var t := "Effacer le trajet" if but else "%s, %s par la route" % [L[vise][0], Guide.dit(Monde.longueur(jeu.voyage.monde.chemin(w, L[vise][1])))]; _pied(t, Jeu.touche("utiliser") if Manette.active else "Clic", e, a)
		if not Reseau.seul() and jeu.rallye.e.is_empty(): _pied("Premier arrivé gagne : défier tout le monde", Jeu.touche("choix2"), e, a, "", 54. * e)
	else: _pied("Choisis où aller", Jeu.touche("carte"), e, a, "Replier")
func _defier(k: int) -> void:
	var l := lieux(); if k < 0 or k >= l.size() or Reseau.seul() or not jeu.rallye.e.is_empty(): return
	jeu.rallye.lancer(l[k][1], l[k][0]); fermer()
func _pied(t: String, k: String, e: float, a: float, autre := "", plus := 0.) -> void:
	var lt := Hud.large_touche(k, e); var x := autre if autre != "" else t; var l := lt + Hud.large(x, 28 * e) + 34 * e; var o := Vector2(size.x * .5 - l * .5, size.y - 58 * e - plus); var s := StyleBoxFlat.new(); s.bg_color = Color(.97, .92, .81, a); s.set_corner_radius_all(int(4 * e)); s.shadow_color = Color(0, 0, 0, .35 * a); s.shadow_size = int(8 * e); draw_style_box(s, Rect2(o + Vector2(lt * .5, 3 * e), Vector2(l - lt * .5, 42 * e))); draw_string(Platine.police("sansita-gras"), o + Vector2(lt + 14 * e, 33 * e), x, HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * e), Color(Hud.ENCRE, a)); hud._touche(self, o.round(), k, e, a)
func _entoure(q: Vector2, r: float, c: Color, g: int) -> void:   # un rond fait a la main, qui ne se referme pas tout a fait
	var t := PackedVector2Array(); for i in 27: var w := -1.9 + g + i * .255; var k := 1. + .10 * sin(w * 2. + g) + i * .006; t.append(q + Vector2(cos(w) * 1.12, sin(w) * .92) * r * k)
	draw_polyline(t, c, r * .15, true)
func _punaise(q: Vector2, n: String, c: Color, cap: float, e: float, a: float) -> void:   # une epingle a tete ronde ; la pointe dit ou l'on regarde
	var d := Vector2(sin(cap), cos(cap)); var o := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([q + d * 31. * e, q + d * 12. * e + o * 11. * e, q + d * 12. * e - o * 11. * e]), Color(c.darkened(.15), a)); draw_circle(q + Vector2(3, 5) * e, 14. * e, Color(0, 0, 0, .35 * a), true, -1., true); draw_circle(q, 14. * e, Color(c.darkened(.4), a), true, -1., true); draw_circle(q, 11.8 * e, Color(c, a), true, -1., true); draw_circle(q - Vector2(3.6, 4.2) * e, 3.6 * e, Color(1, 1, 1, .65 * a), true, -1., true)
	var f := Platine.police("sansita-gras"); var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * e)).x; draw_string_outline(f, q + Vector2(-w * .5, -26 * e), n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * e), int(9 * e), Color(.97, .93, .82, .92 * a)); draw_string(f, q + Vector2(-w * .5, -26 * e), n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * e), Color(c.darkened(.55), a))
