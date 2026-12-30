// Matieres photographiees + lumiere calculee (couleur et direction) + reflets. Commun aux murs et aux objets.
#include "lumiere.gdshaderinc"
uniform sampler2DArray ta : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tb : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relief = 1.0; uniform vec4 nuance[32];   // par matiere : teinte et saturation
 uniform sampler2D caust : filter_linear_mipmap, repeat_enable; uniform sampler2D ondes : filter_linear, repeat_disable;
uniform vec4 ech_a[6]; uniform vec4 ech_b[6];   // couleurs choisies par le maitre de maison : d'origine -> choisie (w : part de couleur gardee a la matiere)
varying flat vec4 cl; varying vec3 wp; varying vec3 wn; varying vec4 wt; varying float emis;
vec4 matiere(float p) { int k = int(p); return vec4(float(k >> 19), float((k >> 12) & 127) / 127., float((k >> 7) & 31) / 31., float(k & 127) / 127.); }   // couche, rugosite, metal, saturation
float repeindre(inout vec4 c) { float garde = 1.; for (int i = 0; i < 6; i++) { vec3 d = abs(c.rgb - ech_a[i].rgb); if (ech_a[i].w > .5 && max(d.r, max(d.g, d.b)) < .006) { c.rgb = ech_b[i].rgb; garde = ech_b[i].w; } } return garde; }
vec3 eclairer(vec2 uv, vec3 teinte, vec3 e0, vec2 g, vec3 N, vec3 oeil, out float alpha) {
	vec3 k = vec3(uv, cl.x); vec4 a = texture(ta, k), b = texture(tb, k); alpha = a.a; a.rgb = lin(a.rgb);
	vec4 nu = nuance[int(cl.x + .5)]; vec3 al = mix(vec3(dot(a.rgb, LUM)), a.rgb, cl.w * nu.a) * teinte; al = mix(vec3(dot(al, LUM)), al, nu.a) * nu.rgb; vec2 r = (b.rg * 2. - 1.) * relief; vec3 T = normalize(wt.xyz - N * dot(N, wt.xyz)), B = cross(N, T) * wt.w;
	vec3 n = normalize(N * sqrt(max(1. - dot(r, r), .05)) + T * r.x + B * r.y);
	vec3 U = normalize(cross(N, vec3(.31, .38, -.87))), W = cross(N, U); vec3 D = normalize(N * .75 + U * g.x + W * g.y + vec3(0., .12, 0.)); float dl = clamp(length(g) * .8 + .35, 0., 1.);
	float o = ombres(wp, N, D, dl); vec3 e = e0 * max(1. + dot(g, vec2(dot(n, U), dot(n, W))) * 1.15, .12) * o;
	if (wp.y < -.14 && wp.z < -8.9 && wp.z > -13.9 && abs(wp.x) < 5.1) {   // sous l'eau : lumiere concentree par les vagues
		vec2 q = wp.xz + wp.y * N.xz * .8; vec2 z = clamp(vec2((q.x + 5.) / 10., (q.y + 13.8) / 4.8), .01, .99); vec2 h = vec2(.0117, .0242); float la = textureLod(ondes, z + vec2(h.x, 0.), 0.).r + textureLod(ondes, z - vec2(h.x, 0.), 0.).r + textureLod(ondes, z + vec2(0., h.y), 0.).r + textureLod(ondes, z - vec2(0., h.y), 0.).r - 4. * textureLod(ondes, z, 0.).r;
		vec3 c1 = texture(caust, q / 2.4 + TIME * vec2(.021, .013)).rgb, c2 = texture(caust, q.yx / 1.9 - TIME * vec2(.017, -.024)).rgb; vec3 ca = min(c1 * c1, c2 * c2) * 4.5; e *= .55 + ca * 1.35 + clamp(-la * 14., -.4, 2.2);
	}
	bool de = dedans(wp); e = oeil_(e * (de ? tamise() : 1.) + phares(wp, n) * mix(1., o, .6)); if (fete.w > .01 && wp.z > -9. && wp.z < 5.2 && abs(wp.x) < 11.) e += facettes(wp, n) * o; vec3 V = normalize(oeil - wp); float nv = max(dot(n, V), 1e-3), ro = max(clamp(b.b * cl.y, .05, 1.), cl.x < 21. && cl.z < .5 ? .2 : .05), me = cl.z > .995 ? b.a : cl.z;
	vec3 f0 = mix(vec3(.04), al, me); vec2 f = brdf(ro, nv); vec3 R = reflect(-V, normalize(mix(N, n, .45))); float so = clamp(dot(e, LUM) * 5. + .3, 0., 1.);
	vec3 s = oeil_c(reflet(wp, R, ro)) * (f0 * f.x + f.y) * mix(so, 1., .25) * mix(1., o, .5);
	return de ? al * (1. - me) * e + s : jour(al * (1. - me) * e + s);
}
