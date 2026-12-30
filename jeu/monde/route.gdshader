shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/vallee.gdshaderinc"
// Routes et rues. UV : metres en travers, metres en long. COLOR : marquage, demi-largeur / 8, virage ; CUSTOM0 : 0 route ou chaussee de ville, 1 bordure, 2 trottoir, 3 pelouse
uniform sampler2DArray ta : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tb : filter_linear_mipmap_anisotropic, repeat_enable; uniform float ville = 0.; uniform float rx[6]; uniform float rz[5]; uniform sampler3D fil : filter_linear, repeat_enable;
varying vec3 wp; varying vec3 wm; varying vec3 wn; varying vec4 m; varying float g;
void vertex() { wm = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = NORMAL; m = COLOR; g = mod(CUSTOM0.x + .5, 16.) - .5; }
float ligne(float d, float l, float w) { return smoothstep(l + w, l, abs(d)) * min(l / max(w, l) * 1.5, 1.); }
void fragment() {
	vec3 n = normalize(wn); vec3 V = normalize(CAMERA_POSITION_WORLD - wp); float l = distance(wp, CAMERA_POSITION_WORLD); vec4 k = carte(wm.xz); vec2 u = ville > .5 ? wm.xz : UV; float mat = g > 2.5 ? 5. : (g > 1.5 ? 13. : (g > .5 ? 11. : 8.)); vec3 q = vec3(u / (g > 1.5 ? 2.2 : 2.6), mat); float lf = .5 * log2(max(dot(dFdx(u), dFdx(u)), dot(dFdy(u), dFdy(u))) * 1048576. + 1e-9);   // niveau de flou des grandes taches
	vec3 a = lin(texture(ta, q).rgb) * (g > 2.5 ? vec3(.85, .95, .75) : (g > .5 ? vec3(.80, .78, .74) : vec3(.62, .61, .59))); vec4 b = l < 130. ? texture(tb, q) : vec4(.5, .5, .72, .92); float ro = b.b; if (g < .5) a = mix(a, lin(textureLod(ta, vec3(u.yx / 7.9, 8.), lf - 2.98).rgb) * vec3(.62, .61, .59), .45); vec2 rn = (b.rg * 2. - 1.) * smoothstep(45., 10., l); float tache = textureLod(ta, vec3(u / 29., 8.), lf - 4.86).g; a *= .75 + tache * .55; float pe = 0., oe = 0.;
	if (g < .5) {
		vec2 f = fwidth(u);
		if (ville < .5) {
			float w = m.y * 8., au = abs(u.x); a = mix(a, vec3(.055, .045, .035), smoothstep(w + .12, w + .5, au)); a *= 1. - .28 * exp(-pow((abs(au - w * .5) - .78) / .24, 2.));   // ou passent les roues
			pe = ligne(au - w + .28, .06, f.x) * m.x; float pas = fract(u.y / 6.); float ti = mix(smoothstep(.0, .02, pas) * smoothstep(.52, .50, pas), 1., step(.32, m.z)); pe = max(pe, ligne(u.x, .06, f.x) * ti * m.x);
			vec2 c = vec2(u.x, (fract(u.y / 6. - .75) - .5) * 6.); oe = smoothstep(.09, .05, length(c * vec2(1., 1.))) * m.x * step(m.z, .32);   // catadioptres
		} else {
			float dx = 1e3, dz = 1e3, lx = 4.5, lz = 4.5; for (int i = 0; i < 6; i++) { float d = u.x - rx[i]; if (abs(d) < abs(dx)) { dx = d; lx = i == 2 ? 6.5 : 4.5; } } for (int i = 0; i < 5; i++) { float d = u.y - rz[i]; if (abs(d) < abs(dz)) { dz = d; lz = i == 2 ? 6.5 : 4.5; } }
			bool enx = abs(dx) < lx, enz = abs(dz) < lz; float t = enx ? dx : dz, s = enx ? u.y : u.x, lg = enx ? lx : lz, bo = enx ? abs(dz) - lz : abs(dx) - lx; float ft = enx ? f.x : f.y, fs = enx ? f.y : f.x;
			if (!(enx && enz)) { float pas = fract(s / 6.); pe = ligne(t, .07, ft) * smoothstep(.0, .02, pas) * smoothstep(.52, .50, pas) * step(9., bo); float za = fract(t / 1.); pe = max(pe, smoothstep(.0, .06, za) * smoothstep(.52, .46, za) * smoothstep(2.2, 2.3, bo) * smoothstep(5.3, 5.2, bo) * step(abs(t), lg - .5)); pe = max(pe, ligne(bo - 6.4, .17, fs) * step(.2, t * (enx ? sign(dz) : -sign(dx))) * step(abs(t), lg - .3)); if (lg > 6.) pe = max(pe, ligne(abs(t) - 3.3, .05, ft) * step(.5, fract(s / 4.)) * step(9., bo)); a *= 1. - .22 * exp(-pow((abs(abs(t) - lg * .5) - .78) / .26, 2.)); }
		}
		pe *= smoothstep(.10, .42, tache + b.a * .25); a = mix(a, vec3(.60, .59, .55), pe * .85); ro = mix(ro, .6, pe);
	}
	n = normalize(n + vec3(rn.x, 0., rn.y) * .35); float t = smoothstep(0., .25, k.a); vec3 la = SODIUM * (k.r * k.r * 4. * (1. - t) + k.a * k.a * 4.); vec3 ph = phares_(wp, n);
	la *= mix(air_c.w, 1., t); vec4 om = cache_(wm.xz); float so = air_c.g < .01 ? 0. : max(perce(om.rg, 0.), feuillage(om, ta, wm.xz, lf)) * (1. - t); vec3 e = oeil_(nuit_(soir(n))) * 2.3 * mix(1. - k.g * .40, .10, t) * b.a + air_c.rgb * so * max(dot(n, vers_soleil()), 0.) + la * .95 + ph * 1.2; vec3 c = a * e;
	float mou = air_a.w * (1. - t); float fl = mou * smoothstep(.46, .30, tache) * step(g, .5); float nv = max(dot(n, V), .02); float fr = .03 + .97 * pow(1. - nv, 5.); vec3 R = reflect(-V, normalize(mix(n, wn, .6 + fl * .4))); vec3 sp = mix(horizon(R), air_z.rgb, clamp(R.y * 2., 0., 1.)) * (1. - t) + la * vec3(1.2) * pow(max(R.y, 0.), 1.5); c = c * (1. - mou * .35) + sp * fr * mix(.22 * (1. - ro), .95, max(mou * .5, fl));
	c += oe * (ph * 9. + .02) + pe * ph * .9; ALBEDO = sortie(brume(jour(c), wp, CAMERA_POSITION_WORLD));
}
