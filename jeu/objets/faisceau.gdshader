shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// Le faisceau du projecteur : de la lumiere dans la poussiere, plus visible quand on regarde vers la lentille.
uniform vec3 teinte = vec3(1.); uniform float force = 0.;
varying float k; varying vec3 wp; varying vec2 u;
float h(vec3 p) { return fract(sin(dot(p, vec3(41.3, 289.1, 127.7))) * 43758.5); }
float b(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; k = UV.y; u = UV; }
void fragment() { float n = b(wp * 3. + vec3(0., -TIME * .12, TIME * .09)) * .6 + b(wp * 7.5 - vec3(TIME * .15)) * .4; float e = smoothstep(0., .22, min(u.x, 1. - u.x)); ALBEDO = teinte * force * pow(1. - k, 1.7) * (.35 + .9 * n) * mix(1., e, .5) * smoothstep(.0, .05, k) * .10; }
