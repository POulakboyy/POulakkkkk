shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
// Une gerbe : chaque etincelle connait sa vitesse, tout le reste se calcule. COLOR = teinte, INSTANCE_CUSTOM = direction, retard
uniform float age = 0.; uniform float force = 14.; uniform float grain = .5; uniform float duree = 2.6; uniform float frein = 2.1; varying vec4 co; varying vec2 u;
void vertex() {
	float t = max(age - INSTANCE_CUSTOM.w * .25, 0.), k = (1. - exp(-frein * t)) / frein; vec3 d = INSTANCE_CUSTOM.xyz; vec3 o = d * force * k - vec3(0., 1.6 * t * t, 0.); vec3 v = d * exp(-frein * t) * force - vec3(0., 3.2 * t, 0.);
	vec4 c = VIEW_MATRIX * vec4((MODEL_MATRIX * vec4(o, 1.)).xyz, 1.); vec2 a = normalize((VIEW_MATRIX * vec4(v, 0.)).xy + vec2(1e-4)); float l = 1. + clamp(length(v) * .42, 0., 7.), m = max(grain, -c.z * .0022); vec2 q = VERTEX.xy * vec2(m, m * l); c.xy += vec2(a.y, -a.x) * q.x + a * q.y; POSITION = PROJECTION_MATRIX * c;
	float f = clamp(1. - t / duree, 0., 1.), sc = mix(1., .35 + .65 * step(.5, fract(INSTANCE_CUSTOM.w * 37. + t * 9.)), smoothstep(.55, .9, t / duree)); co = vec4(mix(COLOR.rgb, vec3(1., .93, .8), exp(-t * 5.)), f * f * sc * step(.001, age)); u = UV * 2. - 1.;
}
void fragment() { float r = dot(u, u); ALBEDO = co.rgb * (exp(-r * 4.) * 2.2 + exp(-r * 22.) * 5.) * co.a * (1. - smoothstep(.7, 1., r)); }
