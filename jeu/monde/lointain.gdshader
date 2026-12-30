shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, alpha_to_coverage;
#include "res://decor/vallee.gdshaderinc"
// Un arbre de loin : une image parmi huit, celle de ce cote-la, avec son relief, donc la bonne lumiere a toute heure. INSTANCE_CUSTOM : essence, angle, hauteur, portee du modele complet
uniform sampler2D imp : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D imn : filter_linear_mipmap, repeat_disable; uniform vec4 cadres[8]; uniform float a = 1700.; uniform float portee = 1.;
varying flat float fo; varying flat vec2 om; varying flat float an; varying vec3 wp; varying float h; varying flat vec3 te; varying flat vec4 ca; varying vec2 u0; varying vec2 u1; varying flat float mi;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float g = floor(INSTANCE_CUSTOM.x + .5), H = INSTANCE_CUSTOM.z; an = INSTANCE_CUSTOM.y; vec2 v = CAMERA_POSITION_WORLD.xz - o.xz; float dc = length(vec3(v.x, CAMERA_POSITION_WORLD.y - o.y, v.y)), p = INSTANCE_CUSTOM.w * portee; fo = smoothstep(p - 9., p - 1., dc) * smoothstep(a, a * .92, dc); v /= max(length(v), .01);
	vec4 q = cadres[int(g)]; vec3 dr = vec3(v.y, 0., -v.x); h = (UV.y > .5 ? q.z : q.z + q.y) * H; vec3 w = o + dr * (UV.x - .5) * q.x * H * length(MODEL_MATRIX[0].xyz) + vec3(0., h, 0.) + vec3(v.x, 0., v.y) * .3; wp = w;
	float vu = (atan(v.x, v.y) - an) / 6.2831853 * 8.; vu = mod(vu, 8.); float i = floor(vu); mi = smoothstep(.25, .75, vu - i); vec2 uv = clamp(UV, .004, .996); u0 = (vec2(mod(i, 4.), floor(i / 4.) + g * 2.) + uv) / vec2(4., 16.); i = mod(i + 1., 8.); u1 = (vec2(mod(i, 4.), floor(i / 4.) + g * 2.) + uv) / vec2(4., 16.);
	vec2 m = o.xz + repere.xz; vec3 S = vers_soleil(); om = cache2_(m + normalize(S.xz) * H * .5); ca = carte(m); te = COLOR.rgb; h += H * .5 * max(S.y, 0.); VERTEX = fo <= 0. ? vec3(0.) : (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
void fragment() {
	vec4 c = mix(texture(imp, u0), texture(imp, u1), mi); vec2 d = fwidth(u0 * vec2(1024., 4096.)); float al = c.a * (1. + max(log2(max(d.x, d.y)), 0.) * .22); ALPHA = al * fo; ALPHA_SCISSOR_THRESHOLD = .42; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = u0 * vec2(1024., 4096.);
	vec3 n = texture(imn, mi < .5 ? u0 : u1).rgb * 2. - 1.; float s = sin(an), k = cos(an); n = normalize(vec3(n.x * k + n.z * s, n.y, n.z * k - n.x * s)); vec3 S = vers_soleil(), V = normalize(CAMERA_POSITION_WORLD - wp); float so = air_c.g < .01 ? 0. : perce(om, h); vec3 e = oeil_(nuit_(soir(n))) * 2.5 + air_c.rgb * so * smoothstep(-.45, .85, dot(n, S)) * .85 + SODIUM * air_c.w * ca.r * ca.r * 4. * .2;
	e += air_c.rgb * vec3(1.05, 1.15, .42) * so * pow(max(dot(-V, S), 0.), 2.) * .8; ALBEDO = sortie(brume(jour(lin(c.rgb) * te * e), wp, CAMERA_POSITION_WORLD));
}
