extends SceneTree
## Transforme les images brutes de la fabrique en textures compressees pour la carte graphique (fichiers .dat, relus par Textures).
## godot --headless --path jeu -s outils/compresser.gd -- <dossier source> <motif>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(a[0]):
		if f.contains(a[1]) and f.get_extension() in ["rgba", "rgbah", "r8"]: _un(a[0], f)
	quit()

func _un(src: String, f: String) -> void:
	var p := f.get_basename().split("_"); var d := FileAccess.get_file_as_bytes(src + "/" + f); var im: Array[Image] = []; var type := "2d"; var nom := p[0]
	if f.begins_with("mat_") or f.begins_with("mod_"):
		type = "liste"; nom = p[0] + "_" + p[1]; var r := int(p[2]); var t := r * r * 4
		for i in int(p[3]): im.append(_bc(Image.create_from_data(r, r, false, Image.FORMAT_RGBA8, d.slice(i * t, (i + 1) * t)), true))
	elif f.begins_with("cube"):
		type = "cube"; nom = p[0] + "_" + p[1]; var r := int(p[2]); var t := 0; var k := r
		while k > 0: t += k * k * 8; k /= 2
		for i in 6: var g := Image.create_from_data(r, r, true, Image.FORMAT_RGBAH, d.slice(i * t, (i + 1) * t)); g.convert(Image.FORMAT_RGBE9995); im.append(g)
	elif f.begins_with("fil"):
		type = "3d"
		for i in 64: im.append(Image.create_from_data(64, 64, false, Image.FORMAT_R8, d.slice(i * 4096, (i + 1) * 4096)))
	elif f.begins_with("lut"):
		type = "3d"; var n := int(p[1])
		for i in n: im.append(Image.create_from_data(n, n, false, Image.FORMAT_RGBAH, d.slice(i * n * n * 8, (i + 1) * n * n * 8)))
	elif f.begins_with("sonde"):
		type = "3d"
		for i in d.size() / (45 * 45 * 8): im.append(Image.create_from_data(45, 45, false, Image.FORMAT_RGBAH, d.slice(i * 45 * 45 * 8, (i + 1) * 45 * 45 * 8)))
	else:
		var q := p[1].split("x"); var w := int(q[0]); var h := int(q[q.size() - 1]); var hdr := f.ends_with("h"); var g := Image.create_from_data(w, h, false, Image.FORMAT_RGBAH if hdr else Image.FORMAT_RGBA8, d)
		if hdr: g.convert(Image.FORMAT_RGBH)
		im.append(g if f.begins_with("terres") or f.begins_with("relief") else (_deux(g) if f.begins_with("ombre") or f.begins_with("bords") else _bc(g, true)))   # la carte des champs porte des numeros : jamais compressee
	var s := FileAccess.open_compressed("res://donnees/%s.dat" % nom, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); s.store_var([type, im[0].get_width(), im[0].get_height(), im[0].has_mipmaps(), im[0].get_format(), im.size()])
	for g in im: s.store_buffer(g.get_data())
	s.close(); print("ok ", nom, " ", im[0].get_format())

func _bc(g: Image, mip: bool) -> Image:
	if mip: g.generate_mipmaps(false)
	g.compress(Image.COMPRESS_BPTC); return g

func _deux(g: Image) -> Image:   # deux valeurs sans rapport entre elles : chacune compressee a part (BC5)
	g.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RG); return g
