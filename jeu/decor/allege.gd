class_name Allege
## Versions allegees des maillages (fabrique/alleger.py) : le moteur prend la plus legere dont l'ecart reste sous le pixel. Memes sommets, moins de triangles.
static var _lus := {}
static func lire(nom: String) -> Dictionary:
	if not _lus.has(nom):
		var c := "res://donnees/%s.lod" % nom; _lus[nom] = {"h": {}}
		if FileAccess.file_exists(c): var b := FileAccess.get_file_as_bytes(c); var t := b.decode_s32(0); _lus[nom] = {"h": JSON.parse_string(b.slice(4, 4 + t).get_string_from_utf8()), "b": b, "o": 4 + t}
	return _lus[nom]
static func oublier(nom: String) -> void: _lus.erase(nom)
static func niveaux(nom: String, cle: String) -> Dictionary:   # {erreur : indices}, tel que l'attend ArrayMesh
	var d := lire(nom); var r := {}
	for q: Array in d.h.get(cle, []): var o: int = d.o + int(q[1]); r[float(q[0])] = (d.b as PackedByteArray).slice(o, o + int(q[2]) * 4).to_int32_array()
	return r
