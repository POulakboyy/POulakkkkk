class_name Manette
## Toutes les manettes : les boutons sont lus par leur place, les signes affiches suivent la marque (ou un losange neutre qui montre la place du bouton).
static var active := false; static var marque := "neutre"; static var qui := 0
const B := {"sauter": JOY_BUTTON_A, "utiliser": JOY_BUTTON_X, "choix1": JOY_BUTTON_X, "choix2": JOY_BUTTON_B, "accroupir": JOY_BUTTON_B, "choix3": JOY_BUTTON_Y, "fumer": JOY_BUTTON_Y, "roue": JOY_BUTTON_LEFT_SHOULDER, "gifler": JOY_BUTTON_RIGHT_SHOULDER, "courir": JOY_BUTTON_LEFT_STICK, "epaule": JOY_BUTTON_RIGHT_STICK, "tomber": JOY_BUTTON_DPAD_DOWN, "danser": JOY_BUTTON_DPAD_UP, "cigare": JOY_BUTTON_DPAD_LEFT, "ranger": JOY_BUTTON_DPAD_RIGHT, "carte": JOY_BUTTON_BACK, "n1": JOY_BUTTON_DPAD_LEFT, "n2": JOY_BUTTON_DPAD_UP, "n3": JOY_BUTTON_DPAD_RIGHT, "n4": JOY_BUTTON_LEFT_STICK, "n5": JOY_BUTTON_RIGHT_STICK, "tricher": JOY_BUTTON_RIGHT_SHOULDER, "parler": JOY_BUTTON_MISC1, "aide": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START}
const AXES := {"gauche": [JOY_AXIS_LEFT_X, -1.], "droite": [JOY_AXIS_LEFT_X, 1.], "avancer": [JOY_AXIS_LEFT_Y, -1.], "reculer": [JOY_AXIS_LEFT_Y, 1.], "vue_gauche": [JOY_AXIS_RIGHT_X, -1.], "vue_droite": [JOY_AXIS_RIGHT_X, 1.], "vue_haut": [JOY_AXIS_RIGHT_Y, -1.], "vue_bas": [JOY_AXIS_RIGHT_Y, 1.], "agir": [JOY_AXIS_TRIGGER_RIGHT, 1.], "pousser": [JOY_AXIS_TRIGGER_LEFT, 1.]}
const MARQUES := ["auto", "xbox", "playstation", "nintendo", "neutre"]
static func brancher() -> void:
	for n in InputMap.get_actions():
		var b := bouton(n); if b < 0 and not AXES.has(n) or str(n).begins_with("ui_"): continue
		if b >= 0 and b < 100: var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.device = -1; InputMap.action_add_event(n, e)
		else: var e := InputEventJoypadMotion.new(); e.axis = (b - 100 if b >= 100 else AXES[n][0]) as JoyAxis; e.axis_value = 1. if b >= 100 else AXES[n][1]; e.device = -1; InputMap.action_add_event(n, e)
static func echanger(n: String, b: int) -> void:   # les deux boutons echangent tout ce qu'ils font : jamais deux choses incompatibles au meme endroit
	var a := bouton(n); if a == b: return
	if a < 0: Reglages.d.boutons[n] = b; return
	for x: String in B.keys() + ["agir", "pousser"]:
		var k := bouton(x); if k == a: Reglages.d.boutons[x] = b
		elif k == b: Reglages.d.boutons[x] = a
static func reconnaitre(nom: String) -> String:
	var n := nom.to_lower()
	for x: Array in [["playstation", ["ps3", "ps4", "ps5", "dualshock", "dualsense", "playstation", "sony"]], ["nintendo", ["nintendo", "switch", "joy-con", "joycon", "pro controller", "wii"]], ["xbox", ["xbox", "x-box", "xinput", "microsoft", "steam", "8bitdo", "logitech", "gamesir", "razer"]]]:
		for m: String in x[1]: if n.contains(m): return x[0]
	return "neutre"
