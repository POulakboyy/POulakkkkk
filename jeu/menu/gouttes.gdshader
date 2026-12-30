shader_type canvas_item;
// De l'eau sur l'objectif : une nappe qui coule, puis des gouttes qui restent, glissent et sechent.
uniform sampler2D ecran : hint_screen_texture, filter_linear;
uniform float eau = 0.0; uniform float t = 0.0;
float h1(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
vec3 goutte(vec2 p, float n, float vit) {   // xy : la pente de la goutte, z : son epaisseur
	vec2 g = p * vec2(n * 1.8, n * .8); float c = h1(vec2(floor(g.x), n)); g.y -= t * vit * (.35 + c) + c * 7.; vec2 id = floor(g); vec2 q = fract(g) - .5; float r = h1(id + n); float vie = step(1. - eau * .75, r);
	vec2 o = vec2((h1(id + 3.1) - .5) * .5, (h1(id + 7.7) - .5) * .5); vec2 d = (q - o) * vec2(1., 2.25); float ta = .10 + .22 * h1(id + 1.3); float l = length(d); float k = smoothstep(ta, ta * .35, l) * vie; float tr = smoothstep(.07, .0, abs(d.x)) * smoothstep(-.05, .1, -d.y) * smoothstep(.9, .1, -d.y) * vie * .35 * step(.3, vit); return vec3(d * k / max(ta, .01), max(k, tr));
}
void fragment() {
	vec2 a = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.); vec2 p = UV * a; vec3 g = goutte(p, 5., .34) + goutte(p + 3.7, 9., .10) * .8 + goutte(p + 9.1, 17., .0) * .5;
	float nappe = smoothstep(.72, 1., eau); vec2 v = vec2(sin(p.y * 9. + t * 5. + sin(p.x * 13.)), cos(p.x * 11. - t * 7.)) * .010 * nappe; vec2 dec = g.xy * -.055 + v;
	vec3 c = texture(ecran, SCREEN_UV + dec).rgb; if (nappe > .01) c = mix(c, (c + texture(ecran, SCREEN_UV + dec + vec2(.004, .0)).rgb + texture(ecran, SCREEN_UV + dec - vec2(.004, .003)).rgb) / 3., nappe);
	float bord = clamp(g.z, 0., 1.); c *= 1. - .22 * bord * smoothstep(-.4, .9, -g.y); c += vec3(.55, .62, .68) * smoothstep(.55, .95, bord) * smoothstep(.25, .6, g.y * -1. + g.x * -.6) * .35; COLOR = vec4(c, clamp(max(bord * 3., nappe), 0., 1.));
}
