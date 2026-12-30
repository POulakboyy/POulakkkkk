class_name Pied
## Un pied : pose (fixe dans le monde) ou en l'air (va de sa derniere place vers la prochaine).
var pose := true; var p := Vector3.ZERO; var cap := 0.0      # appui au sol, sous l'avant du pied
var de := Vector3.ZERO; var de_cap := 0.0; var de_tan := 0.0; var u := 0.0; var duree := .3
var pt := Vector3.ZERO; var tangage := 0.0                     # position et inclinaison affichees
func lever() -> void: pose = false; u = 0.0; de = pt; de_cap = cap; de_tan = tangage
