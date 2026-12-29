shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/vallee.gdshaderinc"
// Tout ce qui est construit loin du quartier : immeubles, maisons, tunnel, glissieres, lampadaires. COLOR : teinte et hasard ; CUSTOM0 : nature, style (+8 : boutique), etages, facade
uniform sampler2DArray ta : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tb : filter_linear_mipmap_anisotropic, repeat_enable; uniform float pose = 0.;
varying vec3 wp; varying vec3 wm; varying vec3 wn; varying flat vec4 c0; varying flat vec4 c1; varying float hl;
void vertex() { mat4 M = MODEL_MATRIX; wp = (M * vec4(VERTEX, 1.)).xyz; wm = wp + repere.xyz; wn = normalize(mat3(M) * NORMAL); c0 = COLOR; float d = floor(CUSTOM0.x + .5); c1 = vec4(mod(d, 16.), mod(floor(d / 16.), 32.), mod(floor(d / 512.), 64.), floor(d / 32768.)); hl = VERTEX.y; }
float bande(float x, float a, float b, float w) { return smoothstep(a - w, a + w, x) * smoothstep(b + w, b - w, x); }
void fragment() {
	vec3 n = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float ge = c1.x, al = c0.a, l = distance(wp, CAMERA_POSITION_WORLD); vec3 mur = lin(c0.rgb); vec4 k = carte(wm.xz + n.xz * 1.6); float h = (ge < .5 || ge == 3.) ? UV.y : hl * pose; vec3 em = vec3(0.), a = mur; float ro = .85, spe = .04; vec2 rn = vec2(0.); float t = 0.;
	float ba = (ge < .5) ? exp(-max(UV.y - 3.5, 0.) / 4.5) : 1.; if (ge == 1. || ge == 2.) ba = clamp(exp(-(wm.y + 60.) / 6.), .12, 1.);
	if (ge < .5) {   // facades
		float st = mod(c1.y, 8.); bool bout = c1.y > 7.5; float bas = bout ? 4.2 : .3, et = st > 3.5 ? 2.9 : 3.1; vec2 f = vec2(UV.x / 3., (UV.y - bas) / et); vec2 id = floor(f), r = fract(f); vec2 w = fwidth(f); float fl = clamp(max(w.x, w.y) * 1.7 - .25, 0., 1.);
		float ma = st == 2. ? 6. : (st == 3. ? 10. : 8.); vec3 q = vec3(UV / (st == 2. ? 1.9 : 2.4), ma); a *= mix(vec3(1.), lin(texture(ta, q).rgb) * (st == 2. ? 3.2 : 2.1), .85); rn = (texture(tb, q).rg * 2. - 1.) * smoothstep(40., 8., l) * .8; a *= 1. - .35 * smoothstep(1.2, -.4, UV.y); if (st > 3.5 && UV.y < .14) { vec3 p2 = vec3(UV / 2.2, 12.); a = lin(texture(ta, p2).rgb) * .55; }   // le bas des murs est sali
		if (UV.y > bas && id.y < c1.z - (bout ? 1. : 0.) && id.y >= 0.) {
			vec2 b0 = vec2(.29, .26), b1 = vec2(.71, .80); if (st == 1.) { b0 = vec2(.14, .06); b1 = vec2(.86, .80); } else if (st == 3.) { b0 = vec2(.12, .30); b1 = vec2(.88, .82); } else if (st == 0.) { b0 = vec2(.30, .12); b1 = vec2(.70, .84); }
			float g = h1(vec3(id + 3., al * 917. + dot(n, vec3(3.1, 0., 7.7)))); float cad = bande(r.x, b0.x, b1.x, w.x) * bande(r.y, b0.y, b1.y, w.y), enc = bande(r.x, b0.x - .035, b1.x + .035, w.x) * bande(r.y, b0.y - .045, b1.y + .035, w.y); a = mix(a, vec3(.42, .39, .35), enc * (st == 2. || st == 0. || st == 4. ? .8 : .3)); 
			if (st == 0. || st == 4.) { float vo = bande(r.x, b0.x - .20, b0.x - .04, w.x) + bande(r.x, b1.x + .04, b1.x + .20, w.x); a = mix(a, lin(mix(vec3(.24, .38, .36), vec3(.46, .20, .16), step(.5, al))) * (.7 + .3 * step(.5, fract(r.y * 14.)) * (1. - fl)), vo * bande(r.y, b0.y, b1.y, w.y)); }   // volets
			float on = step(g, st > 3.5 ? .5 : .38); vec2 p = (r - b0) / (b1 - b0); vec3 lu = mix(vec3(1.0, .60, .27), h1(vec3(id.yx, al * 31.)) > .84 ? vec3(.55, .75, 1.) : vec3(1., .76, .46), h1(vec3(id.yx, al * 71.))) * (.35 + 1. * h1(vec3(id, al * 77.))); float ri = h1(vec3(id, al * 53.));
			vec2 pa = p + (V.xy - n.xy) * vec2(0.); float rid = (ri > .45 ? smoothstep(.34 * ri, .34 * ri - .03, min(p.x, 1. - p.x)) : 0.) * (.75 + .25 * sin(p.x * 70.)); float meu = step(p.y, .22 + .20 * step(.5, fract(p.x * 1.7 + ri * 7.))) * step(ri, .7); lu *= mix(1., .55, rid) * mix(1., .35, meu * (1. - rid)) * (.65 + .5 * p.y); float tv = step(.95, h1(vec3(id, al * 13.))); lu = mix(lu, vec3(.30, .48, 1.) * (.45 + .3 * sin(TIME * 7. + g * 90.) * sin(TIME * 3.1 + g * 50.)), tv);
			float cr = max(bande(p.x, .47, .53, w.x * 2.), st == 1. ? 0. : bande(p.y, .60, .645, w.y * 2.)); float vit = cad * (1. - cr * (1. - fl) * .9); vec3 R = reflect(-V, n); vec3 re = mix(horizon(R), air_z.rgb, clamp(R.y * 1.6 + .1, 0., 1.)) * (.06 + .7 * pow(1. - max(dot(n, V), 0.), 4.));
			a = mix(a, vec3(.35, .33, .30), cad * cr); a *= 1. - vit * (1. - fl * .6); em = (lu * vec3(1., .86, .70) * on * .95 + re) * vit * (1. - fl) + vec3(1., .66, .34) * .20 * fl * step(.12, al);
		} else if (bout && UV.y < 4.2 && c1.w > .5) {   // vitrines
			vec2 r2 = vec2(fract(UV.x / 3.), UV.y); float g = h1(vec3(floor(UV.x / 6.), al * 517., 2.)), w2 = fwidth(UV.x / 3.), w3 = fwidth(UV.y); float vi = bande(r2.x, .05, .95, w2) * bande(r2.y, .48, 3.05, w3); bool fer = g > .72; vec3 lu = mix(vec3(1., .74, .42), mix(vec3(.65, .85, 1.), vec3(1., .5, .62), step(.86, h1(vec3(al, g, 1.)))), step(.62, h1(vec3(al, g, 5.)))) * (.55 + .9 * smoothstep(.4, 3., r2.y));
			float et2 = step(fract(r2.y * 1.55 + .1), .10) + .55 * step(h1(vec3(floor(UV.x * 5.), floor(r2.y * 1.55 + .1), al * 99.)), .62) * step(fract(r2.y * 1.55 + .1), .62); lu *= mix(1., .38, min(et2, 1.) * smoothstep(60., 15., l)); vec3 rd = vec3(.20, .21, .23) * (.65 + .35 * step(.5, fract(r2.y * 7.)));
			a = mix(mix(a, lin(c0.gbr) * .35, .8), fer ? rd : vec3(.02), vi); em = fer ? vec3(0.) : lu * vec3(1., .9, .8) * vi * .8;
		}
	} else if (ge < 1.5) { vec3 q = vec3(UV / vec2(1.7, 1.7), 15.); a *= lin(texture(ta, q).rgb) * 3.4; rn = (texture(tb, q).rg * 2. - 1.) * smoothstep(40., 8., l); ro = .6;
	} else if (ge < 2.5) { a *= .82 * lin(texture(ta, vec3(UV / 2.4, 8.)).rgb) * 2.1;
	} else if (ge < 3.5) { em = mur * (.5 + 1.1 * al) * step(.3, al); a = vec3(.02);
	} else if (ge < 4.5) {   // lumineux : 1 ampoule, 2 enseigne, 3 catadioptre
		a = mur * .5; if (c1.y == 3.) em = vec3(0.); else em = mur * 1.9; if (c1.y == 2.) { vec2 p = UV; float o = h1(vec3(floor(p.x * 2.6), c1.z, 3.)); float le = step(.12, fract(p.x * 2.6)) * step(fract(p.x * 2.6), .84) * bande(p.y, .13, .50, .02) * step(.25, h1(vec3(floor(p * vec2(9., 7.)), c1.z))); em = mur * (.35 + 2.2 * le); }
	} else if (ge < 5.5) { vec3 q = vec3(UV / 2.6, 12.); a *= lin(texture(ta, q).rgb) * 2.2; rn = texture(tb, q).rg * 2. - 1.; if (c1.y < .5) t = 1.; ba = c1.y < .5 ? 1. : 1.;
	} else { ro = .35; spe = .5; }
	vec3 N = normalize(n + (abs(n.y) > .5 ? vec3(rn.x, 0., rn.y) : (abs(n.x) > abs(n.z) ? vec3(0., rn.y, rn.x) : vec3(rn.x, rn.y, 0.))) * .6); float tt = max(t, smoothstep(.0, .25, k.a) * step(5.5, ge)); vec3 ph = phares(wp, N); vec3 la = SODIUM * (k.r * k.r * 4. * ba * (1. - t) + k.a * k.a * 4. * step(t + tt, 2.));
	if (t > .5) { la = SODIUM * k.a * k.a * 4. * .8 + SODIUM * .05; }
	vec3 e = oeil_(soir(N)) * 1.9 * (1. - tt * .95) + la * (.55 + .35 * N.y) + ph * 1.1; vec3 c = a * e + em; vec3 R = reflect(-V, N); c += (mix(horizon(R), air_z.rgb, clamp(R.y * 1.6, 0., 1.)) * (1. - tt) + la * .6) * spe * (.15 + .85 * pow(1. - max(dot(N, V), 0.), 4.)) * (1. - ro);
	if (ge == 4. && c1.y == 3.) c += mur * ph * 14.; ALBEDO = sortie(brume(c, wp, CAMERA_POSITION_WORLD));
}
