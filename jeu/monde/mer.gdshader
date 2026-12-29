shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/vallee.gdshaderinc"
// La mer et le lac : houle, chemin de lumiere sous le couchant et sous la lune, ecume qui va et vient sur le sable.
uniform sampler2D houle : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler3D fil : filter_linear, repeat_enable; uniform float calme = 0.;
varying vec3 wp; varying vec3 wm;
void vertex() { wm = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec2 u = wm.xz; float l = distance(wp, CAMERA_POSITION_WORLD); vec3 V = (CAMERA_POSITION_WORLD - wp) / l; float t = TIME;
	vec2 a = (texture(houle, u / 7.3 + vec2(t * .021, t * .013)).rg + texture(houle, u.yx / 19. - vec2(t * .009, -t * .012)).gr + texture(houle, u / 61. + vec2(t * .004, 0.)).rg - 1.5) * mix(.55, .22, calme); a *= mix(1., .45, smoothstep(60., 900., l));
	vec3 N = normalize(vec3(-a.x, 1., -a.y)); float nv = max(dot(N, V), .02); float f = .02 + .98 * pow(1. - nv, 5.); vec3 R = reflect(-V, N); R.y = abs(R.y);
	float el = clamp(R.y, 0., 1.); vec3 re = mix(horizon(R), air_z.rgb, 1. - exp(-el * 5.)); vec3 s = normalize(vec3(air_s.x, .06, air_s.z)); re += air_g.rgb * (pow(max(dot(R, s), 0.), 90.) * 3.2 + pow(max(dot(R, s), 0.), 12.) * .5); re += vec3(.55, .65, .80) * pow(max(dot(R, air_l.xyz), 0.), 260.) * 6. * air_s.w;
	float pr = (carte(u).b - .5) * 24. + (texture(fil, vec3(u / 23., t * .02)).r - .5) * .8; vec3 fd = mix(vec3(.10, .115, .085), vec3(.006, .020, .026), smoothstep(0., 5., pr)); vec3 c = fd * oeil_(nuit_(soir(vec3(0., 1., 0.)))) * 5. + re * f;
	float v = pr * 1.1 + t * .33 + texture(fil, vec3(u / 37., .3)).r * 3.; float cr = fract(v); float on = smoothstep(.0, .06, cr) * smoothstep(.55, .06, cr) * smoothstep(2.6, .4, pr) + smoothstep(.35, .0, pr); float de = texture(fil, vec3(u / 1.7, t * .07)).r * .6 + texture(fil, vec3(u / .61, t * .1)).r * .4; float ec = smoothstep(.62 - on * .40, .80 - on * .30, de) * clamp(on * 1.4, 0., 1.) * (1. - calme * .75);
	c = mix(c, vec3(.75, .80, .82) * oeil_(nuit_(soir(vec3(0., 1., 0.)))) * 2.4, ec); c += phares_(wp, vec3(0., 1., 0.)) * .06; ALBEDO = sortie(brume(c, wp, CAMERA_POSITION_WORLD));
}
