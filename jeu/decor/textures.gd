class_name Textures
## Relit les textures deja compressees par outils/compresser.gd. Tout est lu et decompresse d'avance par les autres coeurs du processeur (prevoir) ; il ne reste ici qu'a les donner a la carte graphique.
static var _deja := {}; static var _taches := {}; static var _lu := {}
static func prevoir() -> void:
	if not _taches.is_empty(): return
	var l := Array(DirAccess.get_files_at("res://donnees")).filter(func(f: String) -> bool: return f.ends_with(".dat") and not f in ["monde.dat", "herbe.dat"]).map(func(f: String) -> String: return f.trim_suffix(".dat"))
	for n: String in l: _lu[n] = []   # les cases existent avant que les autres coeurs n'y ecrivent
	for n: String in l: _taches[n] = WorkerThreadPool.add_task(_ouvrir.bind(n, _lu[n]))
static func pret() -> float:   # la part deja lue
	if _taches.is_empty(): return 1.
	var k := 0; for n: String in _taches: if _taches[n] < 0 or WorkerThreadPool.is_task_completed(_taches[n]): k += 1
	return k / float(_taches.size())
static func _ouvrir(nom: String, r: Array) -> void:
	var f := FileAccess.open_compressed("res://donnees/%s.dat" % nom, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var h: Array = f.get_var(); var im: Array[Image] = []; var t := (f.get_length() - f.get_position()) / int(h[5])
	for i in int(h[5]): im.append(Image.create_from_data(h[1], h[2], h[3], h[4], f.get_buffer(t)))
	r.append(h); r.append(im)
static func lire(nom: String) -> Texture:
	if _deja.has(nom): return _deja[nom]
	var r: Array = []
	if _taches.get(nom, -1) >= 0: WorkerThreadPool.wait_for_task_completion(_taches[nom]); _taches[nom] = -1; r = _lu[nom]; _lu.erase(nom)
	else: _ouvrir(nom, r)
	var h: Array = r[0]; var im: Array[Image] = r[1]; var x: Texture
	match h[0]:
		"liste": x = Texture2DArray.new(); x.create_from_images(im)
		"cube": x = Cubemap.new(); x.create_from_images(im)
		"3d": x = ImageTexture3D.new(); x.create(im[0].get_format(), h[1], h[2], im.size(), false, im)
		_: x = ImageTexture.create_from_image(im[0])
	_deja[nom] = x; return x
