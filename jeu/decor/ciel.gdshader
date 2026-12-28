shader_type sky;
#include "couleur.gdshaderinc"
uniform sampler2D ciel : filter_linear_mipmap, repeat_enable; uniform sampler2D ville : filter_linear_mipmap, repeat_enable; uniform float haut = 14.; uniform float bas = -37.; uniform float larg = 8192.;
void sky() {
	vec3 d = EYEDIR; float az = atan(-d.z, d.x); vec2 u = vec2(fract(-az / TAU), acos(clamp(d.y, -1., 1.)) / PI); float el = 90. - u.y * 180.;
	vec3 fx = dFdx(d), fy = dFdy(d); float lo = max(log2(max(length(fx), length(fy)) * larg / TAU) + .15, 0.);   // la ville au loin ne scintille plus en bruit
	float v = (haut - el) / (haut - bas); vec3 c = textureLod(ciel, u, 0.).rgb;
	if (v > 0.) c = mix(c, textureLod(ville, vec2(u.x, min(v, .985)), lo).rgb * (1. - .75 * smoothstep(.9, 1.3, v)), smoothstep(0., .03, v)); c = mix(c, textureLod(ciel, vec2(u.x, .483), 3.).rgb * .82, smoothstep(-2.2, -3.4, el));   // plus bas, c'est la vraie vallee
	float sc = 1. + .35 * sin(TIME * 3. + floor(u.x * 4096.) * 7.3 + floor(u.y * 2048.) * 3.1) * smoothstep(.6, 2., c.r) * step(el, 0.); COLOR = sortie(c * sc);
}
