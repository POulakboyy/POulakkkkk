shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Emballages du night shop : tous dans un seul appel de dessin, la case de la planche arrive par exemplaire.
uniform sampler2D planche : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp; varying vec3 wn; varying vec2 uv; varying vec4 teinte; varying float clair;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); float k = INSTANCE_CUSTOM.x; uv = (vec2(mod(k, 8.), floor(k / 8. + .001)) + UV * .97 + .015) / vec2(8., 4.); teinte = COLOR;
	clair = INSTANCE_CUSTOM.y * mix(1.06, .74, UV.y);
}
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); vec4 t = texture(planche, uv); vec3 c = pow(t.rgb + teinte.rgb * (1. - t.a), vec3(2.2)); float nv = max(dot(N, V), 0.);
	c *= vec3(.98, 1., 1.04) * clair; c += vec3(.55, .60, .66) * (.03 + .5 * pow(1. - nv, 5.)) * smoothstep(.1, .9, reflect(-V, N).y); ALBEDO = sortie(c);
}
