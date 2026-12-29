shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/vallee.gdshaderinc"
// Une botte de paille ronde, laissee dans le chaume. UV : autour et en long ; COLOR.r : les bouts, ou la paille est enroulee.
uniform sampler2DArray ta : filter_linear_mipmap_anisotropic, repeat_enable; varying vec3 wp; varying vec3 wn; varying vec3 lo; varying float bout;
void vertex() { lo = VERTEX; bout = COLOR.r; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); vec2 m = wp.xz + repere.xz; float r = length(lo.yz), a = atan(lo.y, lo.z); vec2 u = bout > .5 ? vec2(a * .22 + r * 1.7, r * 2.6) : vec2(a * .75, lo.x) * vec2(.9, .55);
	vec3 al = lin(texture(ta, vec3(u, 15.)).rgb) * vec3(1.02, .98, .86); if (bout > .5) al *= .72 + .28 * smoothstep(.25, .75, .5 + .5 * sin((r * 9. - a / TAU) * TAU)); else al *= mix(.62, 1., smoothstep(.0, .035, abs(fract(lo.x * 2.6) - .5)));   // spires, et ficelles
	float h = lo.y + .75; float so = au_soleil(m + n.xz * .8, h); vec3 e = oeil_(nuit_(soir(n))) * 2.3 * mix(.45, 1., smoothstep(0., .7, h)) + air_c.rgb * so * max(dot(n, vers_soleil()), 0.) + phares_(wp, n); ALBEDO = sortie(brume(jour(al * e), wp, CAMERA_POSITION_WORLD));
}
