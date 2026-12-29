shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, alpha_to_coverage;
#include "res://decor/vallee.gdshaderinc"
// Un arbre de pres : ecorces et rameaux photographies, le vent, la lumiere du ciel qui filtre dans la couronne, le soleil a travers les feuilles. CUSTOM0 : image, lumiere du ciel, prise au vent, hasard
uniform sampler2DArray ram : filter_linear_mipmap_anisotropic, repeat_enable; uniform float de = 0.; uniform float a = 60.; uniform float fondu = 6.;
varying flat float im; varying vec3 e; varying vec3 t; varying vec3 wp; varying flat float fo;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float H = length(MODEL_MATRIX[1].xyz), dc = distance(o, CAMERA_POSITION_WORLD); fo = smoothstep(a, a - fondu, dc) * (de > 0. ? smoothstep(de - fondu, de, dc) : 1.); im = CUSTOM0.x; bool feu = im < 4.5;
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float ti = TIME * 1.1 + o.x * .13 + o.z * .11, r = CUSTOM0.z; v.xz += (vec2(sin(ti), cos(ti * .77)) * .035 * H * .1 * r * r + vec2(sin(ti * 3.1 + v.x * 1.7 + v.y), cos(ti * 2.7 + v.z * 1.9)) * .035 * r * step(.5, CUSTOM0.w)) * (.6 + air_a.w); wp = v; if (fo <= 0.) v = vec3(0. / 1.);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL), S = vers_soleil(), V = normalize(CAMERA_POSITION_WORLD - wp); vec2 m = o.xz + repere.xz; float h = wp.y - o.y; vec4 k = carte(m); float ci = CUSTOM0.y;
	float so = au_soleil(m + normalize(S.xz) * H * .5, h + H * .5 * max(S.y, 0.)); float nl = feu ? smoothstep(-.45, .85, dot(n, S)) * mix(ci, 1., .45) : max(dot(n, S), 0.) * mix(.35, 1., ci);
	e = oeil_(nuit_(soir(n))) * 2.3 * mix(.18, 1.25, ci) + air_c.rgb * so * nl * .72 + SODIUM * air_c.w * k.r * k.r * 4. * (.55 - .30 * n.y) * exp(-max(h - 5., 0.) * .25) * .55 + phares_(wp, normalize(n + V * 1.2)) * .7; e *= COLOR.rgb;
	t = feu ? air_c.rgb * vec3(.90, 1.10, .36) * so * pow(max(dot(-V, S), 0.), 2.) * .85 * mix(.2, 1., ci) * COLOR.rgb : vec3(0.); VERTEX = fo <= 0. ? vec3(0.) : (inverse(MODEL_MATRIX) * vec4(v, 1.)).xyz;
}
void fragment() {
	vec4 c = texture(ram, vec3(UV, im)); if (im < 4.5) { vec2 d = fwidth(UV * 1024.); c.a *= 1. + max(log2(max(d.x, d.y)), 0.) * .30; } else c.a = 1.;
	ALPHA = c.a * fo; ALPHA_SCISSOR_THRESHOLD = .5; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV * 1024.; vec3 al = lin(c.rgb); if (im < 4.5) { float g = dot(al, vec3(.3, .6, .1)); al = mix(vec3(g), al, 1.) * vec3(.84, .84, .74) * .82; } ALBEDO = sortie(brume(jour(al * (e + t * (.5 + 1.6 * c.g))), wp, CAMERA_POSITION_WORLD));
}
