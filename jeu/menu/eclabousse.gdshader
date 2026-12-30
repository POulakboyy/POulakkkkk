shader_type canvas_item;
#include "res://objets/oeuf.gdshaderinc"
// La meme chose, mais dans les yeux : on voit trouble au travers, et ca coule.
uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap;
uniform float graine = 0.; uniform float coule = 0.; uniform float genre_o = 0.; uniform float vie = 1.; uniform float taille = 1.;
void fragment() {
	vec2 p = (UV * 2. - 1.) * vec2(1.15, -1.15) / max(taille, .01); vec3 q = flaque(p, graine, coule); if (q.x < .01) discard; float a = smoothstep(.01, .10, q.x); vec2 pe = q.yz; float ro = 0.; vec3 fond = textureLod(ecran, SCREEN_UV - q.yz * vec2(.030, -.045), 3.2).rgb; vec3 al;
	if (genre_o < .5) {
		al = mix(fond * vec3(1.02, 1., .92) + .05, vec3(.95, .93, .86), mix(.42, .74, q.x)); vec2 y = p - vec2(.05 * sin(graine * 3.), .05 - coule * .20); y.y *= y.y < 0. ? 1. - min(coule * .35, .5) : 1.; float r = length(y) * (1. + .05 * sin(atan(y.y, y.x) * 3. + graine)); float k = smoothstep(.245, .235, r); al *= 1. - .22 * smoothstep(.33, .24, r) * (1. - k); al = mix(al, mix(vec3(.88, .47, .05), vec3(.99, .72, .16), smoothstep(.24, .07, r)), k); pe = mix(pe, y / .24 * smoothstep(.04, .24, r), k);
		for (int i = 0; i < 6; i++) { float n = graine * 7. + float(i); vec2 c = vec2(h1o(n) - .5, h1o(n + 4.) - .5) * 1.15; float b = h1o(n + 9.) * 6.3; vec2 u = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * (p - c); float t = .028 + .034 * h1o(n + 2.); float d = max(max(abs(u.x) * .9 + u.y * .5, -u.y), dot(u, vec2(-.5, .7))) - t; al *= 1. - .30 * smoothstep(.035, 0., d); float s = smoothstep(.005, -.005, d); al = mix(al, vec3(.90, .74, .58) * (1.05 + u.y * 1.6 - u.x) * (1. - .30 * smoothstep(-.014, 0., d)), s); pe = mix(pe, vec2(0.), s); }
	} else {
		float g = sin(p.x * 23. + graine + sin(p.y * 9.)) * sin(p.y * 19. - graine * 2.) * .5 + .5; al = mix(fond * vec3(.9, .16, .12), mix(vec3(.60, .06, .04), vec3(.86, .20, .12), g), mix(.45, .92, q.x)); pe += .30 * vec2(cos(p.x * 23. + graine), cos(p.y * 19. - graine * 2.)) * q.x;
		for (int i = 0; i < 14; i++) { float n = graine * 5. + float(i); vec2 c = (vec2(h1o(n), h1o(n + 3.)) - .5) * 1.1; float b = h1o(n + 8.) * 6.3; vec2 u = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * (p - c); float l = length(u * vec2(1., 1.7)); al *= 1. - .3 * smoothstep(.05, .03, l) * step(.3, q.x); float s = smoothstep(.034, .028, l) * step(.3, q.x); al = mix(al, vec3(.95, .80, .47) * (1. + u.y * 5.), s); }
	}
	vec3 N = normalize(vec3(pe * 1.25, 1.)); al *= .80 + .28 * dot(N, normalize(vec3(-.35, .75, .6))); float sp = pow(max(dot(N, normalize(vec3(-.32, .52, .85))), 0.), 70.) + .45 * pow(max(dot(N, normalize(vec3(.45, .30, .85))), 0.), 130.); al += vec3(1., .98, .93) * sp * .85; COLOR = vec4(al, a * vie);
}
