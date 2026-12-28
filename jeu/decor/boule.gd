class_name Boule extends Node3D
## Boule a facettes au milieu du salon : elle s'allume avec la station Fiesta du juke-box, tourne, et la lumiere suit la musique.
const OU := Vector3(0., 2.72, .1)
var jeu: Jeu; var force := 0.; var _a := 0.; var _coup := 0.; var _sph: Node3D; var _teinte := 0.; var _mes := 0
func _init(j: Jeu) -> void:
	jeu = j; name = "Boule"; position = OU; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _sph = Node3D.new(); add_child(_sph)
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var R := .17; var n := 13
	for y in n:   # de vraies petites glaces plates, chacune un rien de travers
		var a0 := PI * y / n - PI / 2; var a1 := PI * (y + 1) / n - PI / 2; var nb := maxi(int(26. * cos((a0 + a1) * .5)), 4)
		for x in nb:
			var c := Color(1, 1, 1); var j0 := TAU * (x + .06) / nb; var j1 := TAU * (x + .94) / nb; var b0 := lerpf(a0, a1, .06); var b1 := lerpf(a0, a1, .94); var q: Array[Vector3] = []
			for w: Vector2 in [Vector2(j0, b0), Vector2(j1, b0), Vector2(j1, b1), Vector2(j0, b1)]: q.append(Vector3(cos(w.x) * cos(w.y), sin(w.y), sin(w.x) * cos(w.y)) * R)
			var g := ((q[0] + q[2]) * .5).normalized() + Vector3(randf() - .5, randf() - .5, randf() - .5) * .10
			for i: int in [0, 2, 1, 0, 3, 2]: s.set_color(c); s.set_normal(g.normalized()); s.add_vertex(q[i])
	_sph.add_child(Objets.piece(s.commit(), Objets.matiere("vivant", {"teinte": Color("dfe6ee"), "rug": .06, "metal": 1.}))); var f := SphereMesh.new(); f.radius = R * .985; f.height = R * 1.97; f.radial_segments = 26; f.rings = 14; _sph.add_child(Objets.piece(f, Objets.matiere("vivant", {"teinte": Color("1a1a1e"), "rug": .7})))
	for d: Array in [[.006, .60, .47, "b8bcc4"], [.03, .05, .185, "c9a04a"]]: var c := CylinderMesh.new(); c.top_radius = d[0]; c.bottom_radius = d[0]; c.height = d[1]; c.radial_segments = 12; var p := Objets.piece(c, Objets.matiere("vivant", {"teinte": Color(str(d[3])), "rug": .3, "metal": 1.})); p.position.y = d[2]; add_child(p)
func allumee() -> bool: return jeu.radios.size() > 0 and jeu.radios[0].e.st == "Fiesta"
func _process(dt: float) -> void:
	force = move_toward(force, 1. if allumee() else 0., dt * .8); _a += dt * .035 * (.4 + force); _sph.rotation.y = -_a * TAU; var m := floori(Perso.mesure)
	if m != _mes: _mes = m; _coup = 1.; if posmod(m, 8) == 0: _teinte += 1.
	_coup = maxf(_coup - dt * 3.2, 0.); var calme: bool = Reglages.d.get("eclats", 1) == 0   # reglage : lumiere sans battements, pour les yeux sensibles
	RenderingServer.global_shader_parameter_set("fete", Vector4(OU.x, OU.y, OU.z, smoothstep(0., 1., force))); RenderingServer.global_shader_parameter_set("fete_b", Vector4(_a, .35 if calme else _coup * _coup, _teinte, .42))
