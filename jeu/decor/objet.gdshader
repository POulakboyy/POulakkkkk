shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "surface.gdshaderinc"
varying vec4 l1; varying float l2;
void vertex() { vec4 ma = matiere(CUSTOM0.x); vec4 cc = COLOR; ma.w *= repeindre(cc); COLOR = cc; cl = ma; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; mat3 m = mat3(MODEL_MATRIX); wn = normalize(m * NORMAL); wt = vec4(normalize(m * TANGENT), dot(BINORMAL, cross(NORMAL, TANGENT)) < 0. ? -1. : 1.); emis = COLOR.a; l1 = vec4(unpackHalf2x16(floatBitsToUint(CUSTOM0.y)), unpackHalf2x16(floatBitsToUint(CUSTOM0.z))); l2 = unpackHalf2x16(floatBitsToUint(CUSTOM0.w)).x; }
void fragment() {
	vec3 N = normalize(FRONT_FACING ? wn : -wn);
	float al; vec3 t = pow(COLOR.rgb, vec3(2.2)); vec3 c = eclairer(UV, t, l1.rgb, vec2(l1.a, l2), N, CAMERA_POSITION_WORLD, al);
	ALBEDO = sortie(emis > .003 ? t * emis * 50. * mix(1., .55 + .75 * fete_b.y, fete.w) + c * .5 : c);
}
