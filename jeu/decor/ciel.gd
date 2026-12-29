class_name Ciel extends Node
## L'heure du monde : une soiree qui tourne en boucle, la meme chez tous (horloge commune). Coucher de soleil, crepuscule, nuit, petit matin rose ; jamais le plein jour. Et la pluie, de temps en temps.
const TOUR := 2700000.; const PLUIE := 1500000.   # 45 minutes ; une averse possible toutes les 25 minutes
# instant (0..1), zenith, horizon, lueur, hauteur du soleil, nuit, lumiere du ciel, couvert
const HEURES := [[0., Vector3(.070, .115, .27), Vector3(.86, .47, .27), Vector3(2.4, 1.05, .34), .075, 0., Vector3(1.75, 1.60, 1.30), .42], [.16, Vector3(.036, .055, .165), Vector3(.60, .27, .22), Vector3(1.9, .62, .20), .012, .06, Vector3(1.22, 1.12, 1.12), .5], [.30, Vector3(.014, .024, .088), Vector3(.20, .125, .20), Vector3(.60, .20, .12), -.05, .45, Vector3(.70, .78, 1.0), .42],
	[.42, Vector3(.0042, .0080, .028), Vector3(.034, .043, .088), Vector3(.05, .03, .03), -.2, 1., Vector3(.40, .52, .78), .30], [.80, Vector3(.0042, .0080, .028), Vector3(.034, .043, .088), Vector3(.05, .03, .03), -.2, 1., Vector3(.40, .52, .78), .34], [.92, Vector3(.030, .045, .14), Vector3(.46, .26, .30), Vector3(1.3, .55, .38), .0, .25, Vector3(1.05, 1.0, 1.15), .5], [1., Vector3(.070, .115, .27), Vector3(.86, .47, .27), Vector3(2.4, 1.05, .34), .075, 0., Vector3(1.75, 1.60, 1.30), .42]]
var mat: ShaderMaterial; var force := -1.; var force_pluie := -1.; var heure := 0.; var pluie := 0.; var _t := 1e9; var _fil := -1.; var _fo := Vector3.UP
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
	z = gris.call(z, p * .8) * (1. - .2 * p); o = gris.call(o, p * .8) * (1. - .45 * p); c *= 1. - .85 * p; m = gris.call(m, p * .6) * (1. - .25 * p)
	g.global_shader_parameter_set("air_z", Vector4(z.x, z.y, z.z, 0)); g.global_shader_parameter_set("air_h", Vector4(o.x, o.y, o.z, 0)); g.global_shader_parameter_set("air_g", Vector4(c.x, c.y, c.z, 0)); g.global_shader_parameter_set("air_s", Vector4(-.985, float(l[4]), .17, n * (1. - p))); g.global_shader_parameter_set("air_a", Vector4(m.x, m.y, m.z, p))
	var u := clampf((heure - .30) / .62, 0., 1.) * PI; var lu := Vector3(.75 * cos(u) + .1, .12 + .62 * sin(u), -.55).normalized(); g.global_shader_parameter_set("air_l", Vector4(lu.x, lu.y, lu.z, 0)); if mat != null: mat.set_shader_parameter("couvert", lerpf(float(l[7]), 1.5, p))
	if n > .6 and p < .2 and _fil < 0. and int(h / 250.) % 90 == 0: var r := RandomNumberGenerator.new(); r.seed = int(h / 22500.); _fil = 0.; _fo = Vector3(r.randf_range(-.6, .8), r.randf_range(.45, .8), -r.randf_range(.3, 1.)).normalized()
