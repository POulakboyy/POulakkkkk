shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
// Un jet de feu : le maillage est un cone le long de Y, de 0 a 1 ; tout se dechire en avancant.
uniform float force = 1.;
varying vec3 lp; varying vec3 vn;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float br(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1., 0.)), f.x), mix(h2(i + vec2(0., 1.)), h2(i + vec2(1., 1.)), f.x), f.y); }
void vertex() { lp = VERTEX; float t = TIME * 9.; VERTEX.xz += vec2(sin(t + VERTEX.y * 7.), cos(t * 1.3 + VERTEX.y * 6.)) * .05 * VERTEX.y; vn = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.)).xyz); }
void fragment() {
	float a = atan(lp.z, lp.x) / TAU * 6., y = lp.y; float n = br(vec2(a * 1.5, y * 4. - TIME * 9.)) * .6 + br(vec2(a * 3. + 7., y * 9. - TIME * 15.)) * .4;
	float bord = smoothstep(.05, .75, abs(vn.z)); float d = bord * smoothstep(.80, .22, y + (n - .5) * .8) * smoothstep(-.02, .06, y); d *= force;
	float chaud = clamp(d * 1.5 - y * .8 + n * .25, 0., 1.); vec3 c = mix(vec3(.75, .09, .01), mix(vec3(1., .38, .04), vec3(1., .86, .45), smoothstep(.45, 1., chaud)), smoothstep(.05, .55, chaud)); ALBEDO = c * d * 1.25; ALPHA = 1.;
}
