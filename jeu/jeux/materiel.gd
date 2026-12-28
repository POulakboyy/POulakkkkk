class_name Materiel
## Cartes, des, gobelets, jetons, seau : les objets des jeux, tournes ou assembles ici.
static var _c := {}
const JETONS := [[1000, "6a3f86"], [500, "1c1a1c"], [100, "1f6a44"], [50, "22508a"], [10, "a82a22"], [5, "c98a2c"], [1, "d9cdb4"]]
static func carte(k: int) -> ArrayMesh:   # k : 0 a 51, 52 le joker, -1 le dos des deux cotes
	if _c.has(k): return _c[k]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var w := .0315; var h := .044; var e := .00045; var r := .0035; var uv := func(n: int, x: float, z: float) -> Vector2:
		var q := 52 if n < 0 else 53 if n == 52 else n; return (Vector2(q % 8, q / 8) + Vector2(x / (2. * w) + .5, z / (2. * h) + .5) * .992 + Vector2.ONE * .004) / Vector2(8., 7.)
	var bord: Array[Vector2] = []; for c: Array in [[w - r, h - r, 0.], [-w + r, h - r, PI / 2], [-w + r, -h + r, PI], [w - r, -h + r, PI * 1.5]]: for i in 5: bord.append(Vector2(c[0] + cos(c[2] + i * PI / 8) * r, c[1] + sin(c[2] + i * PI / 8) * r))
	for face: int in [1, -1]:
		var o := 0 if face == 1 else bord.size() + 1; s.set_normal(Vector3(0, face, 0)); s.set_color(Color.WHITE); s.set_uv(uv.call(k if face == 1 else -1, 0., 0.)); s.add_vertex(Vector3(0, e * face, 0))
		for b in bord: s.set_normal(Vector3(0, face, 0)); s.set_uv(uv.call(k if face == 1 else -1, b.x * (1. if face == 1 else -1.), b.y)); s.add_vertex(Vector3(b.x, e * face, b.y))
		for i in bord.size(): var a := o + 1 + i; var b := o + 1 + (i + 1) % bord.size(); s.add_index(o); s.add_index(a if face == 1 else b); s.add_index(b if face == 1 else a)
	_c[k] = s.commit(); return _c[k]
static func mat_carte() -> ShaderMaterial: return Objets.matiere("vivant", {"motif_type": 3, "rug": .42, "chiffres": Textures.lire("cartes")})
static func de() -> ArrayMesh:   # cube aux aretes arrondies, points creuses par le shader
	if _c.has("de"): return _c["de"]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 7; var a := .0085; var r := .0024; var k := 0
	for f in 6:
		var b := Basis(Quaternion(Vector3.UP, [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN][f])) if f < 5 else Basis(Vector3.RIGHT, PI)
		for i in n: for j in n: var q := b * Vector3((i / (n - 1.) * 2. - 1.) * a, a, (j / (n - 1.) * 2. - 1.) * a); var c := q.clamp(Vector3.ONE * (r - a), Vector3.ONE * (a - r)); var d := (q - c).normalized(); s.set_normal(d); s.set_color(Color.WHITE); s.add_vertex(c + d * r)
		for i in n - 1: for j in n - 1: var o := k + i * n + j; s.add_index(o); s.add_index(o + n); s.add_index(o + 1); s.add_index(o + 1); s.add_index(o + n); s.add_index(o + n + 1)
		k += n * n
	_c["de"] = s.commit(); return _c["de"]
static func mat_de() -> ShaderMaterial: return Objets.matiere("vivant", {"motif_type": 4, "teinte": Color("efe4cc"), "rug": .16})
static func pose_de(v: int, tour: float) -> Basis:   # la face v vers le haut
	var b: Basis = {1: Basis(), 6: Basis(Vector3.RIGHT, PI), 2: Basis(Vector3.RIGHT, -PI / 2), 5: Basis(Vector3.RIGHT, PI / 2), 3: Basis(Vector3.BACK, PI / 2), 4: Basis(Vector3.BACK, -PI / 2)}[clampi(v, 1, 6)]; return Basis(Vector3.UP, tour) * b
static func gobelet() -> Node3D:   # pose a l'envers, l'ouverture en bas a l'origine
	var n := Node3D.new(); n.add_child(Objets.piece(Objets.tourner(Objets.V([[.0385, .004], [.0400, 0], [.0415, .003], [.0405, .012], [.0360, .078], [.0340, .086], [.0300, .0885], [0, .0890]]), 32), Objets.matiere("vivant", {"teinte": Color("5a2c1c"), "rug": .5}))); n.add_child(Objets.piece(Objets.tourner(Objets.V([[.0418, .006], [.0424, .009], [.0416, .012]]), 32), Objets.matiere("vivant", {"teinte": Color("c8a03c"), "rug": .3, "metal": 1.}))); n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, .083], [.031, .083], [.0385, .003]]), 24), Objets.matiere("vivant", {"teinte": Color("7a2330"), "rug": .95}))); return n
static func jeton() -> ArrayMesh: return Objets.tourner(Objets.V([[0, 0], [.0190, 0], [.0205, .0010], [.0205, .0010], [.0205, .0034], [.0205, .0034], [.0190, .0044], [.0168, .0044], [.0162, .0040], [0, .0040]]), 24)
static func mat_jeton() -> ShaderMaterial: return Objets.matiere("vivant", {"motif_type": 5, "rug": .38})
static func bouton_donneur() -> Node3D: return Objets.piece(Objets.tourner(Objets.V([[0, 0], [.0270, 0], [.0285, .0015], [.0285, .0055], [.0270, .0070], [0, .0074]]), 32), Objets.matiere("vivant", {"teinte": Color("f0e6cc"), "rug": .2}))
static func seau() -> Node3D:   # fer blanc, anse, chainette
	var n := Node3D.new(); var z := Objets.matiere("vivant", {"teinte": Color("9aa3a6"), "rug": .34, "metal": .9}); n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, 0], [.095, 0], [.098, .004], [.108, .06], [.1085, .065], [.1105, .068], [.1095, .072], [.135, .20], [.139, .206], [.139, .212], [.134, .214], [.131, .206], [.094, .008], [0, .008]]), 36), z)); n.add_child(Objets.piece(Objets.tourner(Objets.V([[0, .17], [.126, .17]]), 30), Objets.matiere("vivant", {"teinte": Color("5fa8b8"), "rug": .05})))
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var t := TorusMesh.new(); t.inner_radius = .130; t.outer_radius = .136; t.rings = 32; t.ring_segments = 6; var a := Objets.piece(t, z); a.position.y = .205; a.rotation.x = PI / 2; a.scale = Vector3(1, 1, 1); n.add_child(a); return n
