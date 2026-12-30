shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
uniform vec4 teinte = vec4(.9, .95, .95, .08);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { vec3 V = normalize(CAMERA_POSITION_WORLD - wp), N = normalize(wn); N = dot(N, V) < 0. ? -N : N; float nv = max(dot(N, V), 0.); float f = .04 + .96 * pow(1. - nv, 5.); float b = pow(1. - nv, 2.5); vec3 c = sortie(reflet(wp, reflect(-V, N), .04) * eclat * (f + .06)); float a = clamp(teinte.a + b * .35 + f * .5, 0., 1.); ALBEDO = c + teinte.rgb * a * .35; ALPHA = a; }
