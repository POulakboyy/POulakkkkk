shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
uniform float pelage = 1.; uniform sampler2D motif : filter_linear_mipmap_anisotropic, repeat_enable; uniform int imprime = 0; uniform float fente = 0.; uniform float usure = 1.; uniform float grain = 17.;
varying flat ivec2 sl; varying vec2 mo; varying vec4 rp; varying vec3 wp; varying vec3 wn; varying vec4 la; varying vec4 lb; varying vec4 lc;
void vertex() {
	int k = int(CUSTOM1.x); sl = ivec2(k >> 19, (k >> 14) & 31); mo = vec2(float((k >> 7) & 127), float(k & 127)) / 127.; rp = CUSTOM0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 g = grille(wp); la = textureLod(so0, g, 0.); lb = textureLod(so1, g, 0.); lc = textureLod(so2, g, 0.);
}
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp), n = N; float ao = mo.y, me = 0., duvet = 0., ro, gl = 0.; vec3 al;
	if (sl.x == 6) {   // oeil : iris, pupille, anneau, veines legeres
		float an = mo.x * PI, x = rp.w / .02, y2 = max(sin(min(an, 1.57)) * sin(min(an, 1.57)) - x * x, 0.); float w = fwidth(an) + .012; float ri = .74, r = an / ri;
		float pu = fente > .5 ? length(vec2(x * 3.6, sqrt(y2) * 1.05)) : an; float fibre = texture(fil, vec3(atan(x, sqrt(y2)) * .9, r * .25, .3)).r;
		vec3 ir = pal[6].rgb * mix(.45, 1.9, smoothstep(.25, .85, r)) * (.7 + .9 * fibre) * (1. - .85 * smoothstep(.80, 1., r)); al = mix(pal[5].rgb * mix(vec3(1.), vec3(.86, .62, .56), smoothstep(1.1, 1.75, an)), ir, smoothstep(ri + w, ri - w, an)); al = mix(al, vec3(.002), smoothstep(.36 + w, .36 - w, pu)); ro = .06; gl = 1.;
	} else {
		float w = clamp(fwidth(mo.x) * .8, .02, .5); float k = smoothstep(.5 - w, .5 + w, mo.x); vec4 c = mix(pal[sl.x], pal[sl.y], k); int s = k > .5 ? sl.y : sl.x; al = c.rgb; ro = c.a;
		float loin = clamp(1. - length(fwidth(rp.xyz)) * 90., 0., 1.); float maille = clamp(1. - length(fwidth(rp.xyz)) * 620., 0., 1.); float g1 = texture(fil, rp.xyz * 9.).r, g2 = texture(fil, rp.xyz * 2.1 + .37).r;
		if (s < 3 || s == 26) { float px = smoothstep(.02, .10, length(fwidth(rp.xyz)) * grain); al *= mix(.96, mix(.52, .74, px) + mix(.45, .12, px) * texture(fil, rp.xyz * grain).r, min(rp.w * 220., 1.) * pelage); duvet = .5; }
		else if (s >= 12 && s <= 14) {   // coton : mailles fines, imprime hawaien
			if (imprime > 0 && s == 12) { vec2 u = abs(N.x) > 2. ? rp.zy : vec2(rp.x + sign(wn.z) * 0. + rp.z * .55, rp.y); vec3 q = texture(motif, u * 2.6).rgb; al = mix(al, pal[13].rgb * vec3(.32, .5, .3), q.r); al = mix(al, pal[13].rgb, q.g); al = mix(al, vec3(.85, .45, .08), q.b * .9); }
			vec2 u = vec2(rp.x + rp.z, rp.y) * 2100.; float ma = sin(u.x) * sin(u.y + sin(u.x) * 1.2); al *= 1. + maille * (.16 * ma) + (g2 - .3) * .16; n = normalize(N + maille * .10 * vec3(cos(u.x), cos(u.y), 0.)); duvet = .75;
		} else if (s == 15 || s == 16) {   // jean : sergé en diagonale, delave sur les aretes
			vec2 u = vec2(rp.x + rp.z * .8, rp.y); float se = sin((u.x + u.y) * 1500.) * maille; float de = smoothstep(.2, .7, g2) * .35 * usure; al = mix(al, al * 2.1 + .02, clamp(de + (1. - ao) * .15 + se * .16, 0., 1.)); al *= .92 + .22 * g1; duvet = .4;
		} else if (s == 21 || s == 22 || s == 20) { al *= .9 + .25 * g1 * loin; duvet = .5; }
		else if (s == 17 || s == 25) me = 1.;
		else if (s == 24) { gl = 1.; al *= .4; }
		else if (s == 3 || s == 9) { al *= .92 + .16 * g2; duvet = .25; }
		else if (s == 4) { n = normalize(N + (g1 - .3) * .25 * loin * vec3(1., -1., .5)); gl = .6; }
		else if (s == 18) { al *= .93 + .12 * g2; gl = .25; }
	}
	float nv = max(dot(n, V), 1e-3); float a2 = mix(ao * ao, ao, .5); vec3 e = irr(la, lb, lc, n) * a2; vec3 ew = irr(la, lb, lc, normalize(n + V * .35)) * a2;
	e += phares(wp, n) * .8; if (fete.w > .01) { vec3 bf = facettes(wp, n) * eclat; e = e * tamise() + bf; ew = ew * tamise() + bf; } vec3 f0 = mix(vec3(.04 + .02 * gl), al, me); vec2 f = brdf(ro, nv); vec3 R = reflect(-V, n); vec3 s = (reflet(wp, R, ro) * eclat + projecteur * pow(max(dot(R, normalize(projecteur_dir)), 0.), mix(240., 6., ro)) * mix(6., .4, ro)) * (f0 * f.x + f.y) * mix(.35, 1., ao) * (duvet > 0. ? .45 : 1.);
	vec3 bord = al * ew * duvet * pow(1. - nv, 2.5) * 1.6; vec3 c = al * (1. - me) * mix(e, ew, duvet * .4) + s + bord;
	if (sl.x == 6) { vec3 h = normalize((INV_VIEW_MATRIX * vec4(-.38, .62, .68, 0.)).xyz); vec3 h2 = normalize((INV_VIEW_MATRIX * vec4(.35, -.35, .87, 0.)).xyz); float ec = dot(irr(la, lb, lc, h), LUMI); c += ec * (smoothstep(.955, .972, dot(n, h)) * 1.6 + smoothstep(.975, .99, dot(n, h2)) * .22); }
	ALBEDO = sortie(c);
}
