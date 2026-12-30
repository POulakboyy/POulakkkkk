shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/couleur.gdshaderinc"
// Le ciel : degrade de l'heure, soleil couchant, lune, etoiles, voie lactee, nuages eclaires par en dessous, etoiles filantes, montagnes au loin. Couleurs tenues par Ciel.
uniform sampler3D fil : filter_linear, repeat_enable; uniform float couvert = .45; uniform vec4 filante = vec4(0.);   // xyz : depart, w : avancee 0 a 1
float al(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float nu(vec2 p, float t) { return texture(fil, vec3(p, t)).r * .50 + texture(fil, vec3(p * 2.13 + .3, t * 1.7 + .2)).r * .27 + texture(fil, vec3(p * 4.7 + .7, t * 2.6)).r * .15 + texture(fil, vec3(p * 9.9, t * 4.)).r * .08; }
varying vec3 oeil;
void vertex() {   // un seul carre, tout au fond, dessine apres les solides et avant les halos et les herbes (surtout pas depth_draw_never : il passerait devant eux) : seuls les pixels ou l'on voit le ciel sont calcules
	POSITION = vec4(VERTEX.xy, -1., 1.); oeil = mat3(INV_VIEW_MATRIX) * (PROJECTION_MATRIX[3][3] > .5 ? vec3(0., 0., -1.) : vec3(VERTEX.x / PROJECTION_MATRIX[0][0], VERTEX.y / PROJECTION_MATRIX[1][1], -1.));
}
void fragment() {
	vec3 d = normalize(oeil); float y = max(d.y, 0.), nuit = air_s.w, t = TIME; vec3 s = normalize(air_s.xyz), hz = horizon(d);
	vec3 c = mix(hz, air_z.rgb, 1. - exp(-y * 4.6)); float sd = max(dot(d, s), 0.); c += air_g.rgb * (pow(sd, 6.) * .16 + pow(sd, 60.) * .7 + smoothstep(.99955, .99975, sd) * 9.) * smoothstep(-.02, .03, d.y);
	float ou = smoothstep(.02, .35, d.y);
	if (nuit > .02 && d.y > 0.) {   // etoiles : une par case, scintillement lent, plus une bande de lait
		for (int i = 0; i < 2; i++) { float e = i == 0 ? 85. : 190.; vec3 q = d * e, k = floor(q); float h = al(k + float(i) * 17.); if (h > (i == 0 ? .955 : .93)) { vec3 o = vec3(al(k + 3.), al(k + 7.), al(k + 11.)) * .6 + .2; float r = length(fract(q) - o); float m = smoothstep(.115, .0, r) * (i == 0 ? 1. : .45) * (.35 + 1.3 * al(k + 23.)) * (.8 + .2 * sin(t * (1.2 + h * 3.) + h * 90.)); c += mix(vec3(.7, .82, 1.), vec3(1., .84, .66), al(k + 31.)) * m * nuit * ou * .95; } }
		float v = dot(d, normalize(vec3(.45, .38, .81))); float b = exp(-v * v * 26.); c += vec3(.030, .034, .055) * b * (.3 + 1.6 * texture(fil, d * 2.3).r * texture(fil, d * 5.1).r * 2.) * nuit * ou;
		vec3 f0 = normalize(filante.xyz + 1e-4), fd = normalize(vec3(-.6, -.42, .3)); if (filante.w > 0. && filante.w < 1.) { vec3 te = normalize(f0 + fd * filante.w * .55); vec3 w = d - te; float a = dot(w, -fd); float r = length(w + fd * a); c += vec3(.9, .95, 1.) * smoothstep(.0022, .0, r) * smoothstep(.16, .0, a) * step(0., a) * 2.2 * sin(filante.w * 3.14); }
	}
	vec3 l = normalize(air_l.xyz); float ld = dot(d, l); if (ld > .9 && nuit > .01) {   // la lune, avec ses mers
		vec3 u = normalize(cross(l, vec3(0., 1., 0.))), w = cross(u, l); vec2 p = vec2(dot(d, u), dot(d, w)) / .026; float r = length(p); float ds = smoothstep(1., .94, r); float me = texture(fil, vec3(p * .16 + .3, .4)).r * .6 + texture(fil, vec3(p * .42, .1)).r * .4; float li = sqrt(max(1. - r * r, 0.)); c = mix(c, vec3(1.02, .98, .88) * mix(.55, 1.55, smoothstep(.36, .60, me)) * mix(.75, 1., li) * 1.3, ds * nuit); c += vec3(.30, .36, .50) * (pow(max(ld, 0.), 900.) * .5 + pow(max(ld, 0.), 60.) * .10) * nuit * (1. - ds); }
	if (d.y > .005) {   // deux nappes de nuages, l'une haute et filee, l'autre en paquets
		vec2 p = d.xz / (d.y + .13); float n = nu(p * .085 + t * .00042, t * .0011); float de = smoothstep(.60 - couvert * .30, .82 - couvert * .22, n); float n2 = nu(p * .085 + t * .00042 + s.xz * .018, t * .0011); float li = clamp((n - n2) * 5. + .45, 0., 1.); float fi = smoothstep(.45, .8, nu(vec2(p.x * .05, p.y * .16) + t * .0003, .7)) * .35;
		vec3 om = mix(air_z.rgb * 1.5 + hz * .16, air_h.rgb * .20, .35), cl = air_g.rgb * (.55 + 2.2 * pow(sd, 5.)) + hz * .55 + vec3(.05, .06, .09) * nuit * (.3 + max(ld, 0.)); vec3 co = mix(om, cl, li * li); float vo = smoothstep(.005, .11, d.y); c = mix(c, co, de * .94 * vo); c = mix(c, cl * .8 + hz * .2, fi * vo * (1. - de));
	}
	float az = atan(d.z, d.x), mo = .018 + .050 * texture(fil, vec3(az * .55, .31, .5)).r + .022 * texture(fil, vec3(az * 1.9, .13, .2)).r + .006 * texture(fil, vec3(az * 7., .53, .8)).r; mo *= smoothstep(-.80, -.35, normalize(d.xz + 1e-5).x); c = mix(c, hz * .72 + air_z.rgb * .2, smoothstep(mo + .003, mo - .003, d.y) * .75);   // montagnes au loin, sauf cote mer
	c = mix(c, hz * .92, smoothstep(.045, -.01, d.y)); c = mix(c, air_h.rgb * .55, air_a.w * .55); ALBEDO = sortie(c);
}
