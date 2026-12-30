extends Node
## La boite de vitesses de chaque engin, sans jouer : a fond, puis au frein. godot --headless --path . outils/boite.tscn
func _ready() -> void:
	var mal := 0
	for g: String in Vehicule.TYPES:
		var v := Vehicule.new(null, g, 0, 0); var va := 0.; var l := ""; var r := 0; var passes := 0; var plus := 0.; var chute := 0.; var t := 0.
		while t < 40. and va < float(v.T.vmax) * .97:
			v.gaz = 1.; va += float(v.T.pousse) * .6 * (1. - va / float(v.T.vmax)) / 60. + .004; v._boite(va, 1. / 60., true); t += 1. / 60.; plus = maxf(plus, v.regime)
			if v._rap != r: passes += 1; l += " %d a %.0f km/h" % [v._rap + 1, va * 3.6]; r = v._rap; chute = v.regime
		var bas := 0; while va > 0.: v.gaz = -.6; va -= 7. / 60.; v._boite(maxf(va, 0.), 1. / 60., true); if v._rap != r: bas += 1; r = v._rap
		for k in 120: v.gaz = 0.; v._boite(0., 1. / 60., true)
		var bon: bool = passes == int(v.T.get("rapports", 5)) - 1 and bas == passes and v._rap == 0 and v.regime < .05 and plus > .8 and plus <= 1.1 and ResourceLoader.exists("res://sons/banque/m_%s.wav" % g); mal += 0 if bon else 1
		print("ok   " if bon else "RATE ", g, " : regime max %.2f, %d montees, %d descentes," % [plus, passes, bas], l); v.free()
	print("FIN ", mal, " rate"); get_tree().quit()
