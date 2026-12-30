class_name Ciel extends Node
## L'heure du monde : une soiree qui tourne en boucle, la meme chez tous (horloge commune). Coucher de soleil, crepuscule, nuit, petit matin rose ; jamais midi. Et la pluie, de temps en temps.
const TOUR := 2700000.; const PLUIE := 1500000.   # 45 minutes ; une averse possible toutes les 25 minutes
# instant (0..1), zenith, horizon, lueur, hauteur du soleil, nuit, lumiere du ciel, couvert, soleil, lampes allumees. Tout commence en fin d'apres-midi.
const HEURES := [[0., Vector3(.105, .205, .47), Vector3(.52, .60, .70), Vector3(1.4, 1.16, .84), .52, 0., Vector3(1.42, 1.60, 1.12), .40, Vector3(1.62, 1.42, 1.10), 0.], [.13, Vector3(.090, .165, .39), Vector3(.66, .58, .50), Vector3(1.8, 1.20, .64), .27, 0., Vector3(1.32, 1.42, 1.06), .42, Vector3(1.80, 1.36, .86), .15], [.23, Vector3(.066, .108, .26), Vector3(.80, .48, .29), Vector3(2.4, 1.10, .38), .085, 0., Vector3(.95, .98, .80), .44, Vector3(1.60, .90, .38), .75],
	[.29, Vector3(.036, .055, .165), Vector3(.60, .27, .22), Vector3(1.9, .62, .20), .006, .06, Vector3(.90, .90, .92), .5, Vector3(.30, .10, .03), 1.], [.38, Vector3(.014, .024, .088), Vector3(.20, .125, .20), Vector3(.60, .20, .12), -.05, .45, Vector3(.60, .70, .92), .42, Vector3.ZERO, 1.], [.48, Vector3(.0042, .0080, .028), Vector3(.034, .043, .088), Vector3(.05, .03, .03), -.2, 1., Vector3(.40, .52, .78), .30, Vector3.ZERO, 1.], [.80, Vector3(.0042, .0080, .028), Vector3(.034, .043, .088), Vector3(.05, .03, .03), -.2, 1., Vector3(.40, .52, .78), .34, Vector3.ZERO, 1.],
	[.88, Vector3(.030, .045, .14), Vector3(.46, .26, .30), Vector3(1.3, .55, .38), .0, .25, Vector3(.85, .86, .98), .5, Vector3(.1, .05, .02), 1.], [.94, Vector3(.076, .130, .30), Vector3(.70, .54, .46), Vector3(1.9, 1.10, .60), .14, 0., Vector3(.98, 1.06, .84), .45, Vector3(1.6, 1.10, .62), .4], [1., Vector3(.105, .205, .47), Vector3(.52, .60, .70), Vector3(1.4, 1.16, .84), .52, 0., Vector3(1.42, 1.60, 1.12), .40, Vector3(1.62, 1.42, 1.10), 0.]]
var mat: ShaderMaterial; var env: Environment; var force := -1.; var force_pluie := -1.; var heure := 0.; var pluie := 0.; var _t := 1e9; var _fil := -1.; var _fo := Vector3.UP
func _init() -> void: name = "Ciel"
static func a(u: float) -> Array:
	for i in HEURES.size() - 1:
		var p: Array = HEURES[i]; var q: Array = HEURES[i + 1]; if u > float(q[0]) and i < HEURES.size() - 2: continue
		var w := smoothstep(float(p[0]), float(q[0]), u); var l := []; for k in p.size(): l.append(lerp(p[k], q[k], w))
		return l
	return HEURES[0]
func averse(h: float) -> float:   # 0 ou une montee, un plateau, une fin ; tiree au sort pour chaque tranche, identique partout
	if force_pluie >= 0.: return force_pluie
	var n := floorf(h / PLUIE); if fposmod(sin(n * 91.7 + 4.) * 43758.5, 1.) > .45: return 0.
	var u := fposmod(h, PLUIE) / PLUIE; return smoothstep(.50, .56, u) * smoothstep(.86, .78, u)
func _process(dt: float) -> void:
	if _fil >= 0.: _fil += dt / .9; mat.set_shader_parameter("filante", Vector4(_fo.x, _fo.y, _fo.z, _fil)); if _fil > 1.: _fil = -1.; mat.set_shader_parameter("filante", Vector4.ZERO)
	_t += dt; if _t < .25: return
	_t = 0.; var h := float(Reseau.horloge()); heure = force if force >= 0. else fposmod(h / TOUR, 1.); pluie = averse(h); var l := a(heure); var g := RenderingServer; var z: Vector3 = l[1]; var o: Vector3 = l[2]; var c: Vector3 = l[3]; var m: Vector3 = l[6]; var n: float = l[5]; var p := pluie
	var gris := func(v: Vector3, f: float) -> Vector3: var i := v.dot(Vector3(.3, .5, .2)); return v.lerp(Vector3(.8, .92, 1.1) * i, f)
	z = gris.call(z, p * .8) * (1. - .2 * p); o = gris.call(o, p * .8) * (1. - .45 * p); c *= 1. - .85 * p; var so: Vector3 = l[8] * (1. - .93 * p); g.global_shader_parameter_set("air_c", Vector4(so.x, so.y, so.z, maxf(float(l[9]), p * .8))); m = gris.call(m, p * .6) * (1. - .25 * p)
	g.global_shader_parameter_set("air_z", Vector4(z.x, z.y, z.z, 0)); g.global_shader_parameter_set("air_h", Vector4(o.x, o.y, o.z, 0)); g.global_shader_parameter_set("air_g", Vector4(c.x, c.y, c.z, 0)); g.global_shader_parameter_set("air_s", Vector4(-.985, float(l[4]), .17, n * (1. - p))); g.global_shader_parameter_set("air_a", Vector4(m.x, m.y, m.z, p))
	# au bord des feuilles, quelques pixels ne recoivent aucune couleur (profondeur ecrite, couleur refusee) : le fond a donc la couleur du ciel, et ces trous ne se voient plus
	var cam := get_viewport().get_camera_3d(); var q := cam.global_position if cam != null else Vector3.ZERO; var f := (o * .72 + z) * .5 * 1.5; 
	if env != null: env.background_color = (Color(.10, .075, .06) if absf(q.x) < 8. and absf(q.z) < 5. and q.y > -.2 and q.y < 3.4 else Color(f.x / (f.x + .28), f.y / (f.y + .28), f.z / (f.z + .28))) * Color(.25, .25, .25)   # le moteur multiplie le fond par 4 quand le halo est actif
	var u := clampf((heure - .38) / .50, 0., 1.) * PI; var lu := Vector3(.75 * cos(u) + .1, .12 + .62 * sin(u), -.55).normalized(); g.global_shader_parameter_set("air_l", Vector4(lu.x, lu.y, lu.z, 0)); if mat != null: mat.set_shader_parameter("couvert", lerpf(float(l[7]), 1.5, p))
	if n > .6 and p < .2 and _fil < 0. and int(h / 250.) % 90 == 0: var r := RandomNumberGenerator.new(); r.seed = int(h / 22500.); _fil = 0.; _fo = Vector3(r.randf_range(-.6, .8), r.randf_range(.45, .8), -r.randf_range(.3, 1.)).normalized()
