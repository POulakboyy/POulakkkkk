shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "surface.gdshaderinc"
uniform sampler2D lum : filter_linear_mipmap; uniform sampler2D dir : filter_linear_mipmap;
void vertex() { vec4 ma = matiere(CUSTOM0.x); vec4 cc = COLOR; ma.w *= repeindre(cc); COLOR = cc; cl = ma; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; mat3 m = mat3(MODEL_MATRIX); wn = normalize(m * NORMAL); wt = vec4(normalize(m * TANGENT), dot(BINORMAL, cross(NORMAL, TANGENT)) < 0. ? -1. : 1.); emis = COLOR.a; }
void fragment() {
	float al; vec3 t = pow(COLOR.rgb, vec3(2.2)); vec2 g = (texture(dir, UV2).rg - .5) * 3.2; vec3 c = eclairer(UV, t, texture(lum, UV2).rgb, g, normalize(wn), CAMERA_POSITION_WORLD, al);
	ALBEDO = sortie(emis > .003 ? t * emis * 50. * mix(1., .55 + .75 * fete_b.y, fete.w) : c);
}
