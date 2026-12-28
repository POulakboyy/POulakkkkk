// Commun au corps et a la fourrure : palette, lumiere des sondes, matieres.
#include "res://decor/couleur.gdshaderinc"
uniform sampler3D so0 : filter_linear, repeat_disable; uniform sampler3D so1 : filter_linear, repeat_disable; uniform sampler3D so2 : filter_linear, repeat_disable; uniform sampler3D fil : filter_linear, repeat_enable;
uniform vec4 pal[28]; uniform float eclat = 1.0; uniform vec3 projecteur = vec3(0.); uniform vec3 projecteur_dir = vec3(.4, .5, .75);   // lumiere d'appoint des menus
const vec3 LUMI = vec3(.2126, .7152, .0722);
vec3 grille(vec3 p) {   // deux grilles dans la meme texture : la villa et sa terrasse (couches 0 a 3), le quartier (4 a 7)
	float h = clamp((p.y - .25) / .8, 0., 3.); if (abs(p.x) < 11. && p.z < 5.12 && p.z > -17.2) return vec3((p.x + 11.25) / 22.5, (p.z + 17.25) / 22.5, (h + .5) / 8.);
	return vec3((p.x + 86.93) / 173.86, (p.z + 21.16) / 104.32, (h + 4.5) / 8.);
}
vec3 irr(vec4 a, vec4 b, vec4 c, vec3 n) { vec4 k = vec4(1., n); vec3 e = max(vec3(dot(a, k), dot(b, k), dot(c, k)), vec3(a.x, b.x, c.x) * .12); e = oeil_(e); float l = max(max(e.r, e.g), e.b); if (l > .55) e *= (.55 + .45 * (1. - exp(-(l - .55) / .6))) / l;   // pres d'une ampoule, le poil ne brule pas
	return e * eclat + projecteur * max(dot(n, normalize(projecteur_dir)) * .7 + .3, 0.); }
