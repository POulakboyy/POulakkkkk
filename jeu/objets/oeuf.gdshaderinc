// Une flaque d'oeuf ou de tomate : des gouttes qui se rejoignent. Rend l'epaisseur (0 au bord, 1 au plein) et la pente.
float h1o(float n) { return fract(sin(n * 91.345) * 47453.545); }
void goutte_o(vec2 p, vec2 c, float r, inout float f, inout vec2 g) { vec2 d = p - c; float q = dot(d, d) + .0004; float k = r * r / q; k *= k; f += k; g -= 4. * k * d / q; }
vec3 flaque(vec2 p, float n, float coule) {   // rayon utile : un peu moins de 1
	float f = 0.; vec2 g = vec2(0.); p += .035 * vec2(sin(p.y * 9. + n), sin(p.x * 11. + n * 1.7)); goutte_o(p * vec2(1., 1.08), vec2(0.), .46, f, g); goutte_o(p, vec2(.17 * cos(n), .15 * sin(n)), .36, f, g);
	for (int i = 0; i < 9; i++) {
		float a = (float(i) + h1o(n + float(i)) * .8) * .698 + n, l = mix(.30, .92, pow(h1o(n * 2.3 + float(i)), 1.6)); vec2 u = vec2(cos(a), sin(a)); float r = mix(.13, .055, l);
		goutte_o(p, u * l * .62, r * 1.05, f, g); goutte_o(p, u * l, r * (.8 + .5 * h1o(n + float(i) * 3.1)), f, g); if (l > .6) goutte_o(p, u * l * 1.0 + vec2(-u.y, u.x) * .10, r * .42, f, g);
		if (u.y < .25 && h1o(n * 5. + float(i)) > .35) { float b = clamp((u.y * l - p.y) / max(coule * (.4 + h1o(n + float(i) * 7.)), .001), 0., 1.); float L = coule * (.4 + h1o(n + float(i) * 7.)); goutte_o(p, vec2(u.x * l * .8, u.y * l - b * L), mix(.045, .075, b * b), f, g); }
	}
	float e = smoothstep(.85, 3.2, f); vec2 s = -g / (length(g) + .6) * (1. - e); return vec3(e, s);
}
