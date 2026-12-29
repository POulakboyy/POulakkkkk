shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled, blend_mix, depth_draw_never;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
#include "res://objets/oeuf.gdshaderinc"
// Un oeuf ou une tomate ecrase : le blanc translucide, le jaune qui bombe, la coquille ; la pulpe et les pepins.
uniform float graine = 0.; uniform float coule = 0.; uniform float genre_o = 0.; uniform float vie = 1.;
varying vec3 wp; varying vec3 wn; varying vec3 wt; varying vec4 la; varying vec4 lb; varying vec4 lc;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wt = normalize(mat3(MODEL_MATRIX) * vec3(1., 0., 0.)); vec4 s_a, s_b, s_c; sondes(wp, s_a, s_b, s_c); la = s_a; lb = s_b; lc = s_c; }
void fragment() {
	vec2 p = UV; vec3 q = flaque(p, graine, coule); if (q.x < .02) discard; float a = smoothstep(.02, .16, q.x), ro = .10; vec3 al; vec2 pe = q.yz * 1.1;
	if (genre_o < .5) {
		al = mix(vec3(.80, .76, .62), vec3(.90, .88, .80), q.x); a *= mix(.62, .86, q.x); vec2 y = p - vec2(.07 * sin(graine * 3.), .04 - coule * .12); y.y *= y.y < 0. ? 1. - coule * .35 : 1.; float r = length(y) * (1. + .07 * sin(atan(y.y, y.x) * 3. + graine)); float k = smoothstep(.24, .222, r); al = mix(al, mix(vec3(.78, .27, .012), vec3(.93, .45, .025), smoothstep(.24, .09, r)), k); pe = mix(pe, y / .24 * .85 * smoothstep(0., .23, r), k); a = max(a, k);
		for (int i = 0; i < 5; i++) { float n = graine * 7. + float(i); vec2 c = vec2(h1o(n) - .5, h1o(n + 4.) - .5) * 1.05; float b = h1o(n + 9.) * 6.3; vec2 u = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * (p - c); float t = .034 + .036 * h1o(n + 2.); float d = max(max(abs(u.x) * .9 + u.y * .5, -u.y), dot(u, vec2(-.5, .7))) - t; float s = smoothstep(.006, -.006, d); al = mix(al, vec3(.74, .49, .31) * (1. - .35 * smoothstep(-.02, 0., d)), s); pe = mix(pe, u * 3., s); a = max(a, s); ro = mix(ro, .55, s); }
	} else {
		float g = sin(p.x * 31. + graine) * sin(p.y * 27. - graine * 2.) * .5 + .5; al = mix(vec3(.40, .016, .008), vec3(.66, .045, .02), q.x * .6 + g * .4); pe += .22 * vec2(cos(p.x * 31. + graine), cos(p.y * 27. - graine * 2.)) * q.x; a *= .93;
		for (int i = 0; i < 12; i++) { float n = graine * 5. + float(i); vec2 c = (vec2(h1o(n), h1o(n + 3.)) - .5) * 1.0; float b = h1o(n + 8.) * 6.3; vec2 u = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * (p - c); float s = smoothstep(.036, .028, length(u * vec2(1., 1.7))) * step(.3, q.x); al = mix(al, vec3(.78, .52, .20), s); pe = mix(pe, u * 14., s); }
	}
	vec3 N0 = normalize(wn), T = normalize(wt - N0 * dot(wt, N0)), B = cross(N0, T); vec3 N = normalize(N0 + T * pe.x + B * pe.y), V = normalize(CAMERA_POSITION_WORLD - wp); float nv = max(dot(N, V), 1e-3); vec3 e = irr(la, lb, lc, N) + phares(wp, N) * .8; vec2 f = brdf(ro, nv);
	ALBEDO = sortie(al * e + reflet(wp, reflect(-V, N), ro) * eclat * (.045 * f.x + f.y) * 1.3); ALPHA = a * vie;
}
