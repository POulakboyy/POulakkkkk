shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, depth_draw_always;
#include "res://decor/lumiere.gdshaderinc"
uniform sampler2D ondes : filter_linear, repeat_disable; uniform float entre = 1.; uniform sampler2D houle : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D ecran : hint_screen_texture, filter_linear, repeat_disable; uniform sampler3D fil : filter_linear, repeat_enable;
varying vec3 wp;
vec2 bassin(vec2 p) { return vec2((p.x + 5.) / 10., (p.y + 13.8) / 4.8); }
// la crete s'ecrase au lieu de monter sans fin, et contre la margelle elle ne depasse jamais la pierre
float haut(vec2 u) { vec2 o = textureLod(ondes, u, 0.).rg; float h = mix(o.g, o.r, entre); vec2 b = min(u, 1. - u) * vec2(10., 4.8); float m = mix(.055, .17, smoothstep(0., .9, min(b.x, b.y))); return h / (1. + abs(h) / m); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float h = haut(bassin(wp.xz)) + (textureLod(houle, wp.xz / 2.4 + TIME * .03, 0.).b - .5) * .03; VERTEX.y += h; wp.y += h; }
void fragment() {
	vec2 u = bassin(wp.xz); vec2 t = vec2(1. / 256., 1. / 124.); vec3 o = texture(ondes, u).rgb;
	vec2 g = vec2(haut(u + vec2(t.x, 0.)) - haut(u - vec2(t.x, 0.)), haut(u + vec2(0., t.y)) - haut(u - vec2(0., t.y))) / (2. * .039);
	vec2 a = (texture(houle, wp.xz / 2.4 + vec2(TIME * .021, TIME * .013)).rg + texture(houle, wp.zx / 1.9 - vec2(TIME * .017, -TIME * .024)).gr - 1.) / 3.; vec2 p = a * .62 + g * .9;
	vec3 N = normalize(vec3(-p.x, 1., -p.y)), V = normalize(CAMERA_POSITION_WORLD - wp); float nv = max(dot(N, V), .02);
	// lumiere qui traverse : on suit le rayon plie jusqu'au fond du bassin
	vec3 r = refract(-V, N, .752); vec3 r0 = refract(-V, vec3(0., 1., 0.), .752); vec3 k = max((vec3(-5., -1.5, -13.8) - wp) / r, (vec3(5., .5, -9.) - wp) / r); float l = min(min(max(k.x, 0.02), max(k.z, 0.02)), max(k.y, 0.02));
	vec3 vu = wp + r * l; vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp - V * l * .75 + (r - r0) * l * .55, 1.); vec2 s = c.xy / c.w * .5 + .5; s = mix(SCREEN_UV, s, smoothstep(0., .25, l)); vec2 bd = smoothstep(vec2(0.), vec2(.04), s) * smoothstep(vec2(1.), vec2(.96), s); s = mix(SCREEN_UV, s, bd.x * bd.y);
	vec3 fond = textureLod(ecran, s, 0.).rgb; fond *= exp(-l * vec3(.34, .085, .05)); vec3 diffus = vec3(.012, .085, .11) * (1. - exp(-l * .55)) * 1.4;
	float f = .02 + .98 * pow(1. - nv, 5.); vec3 R = reflect(-V, N); R.y = abs(R.y); vec3 re = reflet(wp + vec3(0., 0., 0.), R, .035);
	float br = pow(max(1. - abs(dot(normalize(vec3(p.x, 0., p.y) + 1e-4), V)), 0.), 3.) * length(p); float ec = smoothstep(.25, .9, o.b * (.55 + texture(fil, vec3(wp.xz * 3.3, TIME * .12)).r)); ec *= smoothstep(.35, .62, texture(fil, vec3(wp.xz * 7.1, TIME * .2)).r + o.b * .35); vec3 mousse = vec3(.34, .43, .47) * ec;
	ALBEDO = mix(fond, vec3(0.), clamp(f + ec * .7, 0., 1.)) + sortie(re * f * (1. - ec) + diffus * (1. - f) + mousse + vec3(.02, .10, .12) * br * .5);
}
