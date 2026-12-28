shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "couleur.gdshaderinc"
// Une flaque : le ciel du soir, les lampadaires etires dans l'eau, un bord qui seche, deux rides de vent
uniform sampler2D ciel : filter_linear_mipmap, repeat_enable; uniform vec4 lampes[26]; uniform int nb = 0; varying vec3 wp; varying float gr;
float bruit(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1., 0.), vec2(127.1, 311.7)), dot(i + vec2(0., 1.), vec2(127.1, 311.7)), dot(i + vec2(1.), vec2(127.1, 311.7)))) * 43758.5453); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; gr = MODEL_MATRIX[3].x; }
void fragment() {
	vec2 u = UV * 2. - 1.; float b = bruit(wp.xz * 2.2 + gr) * .6 + bruit(wp.xz * 6.1) * .28 + bruit(wp.xz * 17.) * .12, d = length(u) + (b - .5) * .9; float eau = smoothstep(.80, .70, d), mouille = smoothstep(1.02, .72, d); if (mouille < .01) discard;
	vec2 g = vec2(bruit(wp.xz * 5. + TIME * .35) - bruit(wp.xz * 5. + vec2(.6, 0.) + TIME * .35), bruit(wp.zx * 5. - TIME * .3) - bruit(wp.zx * 5. + vec2(.6, 0.) - TIME * .3)) * .035;
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD), n = normalize(vec3(g.x, 1., g.y)), r = reflect(v, n); r.y = abs(r.y) + .01; vec2 q = vec2(fract(atan(-r.z, r.x) / -TAU), acos(clamp(r.y, -1., 1.)) / PI);
	vec3 c = textureLod(ciel, q, 2.).rgb * .9; float f = .06 + .94 * pow(1. - max(dot(-v, n), 0.), 4.);
	for (int i = 0; i < nb; i++) { vec3 l = lampes[i].xyz - wp; if (dot(l.xz, l.xz) > 700.) continue; float e = length(l); l /= e; float az = length(normalize(r.xz) - normalize(l.xz)) * length(l.xz) * e, h = abs(r.y - l.y) * e; c += vec3(1., .52, .20) * 5. * exp(-az * az * 7. - h * h * 1.1) ; }
	ALBEDO = sortie(mix(vec3(.004, .004, .006), c * f * 1.5, eau)); ALPHA = mix(.42 * mouille, .90, eau);
}
