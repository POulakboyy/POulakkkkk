#include "couleur.gdshaderinc"
// Outils de lumiere partages : reflets de la piece, ombres douces des personnages, relief.
uniform samplerCube cube_salon : filter_linear_mipmap; uniform samplerCube cube_bar : filter_linear_mipmap; uniform samplerCube cube_dehors : filter_linear_mipmap;
uniform samplerCube cube_rue : filter_linear_mipmap;
uniform vec4 cap_a[24]; uniform vec4 cap_b[24]; uniform int nb_gr = 0; uniform vec4 gr_c[11]; uniform ivec2 gr_n[11];   // xyz + rayon : corps et jambes de chaque joueur
const vec3 LUM = vec3(.2126, .7152, .0722);
vec3 boite(vec3 p, vec3 r, vec3 a, vec3 b, vec3 c) {   // le reflet part du bon endroit de la piece
	vec3 k = max((a - p) / r, (b - p) / r); return p + r * max(min(min(k.x, k.y), k.z), 0.) - c;
}
vec3 reflet(vec3 p, vec3 r, float rug) {
	float l = rug * 6.; r += vec3(1e-4);
	if (p.z > 5.12 || abs(p.x) > 11.2 || (abs(p.x) > 8.12 && p.z > -5.1)) return textureLod(cube_rue, boite(clamp(p, vec3(-60., -.12, 5.), vec3(60., 9., 32.)), r, vec3(-62., -.2, 4.6), vec3(62., 40., 33.), vec3(4., 1.6, 17.5)), l).rgb;
	if (p.z < -5.1) return textureLod(cube_dehors, boite(p, r, vec3(-11.5, -.2, -40.), vec3(11.5, 60., -5.), vec3(0., 1.6, -7.4)), l).rgb;
	float w = smoothstep(-2.2, .2, p.x); vec3 s = vec3(0.);
	if (w > 0.) s = textureLod(cube_salon, boite(p, r, vec3(-8., 0., -5.), vec3(8., 3.5, 5.), vec3(2.9, 1.45, -.6)), l).rgb * w;
	if (w < 1.) s += textureLod(cube_bar, boite(p, r, vec3(-8., 0., -5.), vec3(8., 3.5, 5.), vec3(-3.7, 1.5, 1.2)), l).rgb * (1. - w);
	return s;
}
vec2 brdf(float ro, float nv) { vec4 r = ro * vec4(-1., -.0275, -.572, .022) + vec4(1., .0425, 1.04, -.04); float a = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y; return vec2(-1.04, 1.04) * a + r.zw; }
float ombres(vec3 p, vec3 n, vec3 d, float dirige) {   // d : direction d'ou vient la lumiere principale ici
	float o = 1.;
	for (int g = 0; g < nb_gr; g++) {   // on ne regarde que les corps vraiment proches de ce point
		vec3 w = p - gr_c[g].xyz; float r2 = dot(w, w) / gr_c[g].w; if (r2 > 1.) continue; float bord = 1. - r2 * r2 * r2;
		float c = 1.;
		for (int i = gr_n[g].x; i < gr_n[g].y; i++) {
			vec3 a = cap_a[i].xyz, b = cap_b[i].xyz - a, q = p - a; float ra = cap_a[i].w, bb = max(dot(b, b), 1e-5), qb = dot(q, b);
			vec3 v = a + b * clamp(qb / bb, 0., 1.) - p; float l = length(v) + 1e-4, k = ra / l; c *= 1. - clamp(dot(n, v / l) * .6 + .4, 0., 1.) * min(k * k, 1.) * .85;   // contact
			float ab = dot(b, d), qd = dot(q, d); vec3 m = b * clamp((qb - qd * ab) / max(bb - ab * ab, 1e-4), 0., 1.) - q; float u = max(dot(m, d), 0.);
			float e = length(m - d * u), pen = .05 + u * .20; c *= 1. - dirige * .72 * smoothstep(ra + pen, ra - pen * .8, e) * smoothstep(0., .12, u);
		}
		o *= mix(1., c, bord);
	}
	return o;
}
