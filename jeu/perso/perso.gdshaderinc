// Commun au corps et a la fourrure : palette, lumiere des sondes, matieres.
#include "res://decor/couleur.gdshaderinc"
uniform sampler3D so0 : filter_linear, repeat_disable; uniform sampler3D so1 : filter_linear, repeat_disable; uniform sampler3D so2 : filter_linear, repeat_disable; uniform sampler3D fil : filter_linear, repeat_enable;
uniform vec4 pal[28]; uniform float eclat = 1.0; uniform vec3 projecteur = vec3(0.); uniform vec3 projecteur_dir = vec3(.4, .5, .75);   // lumiere d'appoint des menus
const vec3 LUMI = vec3(.2126, .7152, .0722);
vec3 grille(vec3 p) {   // deux grilles dans la meme texture : la villa et sa terrasse (couches 0 a 3), le quartier (4 a 7)
	float h = clamp((p.y - .25) / .8, 0., 3.); if (abs(p.x) < 11. && p.z < 5.12 && p.z > -17.2) return vec3((p.x + 11.25) / 22.5, (p.z + 17.25) / 22.5, (h + .5) / 8.);
	return vec3((p.x + 86.93) / 173.86, (p.z + 21.16) / 104.32, (h + 4.5) / 8.);
}
void sondes(vec3 p, out vec4 a, out vec4 b, out vec4 c) {   // chez soi : les grilles calculees ; ailleurs sur la carte : le ciel du moment et la carte des lampadaires
	float d = abs(repere.x) + abs(repere.z) < 1. ? max(max(abs(p.x) - 86., p.z - 82.), -19. - p.z) : max(max(p.x - 17.6, -11.4 - p.x), max(p.z - 14., -17.6 - p.z)) + 2.; float e = smoothstep(-6., 2., d); vec3 g = grille(p);
	if (e < 1.) { a = textureLod(so0, g, 0.); b = textureLod(so1, g, 0.); c = textureLod(so2, g, 0.); } else { a = vec4(0.); b = a; c = a; }
	if (e > 0.) { vec3 s0, s1; dehors(p, s0, s1); a = mix(a, vec4(s0.r, 0., s1.r, 0.), e); b = mix(b, vec4(s0.g, 0., s1.g, 0.), e); c = mix(c, vec4(s0.b, 0., s1.b, 0.), e); }
}
vec3 irr(vec4 a, vec4 b, vec4 c, vec3 n) { vec4 k = vec4(1., n); vec3 e = max(vec3(dot(a, k), dot(b, k), dot(c, k)), vec3(a.x, b.x, c.x) * .12); e = oeil_(e); float l = max(max(e.r, e.g), e.b); if (l > .55) e *= (.55 + .45 * (1. - exp(-(l - .55) / .6))) / l;   // pres d'une ampoule, le poil ne brule pas
	return e * eclat + projecteur * max(dot(n, normalize(projecteur_dir)) * .7 + .3, 0.); }
