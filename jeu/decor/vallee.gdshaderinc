// Ce qui est loin et dehors : la brume prend la couleur du ciel la ou l'on regarde (voir air.gdshaderinc).
#include "couleur.gdshaderinc"
float h1(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
