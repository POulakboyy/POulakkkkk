shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { vec3 V = normalize(CAMERA_POSITION_WORLD - wp), N = normalize(wn); if (dot(N, V) < 0.) N = -N; float nv = max(dot(N, V), 1e-3), f = .04 + .96 * pow(1. - nv, 5.); vec3 c = reflet(wp, reflect(-V, N), .04); ALBEDO = sortie(c); ALPHA = clamp(f * 1.6 + .04, 0., .85); }