static func vu(e: InputEvent) -> void:   # le dernier appareil touche decide des signes affiches
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > .5:
		active = true; if qui != e.device or marque == "neutre": qui = e.device; marque = reconnaitre(Input.get_joy_name(qui))
	elif e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventMouseMotion and e.relative.length() > 6.: active = false
static func signes() -> String: return MARQUES[Reglages.d.signes] if Reglages.d.signes > 0 else marque
static func bouton(n: String) -> int: return int(Reglages.d.boutons.get(n, B.get(n, 100 + int(AXES[n][0]) if n in ["agir", "pousser"] else -1)))   # 100 et plus : une gachette
static func signe(n: String) -> String:   # "@b0" un bouton, "@a5" une gachette, "@s0v" un stick
	if bouton(n) >= 100: return "@a%d" % (bouton(n) - 100)
	if AXES.has(n) and not Reglages.d.boutons.has(n): var a: int = AXES[n][0]; return "@a%d" % a if a >= 4 else "@s%d%s" % [a / 2, "h" if a % 2 == 0 else "v"]
	return "@b%d" % bouton(n) if bouton(n) >= 0 else "?"
static func mot(s: String) -> String:   # le meme signe, en toutes lettres
	var m := signes(); var i := int(s.substr(2)) if s.length() > 2 else 0
	if s.begins_with("@s"): return "stick gauche" if s[2] == "0" else "stick droit"
	if s.begins_with("@a"): return ({"playstation": ["L2", "R2"], "nintendo": ["ZL", "ZR"], "xbox": ["LT", "RT"]}.get(m, ["gâchette gauche", "gâchette droite"]) as Array)[i - 4]
	if not s.begins_with("@b"): return s
	if i < 4: return ({"playstation": ["Croix", "Rond", "Carré", "Triangle"], "nintendo": ["B", "A", "Y", "X"], "xbox": ["A", "B", "X", "Y"]}.get(m, ["bouton du bas", "bouton de droite", "bouton de gauche", "bouton du haut"]) as Array)[i]
	return {4: {"playstation": "Create", "nintendo": "−"}.get(m, "Affichage"), 5: "Accueil", 6: {"playstation": "Options", "nintendo": "+"}.get(m, "Menu"), 7: "L3", 8: "R3", 9: {"playstation": "L1", "nintendo": "L"}.get(m, "LB"), 10: {"playstation": "R1", "nintendo": "R"}.get(m, "RB"), 11: "croix haut", 12: "croix bas", 13: "croix gauche", 14: "croix droite", 15: "micro"}.get(i, "bouton %d" % i)
static func vibre(doux: float, fort: float, t := .16) -> void: if active and Reglages.d.vibre: Input.start_joy_vibration(qui, clampf(doux, 0., 1.), clampf(fort, 0., 1.), t)
static func courbe(v: Vector2) -> Vector2: return v * v.length()   # douce au centre, vive au bord

