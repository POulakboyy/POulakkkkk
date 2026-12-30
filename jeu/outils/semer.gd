extends SceneTree
## Ou l'herbe peut pousser, par carres de 10 m : densite la plus forte, hauteur la plus basse et la plus haute (4 octets). A relancer quand la carte change.
## godot --headless --path jeu -s outils/semer.gd
func _lit(n: String) -> Array:
	var f := FileAccess.open_compressed("res://donnees/%s.dat" % n, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var h: Array = f.get_var(); return [h[1], h[4], f.get_buffer(f.get_length() - f.get_position())]
func _init() -> void:
	var r := _lit("relief"); var t := _lit("terres"); var b: PackedByteArray = r[2]; var te: PackedByteArray = t[2]; var N: int = r[0]; var M: int = t[0]; var kt := te.size() / (M * M); print("relief ", N, " terres ", M, " x", kt, " format ", t[1])
	var o := PackedByteArray(); o.resize(420 * 420 * 4); var plein := 0
	for j in 420: for i in 420:
		var d := 0; var bas := 65535; var haut := 0
		for y in range(maxi(int(j * 10. / 4200. * N) - 1, 0), mini(int((j + 1) * 10. / 4200. * N) + 2, N)): for x in range(maxi(int(i * 10. / 4200. * N) - 1, 0), mini(int((i + 1) * 10. / 4200. * N) + 2, N)):
			var k := (y * N + x) * 4; var h := b[k] * 256 + b[k + 1]; bas = mini(bas, h); haut = maxi(haut, h); var ty := int(te[(y * M / N * M + x * M / N) * kt] / 32. + .5)
			if ty != 3: d = maxi(d, b[k + 2])
		var q := (j * 420 + i) * 4; o[q] = d; o[q + 1] = bas / 257; o[q + 2] = mini(haut / 257 + 1, 255); o[q + 3] = 0; if d > 12: plein += 1
	var s := FileAccess.open_compressed("res://donnees/herbe.dat", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); s.store_buffer(o); s.close(); print("carres avec de l'herbe : %d sur %d" % [plein, 420 * 420]); quit()
