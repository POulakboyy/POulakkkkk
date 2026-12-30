shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Laiton, email : relief au dixieme de millimetre, eclaire par l'applique et par les reflets de la terrasse.
uniform sampler2D ta : filter_linear_mipmap_anisotropic; uniform sampler2D tb : filter_linear_mipmap_anisotropic; uniform vec3 lampe = vec3(-9.2, 2.05, -5.45); uniform vec3 couleur_lampe = vec3(1., .52, .22); uniform float force = .42; uniform float brosse = 1.; uniform float ambiance = 1.;
varying vec3 wp; varying vec3 wn; varying vec3 wt;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wt = normalize(mat3(MODEL_MATRIX) * vec3(1., 0., 0.)); }
void fragment() {
	vec4 a = texture(ta, UV), b = texture(tb, UV); vec2 s = (a.rg - .5) / .33; vec3 N0 = normalize(wn), T = normalize(wt), B = cross(N0, T); vec3 n = normalize(N0 + T * s.x + B * s.y), V = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 al = lin(b.rgb); float me = b.a, ro = a.b, ao = a.a, nv = max(dot(n, V), 1e-3); vec3 g = grille(wp); vec3 e = irr(textureLod(so0, g, 0.), textureLod(so1, g, 0.), textureLod(so2, g, 0.), n) * ao * ambiance;
	vec3 L = lampe - wp; float d2 = dot(L, L); L /= sqrt(d2); float nl = max(dot(n, L), 0.); vec3 li = couleur_lampe * force / (d2 + .03); e += li * nl * ao; vec3 h = normalize(L + V); float nh = max(dot(n, h), 0.), al2 = pow(ro, 4.) + .0006; float th = dot(h, T), bh = dot(h, B); float an = nh * nh * (al2 - 1.) + 1. + brosse * bh * bh * .0; float D = al2 / (PI * an * an); D = mix(D, D * .35 + .9 * pow(max(1. - abs(bh) * 1.4, 0.), 9.) * nh, brosse * .5 * me);
	vec3 f0 = mix(vec3(.05), al, me); vec2 f = brdf(ro, nv); vec3 R = reflect(-V, n); vec3 c = al * (1. - me) * e + (reflet(wp, R, ro) * ao + e * me * .35) * (f0 * f.x + f.y) + li * nl * min(D, 60.) * .25 * f0 * ao; ALBEDO = sortie(c);
}
