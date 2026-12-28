shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, alpha_to_coverage;
#include "vallee.gdshaderinc"
// Arbres de la pente : rameaux dessines, normales en boule, le vent les fait respirer. UV2.x : hauteur dans l'arbre
uniform sampler2D feuil : filter_linear_mipmap_anisotropic, repeat_disable; varying vec3 wp; varying vec3 wn; varying vec3 te;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float t = TIME * 1.3 + wp.x * .21 + wp.z * .17; VERTEX.xz += vec2(sin(t), cos(t * .83)) * .035 * UV2.x; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); te = COLOR.rgb; }
void fragment() {
	vec4 a = texture(feuil, UV); vec2 d = fwidth(UV * 1024.); float al = a.a * (1. + max(log2(max(d.x, d.y)), 0.) * .28); ALPHA = al; ALPHA_SCISSOR_THRESHOLD = .5; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV * 1024.;
	vec3 n = normalize(wn); vec3 c = lin(a.rgb) * te * oeil_(soir(n)) * mix(.9, 2.9, UV2.y); ALBEDO = sortie(brume(c, wp, CAMERA_POSITION_WORLD));
}
