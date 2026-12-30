extends SceneTree
## Passe la route au peigne fin : la hauteur du sol sous les roues tous les 25 cm, et chaque marche plus haute que 6 cm. -s outils/sol.gd
func _init() -> void:
	var m := Monde.new(); root.add_child(m); await physics_frame; await physics_frame; var e := m.get_world_3d().direct_space_state; var faits := {}; var n := 0
	for k: String in m.infos.routes:
		var l: Array = m.infos.routes[k].p
		var pire := 0.; var ou := Vector3.ZERO; var nb := 0
		for c: float in [-2.2, -1.5, -.8, .8, 1.5, 2.2]:
			var y0 := INF
			for i in range(0, l.size() - 1):
				var a := Vector3(l[i][0], l[i][1], l[i][2]); var b := Vector3(l[i + 1][0], l[i + 1][1], l[i + 1][2]); var t := b - a; t.y = 0.; var d := t.length(); if d < .01: continue
				var co := (t / d).cross(Vector3.UP) * c; var s := 0.
				while s < d:
					var p := a.lerp(b, s / d) + co; s += .25; var h := e.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.2, 0), p - Vector3(0, 3., 0), 1)); n += 1
					if h.is_empty(): y0 = INF; continue
					var y: float = h.position.y; var pente := absf(b.y - a.y) / d * .25; if y0 != INF and absf(y - y0) > .07 + pente:
						nb += 1; var g := Vector3i((p / 4.).round()); if not faits.has(g): faits[g] = true; print("   %s marche %.2f a (%.1f, %.1f, %.1f) cote %.1f" % [k, y - y0, p.x, y, p.z, c])
						if absf(y - y0) > pire: pire = absf(y - y0); ou = p
					y0 = y
		print("%s : %d marches, la pire %.2f m %s" % [k, nb, pire, ou.snapped(Vector3.ONE)])
	print("points ", n); quit()
