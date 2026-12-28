shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "vallee.gdshaderinc"
// Maisons et immeubles de la vallee : fenetres allumees au hasard, qui se fondent en lueur au loin au lieu de scintiller. INSTANCE_CUSTOM : graine, part allumee, etage (m), toit
varying vec3 wp; varying vec3 wn; varying vec3 lp; varying flat vec4 q; varying flat vec3 mur; varying flat vec3 t;
void vertex() { q = INSTANCE_CUSTOM; t = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * t; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * (NORMAL / (t * t))); mur = pow(COLOR.rgb, vec3(2.2)); }
void fragment() {
	vec3 n = normalize(wn); vec3 e = soir(n); bool toit = n.y > .25; vec3 a = toit ? vec3(.075, .05, .05) : mur; vec3 c = a * oeil_(e) * 1.5; float bas = exp(-max(lp.y + (q.w > .5 ? 0. : 0.), 0.) / 7.); c += mur * vec3(1., .52, .2) * bas * (toit ? .0 : .75);
	if (!toit && lp.y > .4) {
		bool x = abs(dot(n, normalize(MODEL_MATRIX[0].xyz))) > .5; float u = x ? lp.z + t.z * .5 : lp.x + t.x * .5; float larg = x ? t.z : t.x; float nb = max(floor(larg / q.z), 1.); vec2 f = vec2(u / larg * nb, lp.y / 3.); vec2 k = floor(f), r = fract(f);
		float g = h1(vec3(k, q.x * 917. + (x ? 7. : 0.) + sign(dot(n, vec3(1., 0., .7))) * 3.)); float on = step(g, q.y); vec2 w = fwidth(f); float fl = clamp(max(w.x, w.y) * 1.6 - .25, 0., 1.);
		vec2 m = smoothstep(vec2(.24, .28) - w, vec2(.24, .28) + w, r) * smoothstep(vec2(.76, .80) + w, vec2(.76, .80) - w, r); float cad = m.x * m.y; float cr = smoothstep(.03, .0, abs(r.x - .5) - .012) * (1. - fl);
		vec3 lu = mix(vec3(1.0, .60, .26), g / max(q.y, .01) > .82 ? vec3(.55, .78, 1.) : vec3(1., .78, .50), h1(vec3(k.yx, q.x * 31.))) * (.35 + 1.3 * h1(vec3(k, q.x * 77.)));
		float tv = step(.93, h1(vec3(k, q.x * 13.))); lu = mix(lu, vec3(.35, .55, 1.) * (.5 + .35 * sin(TIME * 7. + g * 90.) * sin(TIME * 3.1 + g * 50.)), tv);
		c = mix(c, vec3(.018, .02, .035) + lu * on * 1.7 * (1. - cr * .8), cad * (1. - fl)); c += vec3(1., .68, .36) * q.y * .30 * fl;
	}
	ALBEDO = sortie(brume(c, wp, CAMERA_POSITION_WORLD));
}
