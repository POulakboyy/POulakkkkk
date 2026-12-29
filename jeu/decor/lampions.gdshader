shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// Lampes lointaines et phares : un vrai rond doux, jamais plus petit que deux pixels et demi, donc jamais de points carres qui clignotent.
// INSTANCE_CUSTOM : trajet (xyz en metres) et periode ; immobile si periode = 0
global uniform vec4 air_c; uniform float solaire = 0.;   // solaire : eteint en plein jour
varying vec2 q; varying vec3 c;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float t = length(MODEL_MATRIX[0].xyz); vec4 k = INSTANCE_CUSTOM; float v = 1.;
	if (k.w > 0.) { float a = fract(TIME / k.w + o.x * .017 + o.z * .013); o += k.xyz * a; v = smoothstep(0., .04, a) * smoothstep(1., .96, a); }
	vec4 p = VIEW_MATRIX * vec4(o, 1.); float l = -p.z; float px = l * 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y); float r = max(t, px * 2.3); float e = min((t * t) / (r * r) * 1.0, 1.); p.xy += VERTEX.xy * 2. * r * 3.4; POSITION = PROJECTION_MATRIX * p; q = VERTEX.xy * 2.;
	float br = exp(-max(l - 40., 0.) / 1500.); c = COLOR.rgb * v * br * mix(1.5, 2.4, sqrt(e)) * (.94 + .06 * sin(TIME * 2.3 + o.x)); if (l < .5) c = vec3(0.); c *= mix(1., air_c.w, solaire);
}
void fragment() { float r = length(q); float a = exp(-r * r * 16.) * 1.5 + .16 * pow(max(1. - r, 0.), 2.); ALBEDO = c * a; }
