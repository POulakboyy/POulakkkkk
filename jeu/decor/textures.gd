class_name Textures
## Relit les textures deja compressees par outils/compresser.gd.
static var _deja := {}
static func lire(nom: String) -> Texture:
	if _deja.has(nom): return _deja[nom]
	var f := FileAccess.open_compressed("res://donnees/%s.dat" % nom, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var h: Array = f.get_var(); var im: Array[Image] = []; var t := (f.get_length() - f.get_position()) / int(h[5]); var x: Texture
	for i in int(h[5]): im.append(Image.create_from_data(h[1], h[2], h[3], h[4], f.get_buffer(t)))
	match h[0]:
		"liste": x = Texture2DArray.new(); x.create_from_images(im)
		"cube": x = Cubemap.new(); x.create_from_images(im)
		"3d": x = ImageTexture3D.new(); x.create(im[0].get_format(), h[1], h[2], im.size(), false, im)
		_: x = ImageTexture.create_from_image(im[0])
	_deja[nom] = x; return x