static func dessiner(c: Control, q: Vector2, s: String, e: float, a: float) -> float:   # le signe, haut de 46 comme une touche ; rend sa largeur
	var h := 46. * e; var m := signes(); var i := int(s.substr(2)); var noir := Color(.13, .09, .08, a); var creme := Color(.97, .93, .84, a); var o := q + Vector2(h, h) * .5; var f := Platine.police("sansita-gras")
	if s.begins_with("@b") and i < 4 or s.begins_with("@b") and i in [11, 12, 13, 14] or s.begins_with("@s"):
		c.draw_circle(o + Vector2(0, 3 * e), h * .5, Color(0, 0, 0, .35 * a), true, -1., true); c.draw_circle(o, h * .5, noir, true, -1., true); c.draw_circle(o, h * .47, Color(.93, .86, .70, .5 * a), false, 1.6 * e, true)
		if s.begins_with("@s"):
			c.draw_circle(o, h * .22, creme, true, -1., true)
			for d: float in [-1., 1.]: var v := Vector2(d, 0) if s[3] == "h" else Vector2(0, d); var t := v.orthogonal(); c.draw_colored_polygon(PackedVector2Array([o + v * h * .42, o + v * h * .30 + t * h * .09, o + v * h * .30 - t * h * .09]), creme)
			return h
		if i >= 11:   # la croix, avec la branche a presser
			var dir: Vector2 = [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)][i - 11]; var g := Color(.97, .93, .84, .36 * a); var l := h * .31; var w := h * .10
			c.draw_rect(Rect2(o - Vector2(l, w), Vector2(l, w) * 2), g); c.draw_rect(Rect2(o - Vector2(w, l), Vector2(w, l - w)), g); c.draw_rect(Rect2(o + Vector2(-w, w), Vector2(w * 2, l - w)), g); var p := dir * (l + w) * .5; var t := Vector2(l - w, w * 2) if dir.y == 0 else Vector2(w * 2, l - w); c.draw_rect(Rect2(o + p - t * .5, t), creme); return h
		var r := h * .22
		match m:
			"playstation":
				var k: Color = [Color("8fb4e8"), Color("ef7d74"), Color("e79ac4"), Color("7fd0b0")][i]; k.a = a
				if i == 0: c.draw_line(o + Vector2(-r, -r) * .8, o + Vector2(r, r) * .8, k, 3.4 * e, true); c.draw_line(o + Vector2(r, -r) * .8, o + Vector2(-r, r) * .8, k, 3.4 * e, true)
				elif i == 1: c.draw_circle(o, r, k, false, 3.2 * e, true)
				elif i == 2: c.draw_rect(Rect2(o - Vector2(r, r) * .86, Vector2(r, r) * 1.72), k, false, 3.2 * e)
				else: c.draw_polyline(PackedVector2Array([o + Vector2(0, -r * 1.05), o + Vector2(r * 1.02, r * .72), o + Vector2(-r * 1.02, r * .72), o + Vector2(0, -r * 1.05)]), k, 3.2 * e, true)
			"neutre":
				for n in 4: var d: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)][n]; c.draw_circle(o + d * h * .24, h * (.115 if n == i else .075), creme if n == i else Color(.97, .93, .84, .34 * a), true, -1., true)
			_:
				var t: String = (["B", "A", "Y", "X"] if m == "nintendo" else ["A", "B", "X", "Y"])[i]; var k: Color = creme if m == "nintendo" else [Color("9ccc6a"), Color("ee7466"), Color("7fb2ea"), Color("f1c65a")][i]; k.a = a; c.draw_string(f, q + Vector2(0, h * .69), t, HORIZONTAL_ALIGNMENT_CENTER, h, int(29 * e), k)
		return h
	var t := mot(s).capitalize() if i in [4, 5, 6, 15] and s[1] == "b" else mot(s); if m == "neutre" and s.begins_with("@a"): t = ["LT", "RT"][i - 4]
	var l := large(s, e); var sb := StyleBoxFlat.new(); sb.anti_aliasing_size = 1.; sb.bg_color = noir; sb.border_color = Color(.93, .86, .70, .5 * a); sb.set_border_width_all(maxi(int(1.6 * e), 1)); sb.shadow_color = Color(0, 0, 0, .35 * a); sb.shadow_size = int(4 * e); var haut := s.begins_with("@a"); sb.set_corner_radius_all(int(9 * e)); sb.corner_radius_top_left = int((22 if haut or i == 9 else 9) * e); sb.corner_radius_top_right = int((22 if haut or i == 10 else 9) * e)
	c.draw_style_box(sb, Rect2(q + Vector2(0, 3 * e), Vector2(l, h - 6 * e))); c.draw_string(f, q + Vector2(0, h * .67), t, HORIZONTAL_ALIGNMENT_CENTER, l, int(23 * e), creme); return l
static func large(s: String, e: float) -> float:
	var i := int(s.substr(2)); if s.begins_with("@s") or s.begins_with("@b") and (i < 4 or i in [11, 12, 13, 14]): return 46. * e
	var t := mot(s) if not (signes() == "neutre" and s.begins_with("@a")) else "LT"; return maxf(Platine.police("sansita-gras").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(23 * e)).x + 26 * e, 58 * e)
