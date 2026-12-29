shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/vallee.gdshaderinc"
// Le sol de la grande carte. COLOR : roche, sable, sous-bois, culture
uniform sampler2DArray ta : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tt : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tu : filter_linear_mipmap_anisotropic, repeat_enable; uniform float herbe = 22.; uniform float loin = 0.;
varying vec3 wp; varying vec3 wm; varying vec3 wn; varying vec4 m;
void vertex() { wm = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = NORMAL; m = COLOR; }
void fragment() {
	vec3 n = normalize(wn); vec2 u = wm.xz; float l = distance(wp, CAMERA_POSITION_WORLD); vec4 k = carte(u); vec2 rn = vec2(0.); float ao = 1.;
	float va = texture(ta, vec3(u / 47., herbe)).g, vb = texture(ta, vec3(u.yx / 171., herbe)).g;
	vec3 g = lin(mix(texture(ta, vec3(u / 2.6, herbe)).rgb, texture(ta, vec3(u.yx / 11.3, herbe)).rgb, .5)); vec3 a = g * mix(vec3(.50, .66, .30), vec3(.95, .92, .52), smoothstep(.15, .6, va + (vb - .3) * 1.2));
	float w = smoothstep(.35, .62, m.z + (va - .35) * .9); if (w > .01) { vec3 c = vec3(u / 3.3, 2.); a = mix(a, mix(lin(texture(tt, c).rgb) * vec3(.95, 1.35, 1.35), g * vec3(.55, .85, .40), smoothstep(.2, .45, va) * .75), w); if (l < 60.) { vec4 b = texture(tu, c); rn = mix(rn, b.rg * 2. - 1., w); ao = mix(ao, b.a, w); } }
	w = smoothstep(.45, .6, m.w); if (w > .01) {   // les champs : des parcelles, chacune son sens et sa culture, une bande d'herbe entre elles
		vec2 b0 = floor(u / 420.); float ro = (h1(vec3(b0, 4.)) - .5) * 1.6; vec2 v = mat2(vec2(cos(ro), sin(ro)), vec2(-sin(ro), cos(ro))) * u + 900.; vec2 ta_ = vec2(118., 74.), id2 = floor(v / ta_), f = abs(fract(v / ta_) - .5) * ta_; float bo = min(ta_.x * .5 - f.x, ta_.y * .5 - f.y); w *= smoothstep(1.2, 2.2, bo) * smoothstep(3., 7., min(210. - abs(u.x - b0.x * 420. - 210.), 210. - abs(u.y - b0.y * 420. - 210.)));
		float id = h1(vec3(id2, 9.)); v = h1(vec3(id2, 2.)) > .5 ? v.yx : v; vec3 c = lin(texture(tt, vec3(v / 9., 3.)).rgb); vec3 ble = vec3(.40, .30, .10) * (.35 + 1.1 * texture(ta, vec3(v / vec2(1.1, 5.), herbe)).g); a = mix(a, id < .4 ? c * 1.1 : (id < .72 ? ble : g * vec3(.55, .95, .28)), w); }
	w = smoothstep(.3, .6, m.y + (vb - .35) * .3); if (w > .01) { vec3 c = vec3(u / 4., 1.); a = mix(a, lin(texture(tt, c).rgb) * mix(.9, .55, smoothstep(.49, .53, k.b)), w); if (l < 60.) rn = mix(rn, (texture(tu, c).rg * 2. - 1.) * .6, w); }
	w = smoothstep(.35, .55, m.x + (va - .35) * .5); if (w > .01) {   // la roche, posee par les cotes
		vec3 q = abs(n); q = pow(q, vec3(4.)); q /= q.x + q.y + q.z; vec3 r = texture(tt, vec3(wm.zy / 7., 0.)).rgb * q.x + texture(tt, vec3(u / 7., 0.)).rgb * q.y + texture(tt, vec3(wm.xy / 7., 0.)).rgb * q.z; a = mix(a, lin(r) * vec3(.60, .60, .58), w); if (l < 90.) { rn = mix(rn, (texture(tu, vec3(q.x > q.z ? wm.zy : wm.xy, 0.) / vec3(7., 7., 1.)).rg * 2. - 1.) * .9, w); } }
	n = normalize(n + vec3(rn.x, 0., rn.y) * .8 * smoothstep(70., 20., l)); float mo = air_a.w * (1. - m.x); a *= 1. - mo * .35;
	vec3 e = oeil_(soir(n)) * 2.1 * mix(1., .66, k.g) * ao + SODIUM * k.r * k.r * 4. * .95 * max(n.y, 0.); e += phares(wp, n) * 1.2; ALBEDO = sortie(brume(a * e, wp, CAMERA_POSITION_WORLD));
}
