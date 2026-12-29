extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var d := FileAccess.get_file_as_bytes(a[0] + "/monde.bin"); var s := FileAccess.open_compressed("res://donnees/monde.dat", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); s.store_buffer(d); s.close(); print("ok ", d.size()); quit()
