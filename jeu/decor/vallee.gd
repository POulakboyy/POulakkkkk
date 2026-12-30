class_name Vallee
## Les arbres dessines par le calcul, partages par le jardin et la grande carte.
static func arbre(genre: int) -> ArrayMesh:   # hauteur 1 ; 0 : feuillu, 1 : conifere, 2 : buisson. UV2 : prise au vent, lumiere (le coeur est sombre)
	var r := RandomNumberGenerator.new(); r.seed = 11 + genre; var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var tuile: Vector2 = [Vector2(0, 0), Vector2(0, .5), Vector2(.5, 0)][genre]
	for i: int in [26, 22, 14][genre]:
		var u: float = i / float([25, 21, 13][genre]); var c: Vector3; var t: float; var nn: Vector3
		if genre == 1: var a: float = i * 2.4; var ray := .24 * (1. - u) + .02; c = Vector3(cos(a) * ray, .16 + u * .80, sin(a) * ray); t = .40 - u * .20; nn = Vector3(cos(a), .5, sin(a)).normalized()
		else: var ph := acos(1. - 1.75 * u); var a: float = i * 2.4; nn = Vector3(sin(ph) * cos(a), cos(ph), sin(ph) * sin(a)); c = Vector3(0, .62 if genre == 0 else .40, 0) + nn * Vector3(.27, .25, .27) * (1. if genre == 0 else 1.5); t = .42 if genre == 0 else .62
		var z := (nn + Vector3(r.randf_range(-.5, .5), r.randf_range(-.3, .3), r.randf_range(-.5, .5))).normalized(); var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x); var ro := r.randf_range(-.5, .5) if genre == 1 else r.randf() * TAU; var x2 := x * cos(ro) + y * sin(ro); var y2 := y * cos(ro) - x * sin(ro)
		for k in [0, 1, 2, 0, 2, 3]: var q: Vector2 = [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)][k]; s.set_normal((nn * .8 + (x2 * q.x + y2 * q.y) * .9).normalized()); s.set_uv(tuile + Vector2(q.x + .5, .5 - q.y) * .5); s.set_uv2(Vector2(c.y, clampf(.35 + .75 * nn.y * .5 + .35, .2, 1.))); s.add_vertex(c + (x2 * q.x + y2 * q.y) * t)
	if genre == 0:
		for k in 3:
			var a := k * PI / 3.; var d := Vector3(cos(a), 0, sin(a)) * .022
			for q: Array in [[-d, 0], [d, 0], [d * .6, .5], [-d, 0], [d * .6, .5], [-d * .6, .5]]: s.set_normal(Vector3(0, 0, 1)); s.set_uv(Vector2(.245, .24)); s.set_uv2(Vector2(0, .1)); s.add_vertex((q[0] as Vector3) + Vector3(0, float(q[1]), 0))
	return s.commit()
