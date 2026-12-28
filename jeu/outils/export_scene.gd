class_name ExportScene
## Ecrit les personnages dans leur pose exacte et leurs objets, pour les rendre ensuite en lancer de rayons (ecrans de chargement).
static func ecrire(j: Jeu, chemin: String, cam: Array) -> void:
	var f := FileAccess.open(chemin, FileAccess.WRITE); var infos := {"cam": cam, "persos": [], "objets": []}; var blocs: Array[PackedByteArray] = []; var o := [0]
	var poser := func(b: PackedByteArray) -> int: blocs.append(b); o[0] += b.size(); return o[0] - b.size()
	for g in j.gens:
		if g.has_meta("cache"): continue
		var p := g.p; var d := {"espece": p.espece, "couleurs": p.couleurs, "ech": p.ech, "imprime": p.mc.get_shader_parameter("imprime"), "mailles": []}; var tr := p.global_transform * p.sk.transform
		for m: ArrayMesh in [p.corps.mesh, p.modele.poils(p.get_meta("pieces"), 1)]:
			if m.get_surface_count() == 0: continue
			var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]; var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var T: Array[Transform3D] = []
			for i in p.R.size(): T.append(tr * Transform3D(Basis(p.Q[i]), p.P[i]) * Transform3D(Basis(), -p.R[i]))
			for i in v.size():
				var q := Vector3.ZERO; var w := Vector3.ZERO
				for k in 4:
					var pd := bw[i * 4 + k]
					if pd > 0.: q += T[bi[i * 4 + k]] * v[i] * pd; w += T[bi[i * 4 + k]].basis * n[i] * pd
				v[i] = q; n[i] = w.normalized()
			d.mailles.append({"n": v.size(), "t": a[Mesh.ARRAY_INDEX].size() / 3, "v": poser.call(v.to_byte_array()), "no": poser.call(n.to_byte_array()), "c": poser.call((a[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).to_byte_array()), "s": poser.call((a[Mesh.ARRAY_CUSTOM1] as PackedFloat32Array).to_byte_array()), "i": poser.call((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())})
		infos.persos.append(d)
	var objets: Array[Node] = []
	if j.queue.visible: objets.append_array(j.queue.find_children("*", "MeshInstance3D", true, false))
	for b in j.ballons: objets.append_array(b.find_children("*", "MeshInstance3D", true, false))
	for g in j.gens:
		if not g.has_meta("cache"): for a in g.p.sk.find_children("*", "BoneAttachment3D", false, false): objets.append_array(a.find_children("*", "MeshInstance3D", true, false))
	for x: MeshInstance3D in objets:
		var m := x.material_override as ShaderMaterial; var r := {}; for k: String in ["teinte", "rug", "metal", "emission", "motif_type"]: var w: Variant = m.get_shader_parameter(k); if w != null: r[k] = [w.r, w.g, w.b] if w is Color else [w.x, w.y, w.z] if w is Vector4 else w
		r["verre"] = m.shader.resource_path.ends_with("verre.gdshader"); _maille(infos, poser, x.mesh, x.global_transform, r)
	var bm := (j.billard.mm.mesh as Mesh)
	for i in 16: if j.billard.dedans[i]: _maille(infos, poser, bm, j.billard.global_transform * j.billard.mm.get_instance_transform(i), {"bille": i, "teinte": [j.billard.mm.get_instance_color(i).r, j.billard.mm.get_instance_color(i).g, j.billard.mm.get_instance_color(i).b], "rug": .06})
	var t := JSON.stringify(infos).to_utf8_buffer(); f.store_32(t.size()); f.store_buffer(t)
	for b in blocs: f.store_buffer(b)
	f.close()
static func _maille(infos: Dictionary, poser: Callable, m: Mesh, tr: Transform3D, r: Dictionary) -> void:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var l := v.duplicate(); var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size(): v[i] = tr * v[i]; n[i] = (tr.basis * n[i]).normalized()
	r.merge({"n": v.size(), "t": a[Mesh.ARRAY_INDEX].size() / 3, "v": poser.call(v.to_byte_array()), "no": poser.call(n.to_byte_array()), "l": poser.call(l.to_byte_array()), "i": poser.call((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())}); infos.objets.append(r)
