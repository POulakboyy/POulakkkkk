shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Etiquette de papier derriere une petite vitre ; une ampoule s'allume derriere quand on la vise.
uniform sampler2D papier : filter_linear_mipmap_anisotropic; uniform sampler2D encre : filter_linear_mipmap_anisotropic; uniform float allume = 0.; uniform vec3 lampe = vec3(-9.2, 2.05, -5.45); uniform vec3 couleur_lampe = vec3(1., .52, .22); uniform float force = .42; uniform float decale = 0.; uniform float ambiance = 1.;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); vec3 p = lin(texture(papier, vec2(UV.x * .96 + decale, UV.y)).rgb); vec4 t = texture(encre, UV); float en = t.a; vec3 al = mix(p, lin(t.rgb / max(t.a, .01)), en * .94);
	vec3 g = grille(wp); vec3 e = irr(textureLod(so0, g, 0.), textureLod(so1, g, 0.), textureLod(so2, g, 0.), N) * ambiance; vec3 L = lampe - wp; float d2 = dot(L, L); L /= sqrt(d2); e += couleur_lampe * force / (d2 + .03) * max(dot(N, L), 0.); vec2 q = abs(UV * 2. - 1.); float ombre = mix(.45, 1., smoothstep(0., .16, UV.y)) * mix(.75, 1., smoothstep(1., .96, q.x));
	vec2 a = (UV - vec2(.5, .62)) * vec2(1.1, .55); float lu = exp(-dot(a, a) * 5.); vec3 c = al * e * ombre + al * vec3(1., .60, .24) * allume * lu * 1.05; float nv = max(dot(N, V), 0.); c += reflet(wp, reflect(-V, N), .06) * (.04 + .96 * pow(1. - nv, 5.)) * .9; ALBEDO = sortie(c);
}
