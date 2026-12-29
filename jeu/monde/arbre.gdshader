shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, alpha_to_coverage;
#include "res://decor/vallee.gdshaderinc"
// Arbres de la grande carte : rameaux dessines, normales en boule, le vent les fait respirer. UV2 : prise au vent, lumiere
uniform sampler2D feuil : filter_linear_mipmap_anisotropic, repeat_disable; varying vec3 wp; varying vec3 e; varying float lu;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float t = TIME * 1.3 + wp.x * .21 + wp.z * .17; VERTEX.xz += vec2(sin(t), cos(t * .83)) * .022 * UV2.x; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); vec4 k = carte(o.xz + repere.xz); float h = wp.y - o.y;
	e = COLOR.rgb * (oeil_(soir(n)) * mix(.9, 2.7, UV2.y) + SODIUM * k.r * k.r * 4. * (.55 - .30 * n.y) * exp(-max(h - 5., 0.) * .25) * .55); vec3 p = phares(wp, normalize(n + normalize(CAMERA_POSITION_WORLD - wp) * 1.4)); e += COLOR.rgb * p * .55; lu = 1.;
}
void fragment() {
	vec4 a = texture(feuil, UV); vec2 d = fwidth(UV * 1024.); float al = a.a * (1. + max(log2(max(d.x, d.y)), 0.) * .28); ALPHA = al; ALPHA_SCISSOR_THRESHOLD = .5; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV * 1024.;
	ALBEDO = sortie(brume(lin(a.rgb) * e, wp, CAMERA_POSITION_WORLD));
}
