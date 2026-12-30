class_name Chrono extends Node
## Prend la main sur les _process et _physics_process de tout le jeu pour chronometrer chacun, a chaque image. Essais seulement.
var _p: Array = []; var _f: Array = []; var t := {}; var actif := true
func _init(racine: Node) -> void:
	process_priority = -50; process_physics_priority = -50
	for n in racine.find_children("*", "", true, false) + [racine]:
		if n == self or n.get_script() == null: continue
		if n.is_processing(): n.set_process(false); _p.append(n)
		if n.is_physics_processing(): n.set_physics_process(false); _f.append(n)
	_f.sort_custom(func(a: Node, b: Node) -> bool: return a.process_physics_priority < b.process_physics_priority)
static func nom(n: Node) -> String: return (n.get_script() as Script).resource_path.get_file().get_basename()
func _note(c: String, d: float) -> void:
	if not t.has(c): t[c] = [0., 0., 0]
	t[c][0] += d; t[c][1] = maxf(t[c][1], d); t[c][2] += 1
func _process(dt: float) -> void: _tour(_p, "_process", dt, "")
func _physics_process(dt: float) -> void: _tour(_f, "_physics_process", dt, " (phys)")
func _tour(l: Array, m: String, dt: float, s: String) -> void:
	for n: Variant in l:
		if not is_instance_valid(n) or not n.is_inside_tree() or not n.can_process(): continue
		if m == "_physics_process" and n.is_physics_processing(): n.set_physics_process(false)
		var a := Time.get_ticks_usec(); n.call(m, dt); _note(nom(n) + s, (Time.get_ticks_usec() - a) / 1000.)
func dire(images: int, k := 16) -> void:
	var l := []; for c: String in t: l.append([t[c][0] / images, t[c][1], c])
	l.sort(); l.reverse(); var tot := 0.; for x: Array in l: tot += x[0]
	print("   scripts : %.2f ms par image" % tot)
	for x: Array in l.slice(0, k): print("   %6.2f ms   pire %6.2f   %s" % [x[0], x[1], x[2]])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1]); print("   pics : ", ", ".join(l.slice(0, 8).map(func(x: Array) -> String: return "%s %.1f" % [x[2], x[1]]))); t.clear()
