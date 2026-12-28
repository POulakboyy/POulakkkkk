// La vallee sous la villa : le soir vient du ciel, la brume prend la couleur de l'horizon la ou l'on regarde.
#include "couleur.gdshaderinc"
uniform sampler2D ciel : filter_linear_mipmap, repeat_enable;
vec3 horizon(vec3 d) { return textureLod(ciel, vec2(fract(-atan(-d.z, d.x) / TAU), .483), 3.).rgb; }
vec3 brume(vec3 c, vec3 p, vec3 o) { vec3 d = p - o; float l = length(d); float f = 1. - exp(-max(l - 60., 0.) / 1500.); return mix(c, horizon(d) * mix(.34, .82, smoothstep(300., 1500., l)), f); }
vec3 soir(vec3 n) { return mix(vec3(.022, .016, .026), vec3(.070, .062, .118), n.y * .5 + .5); }
float h1(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
