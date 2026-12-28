shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "vallee.gdshaderinc"
// Le sol de la vallee. COLOR : r = route, g = lueur des lampes, b = ville
uniform sampler2DArray ta : filter_linear_mipmap_anisotropic, repeat_enable; uniform float herbe = 0.; uniform float bitume = 0.;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = NORMAL; }
void fragment() {
	vec3 n = normalize(wn); vec2 u = wp.xz; vec3 g = mix(texture(ta, vec3(u / 2.6, herbe)).rgb, texture(ta, vec3(u.yx / 11.3, herbe)).rgb, .5), b = texture(ta, vec3(u / 3.1, bitume)).rgb;
	float va = texture(ta, vec3(u / 47., herbe)).g; vec3 a = mix(lin(g) * vec3(.62, .74, .40) * mix(.9, 2.1, smoothstep(.2, .55, va)), lin(b) * .55, max(smoothstep(.35, .6, COLOR.r), COLOR.b * .8));
	vec3 c = a * (oeil_(soir(n)) * 2.1 + vec3(1.0, .56, .22) * COLOR.g * 2.2); ALBEDO = sortie(brume(c, wp, CAMERA_POSITION_WORLD));
}
