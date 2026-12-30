class_name ModelePerso
## Lit un personnage fabrique (perso .bin) et assemble le corps et la fourrure pour une tenue donnee.
const FOURRURE := ["tete", "mains", "leves", "avantbras", "mollets", "queue", "m_guidon"]
static var _lus := {}; const ECARTS := [.0012, .004, .011]
var infos: Dictionary; var _b: PackedByteArray; var _o: int; var _mailles := {}; var _nom := ""

static func lire(espece: String) -> ModelePerso:
	if not _lus.has(espece):
		var m := ModelePerso.new(); m._b = FileAccess.get_file_as_bytes("res://donnees/%s.bin" % espece); var n := m._b.decode_s32(0)
		m.infos = JSON.parse_string(m._b.slice(4, 4 + n).get_string_from_utf8()); m._o = 4 + n; m._nom = espece; _lus[espece] = m
	return _lus[espece]

func corps(pieces: Array) -> ArrayMesh: return _assembler(pieces.filter(func(p: String) -> bool: return infos.pieces.has(p)), [0.0])

func poils(pieces: Array, couches: int) -> ArrayMesh:
	var h: Array[float] = []
	for i in couches: h.append((i + 1.0) / (couches + .5))
	var l := []
	for p: String in FOURRURE:
		if p in pieces and infos.pieces.has("f_" + p): l.append("f_" + p)
	return _assembler(l, h)

func _sous_ourlet(t: PackedInt32Array, v: PackedVector3Array, base: int) -> PackedInt32Array:   # la tige cachee dans le jean n'existe pas : elle ne peut plus le traverser
	var d: Array = infos.pieces.b_jean; var o := _o + int(d[0]); var j := _b.slice(o, o + int(d[1]) * 12).to_vector3_array(); var bas := 9.; var r := PackedInt32Array()
	for q in j: bas = minf(bas, q.y)
	bas += .070
	for i in range(0, t.size(), 3):
		if minf(v[base + t[i]].y, minf(v[base + t[i + 1]].y, v[base + t[i + 2]].y)) < bas: r.append(t[i]); r.append(t[i + 1]); r.append(t[i + 2])
	return r

func _assembler(pieces: Array, hauteurs: Array) -> ArrayMesh:
	var cle := str(pieces) + str(hauteurs.size())
	if _mailles.has(cle): return _mailles[cle]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedFloat32Array(); var s := PackedFloat32Array(); var os := PackedInt32Array(); var pd := PackedFloat32Array(); var ix := PackedInt32Array(); var lo: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for h: float in hauteurs:
		for p: String in pieces:
			var d: Array = infos.pieces[p]; var o := _o + int(d[0]); var nv := int(d[1]); var base := v.size()
			v.append_array(_b.slice(o, o + nv * 12).to_vector3_array()); o += nv * 12; n.append_array(_b.slice(o, o + nv * 12).to_vector3_array()); o += nv * 12
			var q := _b.slice(o, o + nv * 16).to_float32_array(); o += nv * 16
			if h > 0.0:
				for i in nv: q[i * 4 + 3] = floorf(q[i * 4 + 3] * 1e4) + minf(h, .99)
			c.append_array(q); s.append_array(_b.slice(o, o + nv * 4).to_float32_array()); o += nv * 4; os.append_array(_b.slice(o, o + nv * 16).to_int32_array()); o += nv * 16; pd.append_array(_b.slice(o, o + nv * 16).to_float32_array()); o += nv * 16
			var t := _b.slice(o, o + int(d[2]) * 4).to_int32_array()
			if p == "chaussures" and "b_jean" in pieces: t = _sous_ourlet(t, v, base)
			for i in t.size(): t[i] += base
			ix.append_array(t); var nv_ := Allege.niveaux(_nom, p); var u := t
			for k in 3:
				if nv_.has(ECARTS[k]):
					u = nv_[ECARTS[k]]
					for i in u.size(): u[i] += base
					if p == "chaussures" and "b_jean" in pieces: u = _sous_ourlet(u, v, 0)
				lo[k].append_array(u)
	var m := ArrayMesh.new(); _mailles[cle] = m
	if v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_CUSTOM0] = c; a[Mesh.ARRAY_CUSTOM1] = s; a[Mesh.ARRAY_BONES] = os; a[Mesh.ARRAY_WEIGHTS] = pd; a[Mesh.ARRAY_INDEX] = ix
	var loin := {}; var der := ix.size()
	for k in 3: if lo[k].size() < der and not lo[k].is_empty(): loin[ECARTS[k]] = lo[k]; der = lo[k].size()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], loin, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT); return m
