shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Carrosserie vernie, chromes, cuir, gomme, phares : tout l'engin en une seule matiere. COLOR.a dit de quoi il s'agit.
uniform vec4 peinture = vec4(.8, .2, .15, 1.); uniform float chrome_ = 0.; uniform vec4 lueur = vec4(1., .84, .58, 1.); uniform float feux = 0.; uniform float stop_ = 0.; uniform vec2 cligne = vec2(0.); uniform float sale = 0.;
varying vec3 wp; varying vec3 wn; varying vec3 lp; varying vec4 la; varying vec4 lb; varying vec4 lc; varying flat int genre;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); lp = VERTEX; vec3 g = grille(wp); la = textureLod(so0, g, 0.); lb = textureLod(so1, g, 0.); lc = textureLod(so2, g, 0.); genre = int(COLOR.a * 255. / 40. + .5); }
float gr(vec3 p) { return texture(fil, p).r; }
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); vec3 al = lin(COLOR.rgb); float ro = UV.x, me = UV.y, oc = UV2.x, vernis = 0.; vec3 em = vec3(0.);
	if (genre == 1) { al = lin(peinture.rgb); vernis = 1.; ro = .42; float f = pow(1. - max(dot(N, V), 0.), 2.); al = mix(al * 1.08, al * .62, f); if (chrome_ > 0.) { me = chrome_; ro = .12 + .22 * (1. - chrome_); al = lin(peinture.rgb) * 1.05; } }
	else if (genre == 5) { float b = gr(lp * 21.) - .5, b2 = gr(lp.zxy * 21. + .3) - .5; N = normalize(N + vec3(b, b2, -b) * .16); al *= .86 + .3 * gr(lp * 7.); }
	else if (genre == 2) { float r = max(dot(N, V), 0.); vec2 s = abs(fract(lp.xy * 38.) - .5); al = al * (.45 + .5 * smoothstep(.0, .22, min(s.x, s.y))); em = lin(lueur.rgb) * 1.25 * feux * (1.2 + 7. * pow(r, 3.)); vernis = 1.; }
	else if (genre == 3) { em = al * (feux * .7 + stop_ * 7.); vernis = 1.; }
	else if (genre == 4) { em = al * 6. * (lp.x > 0. ? cligne.x : cligne.y); vernis = 1.; }
	if (sale > 0.) { float d = smoothstep(.55, .05, lp.y + gr(lp * 1.7) * .35) * sale; al = mix(al, vec3(.10, .075, .05), d * (1. - me * .5)); ro = mix(ro, .9, d); vernis *= 1. - d; }
	float nv = max(dot(N, V), 1e-3); vec3 e = irr(la, lb, lc, N) * mix(.5, 1., N.y * .5 + .5) * oc + phares(wp, N) * .5; vec3 f0 = mix(vec3(.045), al, me); vec2 f = brdf(ro, nv); vec3 R = reflect(-V, N);
	vec3 s = reflet(wp, R, ro) * (f0 * f.x + f.y) * mix(oc, 1., .3); if (vernis > 0.) { vec2 g = brdf(.05, nv); s = s * .6 + reflet(wp, R, .05) * (vec3(.05) * g.x + g.y) * vernis * mix(oc, 1., .4); }
	ALBEDO = sortie(al * (1. - me) * e + s * mix(1., 1.35, me) + em);
}
