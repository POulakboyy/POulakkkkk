shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Le liquide d'un verre : deux couleurs qui se melent, la lumiere qui le traverse, des bulles.
uniform vec4 bas = vec4(1.); uniform vec4 haut = vec4(1.); uniform float hauteur = .1; uniform float bulles = 0.; uniform float melange = 0.;
varying vec3 wp; varying vec3 wn; varying vec4 la; varying vec4 lb; varying vec4 lc; varying vec3 lp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 g = grille(wp + vec3(0., .14, 0.)); la = textureLod(so0, g, 0.); lb = textureLod(so1, g, 0.); lc = textureLod(so2, g, 0.); lp = VERTEX; }
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float a = atan(lp.z, lp.x); float y = lp.y / hauteur;
	float vol = .07 * sin(a * 2. + y * 7. + TIME * .5) + .05 * sin(a * 5. - y * 11. - TIME * .7) + melange * .35 * sin(a * 3. + y * 9. + TIME * 9.);
	vec3 al = lin(mix(bas.rgb, haut.rgb, smoothstep(.10, .72, y + vol))); al = pow(al, vec3(1.25)); float nv = max(dot(N, V), 1e-3);
	vec3 e = irr(la, lb, lc, N) * .55 + irr(la, lb, lc, -V) * .75;   // ce qui l'eclaire, et ce qui le traverse
	e /= 1. + .55 * max(e.r, max(e.g, e.b)); vec3 c = al * e * mix(1.25, .62, pow(1. - nv, 1.5)) + al * al * .05;
	vec2 q = vec2(a * 5., y * 9. - TIME * 1.3); vec2 i = floor(q); float h = fract(sin(dot(i, vec2(12.9, 78.2))) * 43758.5); vec2 f = fract(q) - vec2(.3 + .4 * h, .3 + .4 * fract(h * 7.)); c += bulles * smoothstep(.15, .05, length(f)) * step(.45, h) * .35 * e;
	ALBEDO = sortie(c + reflet(wp, reflect(-V, N), .1) * eclat * (.02 + .3 * pow(1. - nv, 5.)));
}
