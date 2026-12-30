class_name Herbes extends Node3D
## L'herbe, les cereales et le sous-bois autour de soi : des carres de touffes poses la ou il en pousse (donnees/herbe.dat, fait par outils/semer.gd), serres tout pres, plus larges au-dela. Rien dans la maison, en ville, sur la mer ; et rien derriere soi, le moteur les ecarte.
const NAPPES := [[10., 1215, 19., 0., 1.], [20., 660, 60., 8., 1.42]]   # cote du carre, touffes, portee, trou du milieu, taille
var _mm: Array[MultiMesh] = []; var _ma: Array[ShaderMaterial] = []; var _la: Array[Dictionary] = [{}, {}]; var _libres: Array[Array] = [[], []]; var _c: Array[Vector2i] = [Vector2i(9999, 0), Vector2i(9999, 0)]; var _d: PackedByteArray
func _init() -> void:
	name = "Herbes"; var f := FileAccess.open_compressed("res://donnees/herbe.dat", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); _d = f.get_buffer(f.get_length()); var r := RandomNumberGenerator.new(); r.seed = 11
	for q: Array in NAPPES:
		var p := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var np := 3 if _mm.is_empty() else 2
		for k in np:
			var a := k * PI / np; var d := Vector3(cos(a), 0, sin(a)) * .5; var o := p.size(); p.append_array([-d, d, d + Vector3.UP, -d + Vector3.UP]); u.append_array([Vector2(.005, .995), Vector2(.995, .995), Vector2(.995, .005), Vector2(.005, .005)]); for i: int in [0, 1, 2, 0, 2, 3]: ix.append(o + i)
		var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = p; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = q[1]; var b := PackedFloat32Array(); var t: float = q[0]
		for i in int(q[1]): var a := r.randf() * TAU; b.append_array(PackedFloat32Array([cos(a), 0, sin(a), r.randf_range(-.498, .498) * t, 0, 1, 0, 0, -sin(a), 0, cos(a), r.randf_range(-.498, .498) * t]))
		mm.buffer = b; _mm.append(mm); _ma.append(Bois.matiere("herbe", {"herbes": Textures.lire("mat_h"), "relief": Textures.lire("relief"), "terre": Textures.lire("terres"), "cote": t, "portee": q[2], "trou": q[3], "taille": q[4]}))
func regler(q: int) -> void:
	for m in _mm: m.visible_instance_count = int(m.instance_count * [.3, .6, 1., 1.][q])
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var o := to_local(cam.global_position); for n in 2:
		var t: float = NAPPES[n][0]; var c := Vector2i(floori(o.x / t * 4.), floori(o.z / t * 4.)); if c == _c[n]: continue   # tous les quarts de carre
		_c[n] = c; _semer(n, Vector2(o.x, o.z))
func _semer(n: int, o: Vector2) -> void:
	var t: float = NAPPES[n][0]; var R: float = NAPPES[n][2] + t * .2; var k := ceili(R / t); var c := Vector2i(floori(o.x / t), floori(o.y / t)); var la := _la[n]; var veut := {}
	for x in range(-k - 1, k + 2): for z in range(-k - 1, k + 2):
		var q := c + Vector2i(x, z); var d := Vector2(maxf(absf((q.x + .5) * t - o.x) - t * .5, 0.), maxf(absf((q.y + .5) * t - o.y) - t * .5, 0.)); if d.length() < R: veut[q] = true
	for q: Vector2i in la.keys(): if not veut.has(q): (la[q] as Node3D).visible = false; _libres[n].append(la[q]); la.erase(q)
	for q: Vector2i in veut:
		if la.has(q): continue
		var h := _haut(q, int(t / 10.)); if h.x < -900.: continue
		var m: MultiMeshInstance3D = _libres[n].pop_back() if not _libres[n].is_empty() else _neuf(n); var qu := absi(hash(q)) % 4; m.basis = Basis(Vector3.UP, qu * PI / 2.); m.position = Vector3((q.x + .5) * t, h.x, (q.y + .5) * t); m.custom_aabb = AABB(Vector3(-t * .5 - .6, -.5, -t * .5 - .6), Vector3(t + 1.2, h.y - h.x + 2.4, t + 1.2)); m.visible = true; la[q] = m
func _neuf(n: int) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new(); m.multimesh = _mm[n]; m.material_override = _ma[n]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(m); return m
func _haut(q: Vector2i, k: int) -> Vector2:   # hauteurs du sol dans ce carre ; x = -1000 : rien n'y pousse
	var bas := 999.; var haut := -999.; var d := 0
	for x in k: for z in k:
		var i := q.x * k + x + 224; var j := q.y * k + z + 214; if i < 0 or j < 0 or i > 419 or j > 419: continue
		var p := (j * 420 + i) * 4; d = maxi(d, _d[p]); bas = minf(bas, _d[p + 1] * 600. / 255. - 100.); haut = maxf(haut, _d[p + 2] * 600. / 255. - 100.)
	return Vector2(bas, haut) if d > 12 else Vector2(-1000., 0.)
