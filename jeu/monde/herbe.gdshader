shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_always, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/vallee.gdshaderinc"
// L'herbe, le ble, le colza en volume. Des carres de touffes poses par herbes.gd, chacune toujours au meme endroit de la carte ; la carte du relief donne leur hauteur, celle des champs ce qui pousse.
uniform sampler2DArray herbes : filter_linear_mipmap, repeat_disable; uniform sampler2D relief : filter_nearest, repeat_disable; uniform sampler2D terre : filter_nearest, repeat_disable; uniform float cote = 10.; uniform float portee = 20.; uniform float trou = 0.; uniform float taille = 1.;
varying vec3 e; varying vec3 br; varying flat float ca;
float hh(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec4 lire(ivec2 i) { return texelFetch(relief, clamp(i, ivec2(0), ivec2(2047)), 0); }
float ht(vec4 a) { return (a.r * 65280. + a.g * 255.) / 65535. * 600. - 100.; }
void vertex() {
	vec3 ori = MODEL_MATRIX[3].xyz; vec3 v0 = VERTEX - ori; float hv = v0.y; vec2 p = ori.xz + repere.xz; float dc = distance(p, CAMERA_POSITION_WORLD.xz + repere.xz); float q0 = smoothstep(portee, portee * .74, dc) * smoothstep(trou, trou + 3., dc);
	vec2 cel = floor(p / cote); float i = float(INSTANCE_ID); vec2 gr = vec2(i * .731 + cel.x * 3.17, i * .317 + cel.y * 5.71); float r2 = hh(gr + 3.); VERTEX = vec3(0., 1e6, 0.); vec3 wp; e = vec3(0.); br = vec3(0.); ca = 0.;
	if (r2 * .98 + .02 <= q0) {
	float r = hh(gr * 1.7), r3 = hh(gr * 1.3 + 9.); vec2 uv = (p - vec2(-2240., -2140.)) / 4200.; vec2 x = uv * 2048. - .5; ivec2 j = ivec2(floor(x)); vec2 f = fract(x); vec4 a00 = lire(j), a10 = lire(j + ivec2(1, 0)), a01 = lire(j + ivec2(0, 1)), a11 = lire(j + ivec2(1, 1));
	float y = mix(mix(ht(a00), ht(a10), f.x), mix(ht(a01), ht(a11), f.x), f.y); vec2 m = mix(mix(a00.ba, a10.ba, f.x), mix(a01.ba, a11.ba, f.x), f.y); if (m.x > .02) { vec4 te = textureLod(terre, uv, 0.), om = cache_(p); float ty = floor(te.r * 255. / 32. + .5), bo = te.b * 20., ro = om.b * 8.; if (bo < 1.7) ty = 0.;
	float H = .34, W = .55, q = m.x * smoothstep(.55, 1.5, ro + (r3 - .5) * .8), z = hh(floor(p * .22)); vec3 col = vec3(.60, .72, .46);
	if (ty < .5) { if (m.y > .35) { ca = 5.; H = .42; q *= step(r3, .42); col = vec3(.55, .62, .5); } else if (r3 > .95 - .26 * z * z && ro > 1.6) { ca = 1.; H = .68; W = .72; col = vec3(.27, .33, .17); } else H = mix(.20, .44, z) * (ro < 3. ? 1.25 : 1.); }
	else if (ty < 1.5) { H = .20; q *= .9; col = vec3(.58, .78, .44); } else if (ty < 2.5) { ca = 2.; H = .86; W = .80; col = vec3(.50, .47, .42); } else if (ty < 3.5) q = 0.; else if (ty < 4.5) { ca = 3.; H = 1.15; W = .9; col = vec3(.60, .62, .5); } else if (ty < 5.5) { q *= .35; ca = 1.; H = .16; W = .4; col = vec3(.85, .72, .5); } else { ca = 4.; H = .17; W = .32; col = vec3(.6, .8, .45); }
	q *= q0 * step(abs(uv.x - .5), .5) * step(abs(uv.y - .5), .5); float k = mix(.72, 1.22, r) * smoothstep(0., .4, q) * taille;
	if (r2 * .98 + .02 <= q && k > .01) {
	vec3 v = v0 * vec3(W * k, H * k, W * k); float t = TIME * 1.5 + p.x * .35 + p.y * .28; v.xz += (vec2(sin(t), cos(t * .7)) * .09 + vec2(sin(t * 3.3 + r * 9.), 0.) * .03) * hv * hv * H * (.7 + air_a.w); wp = vec3(p.x, y - .03, p.y) + v - repere.xyz; UV.x = r3 > .5 ? UV.x : 1. - UV.x;
	vec4 l = carte(p); vec3 S = vers_soleil(), V = normalize(CAMERA_POSITION_WORLD - wp); float so = air_c.g < .01 ? 0. : perce(om.rg, v.y); vec3 n = normalize(vec3(v.x * .5, .8, v.z * .5)); float pr = mix(.42, 1.12, hv); vec3 g = col * mix(vec3(.85, .95, .85), vec3(1.18, 1.05, .82), z * .6 + r * .4) * pr;
	e = (oeil_(nuit_(soir(n))) * 2.3 * mix(1., .6, l.g) + air_c.rgb * so * max(dot(n, S), .25) + SODIUM * air_c.w * l.r * l.r * 4. * .8 + phares_(wp, n) * 1.1) * g; vec3 tr = air_c.rgb * vec3(1., 1.05, .5) * so * pow(max(dot(-V, S), 0.), 3.) * .8 * g * hv; VERTEX = wp;
	e = (e + tr) * 2.2; vec3 mo = e * .14, vu = jour(mo); e *= dot(vu, vec3(1.)) / max(dot(mo, vec3(1.)), 1e-5); br = brume(vec3(0.), wp, CAMERA_POSITION_WORLD); vec3 bl = brume(vec3(1.), wp, CAMERA_POSITION_WORLD); e *= bl - br;   // l'air et l'oeil, une fois par sommet : par pixel il ne reste que deux lectures
	} } }
}
void fragment() {
	// dans la passe transparente, avec profondeur : le moteur calcule deux fois celle des decoupes, et l'ecart entre les deux laissait des points noirs. En prime les bords sont fondus.
	vec4 a = texture(herbes, vec3(UV, ca)); vec2 d = fwidth(UV * 512.); float al = a.a * (1. + max(log2(max(d.x, d.y)), 0.) * .30); al = clamp((al - .5) / max(fwidth(al), .02) + .5, 0., 1.); if (al < .3) discard; ALPHA = al; ALBEDO = sortie(lin(a.rgb) * e + br);
}
