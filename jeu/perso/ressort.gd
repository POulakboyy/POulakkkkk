class_name Ressort
## Ressort amorti (position, vitesse) : inertie du corps, atterrissages, inclinaisons.
var x := 0.0; var v := 0.0; var raideur: float; var frein: float
func _init(k := 120.0, c := 14.0) -> void: raideur = k; frein = c
func vers(cible: float, dt: float) -> float:
	var n := maxi(1, ceili(dt * 120.0)); var h := dt / n
	for i in n: v += (raideur * (cible - x) - frein * v) * h; x += v * h
	return x
