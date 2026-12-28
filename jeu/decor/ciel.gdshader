shader_type sky;
#include "couleur.gdshaderinc"
uniform sampler2D ciel : filter_linear_mipmap, repeat_enable; uniform sampler2D ville : filter_linear, repeat_enable; uniform float haut = 14.; uniform float bas = -37.;
void sky() {
	vec3 d = EYEDIR; float az = atan(-d.z, d.x); vec2 u = vec2(fract(-az / TAU), acos(clamp(d.y, -1., 1.)) / PI); float el = 90. - u.y * 180.;
	float v = (haut - el) / (haut - bas); vec3 c = textureLod(ciel, u, 0.).rgb;
	if (v > 0. && v < 1.) c = mix(c, textureLod(ville, vec2(u.x, v), 0.).rgb, smoothstep(0., .03, v));
	float sc = 1. + .35 * sin(TIME * 3. + floor(u.x * 4096.) * 7.3 + floor(u.y * 2048.) * 3.1) * smoothstep(.6, 2., c.r) * step(el, 0.); COLOR = sortie(c * sc);
}
