// Boule a facettes : des taches de couleur tournent sur les murs, le sol et les gens. Presque gratuit : une seule tache est calculee par point.
global uniform vec4 fete;    // position de la boule, puissance
global uniform vec4 fete_b;  // angle, coup de la mesure, teinte, salle assombrie
global uniform vec4 ph0; global uniform vec4 pd0; global uniform vec4 ph1; global uniform vec4 pd1; global uniform vec4 ph2; global uniform vec4 pd2; global uniform vec4 ph3; global uniform vec4 pd3;   // phares : place et puissance, direction
vec3 phare(vec4 a, vec3 d, vec3 p, vec3 n) {
	vec3 v = p - a.xyz; float l = length(v) + 1e-3; v /= l; float c = dot(v, d); if (c < .5) return vec3(0.);
	return vec3(1., .85, .60) * a.w * (smoothstep(.80, .985, c) + .12 * smoothstep(.5, .9, c)) * (max(dot(n, -v), 0.) + .015) / (1. + l * l * .05);
}
vec3 phares_(vec3 p, vec3 n) {
	vec3 e = vec3(0.); if (ph0.w > .01) e += phare(ph0, pd0.xyz, p, n); if (ph1.w > .01) e += phare(ph1, pd1.xyz, p, n); if (ph2.w > .01) e += phare(ph2, pd2.xyz, p, n); if (ph3.w > .01) e += phare(ph3, pd3.xyz, p, n); return e;
}
bool dedans(vec3 p) { return abs(p.x) < 8.12 && abs(p.z) < 5.12; }
float hz(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453); }
vec3 facettes(vec3 p, vec3 n) {
	if (fete.w < .01) return vec3(0.);
	vec3 d = p - fete.xyz; float l = length(d) + 1e-3; d /= l; float el = asin(clamp(d.y, -1., 1.)) / PI * 15.; float r = floor(el); float nb = max(floor(26. * cos((r + .5) / 15. * PI)), 3.);
	float a = (atan(d.z, d.x) / TAU + fete_b.x * (mod(r, 2.) < .5 ? 1. : -.7)) * nb; vec2 q = vec2(fract(a) - .5, el - r - .5); vec2 id = vec2(mod(floor(a), nb), r); float h = hz(id + floor(fete_b.z));
	float t = smoothstep(.30, .16, max(abs(q.x), abs(q.y))) * step(.42, h); float w = fract(h * 7.3 + fete_b.z * .25); vec3 c = w < .3 ? vec3(1., .22, .42) : w < .55 ? vec3(.15, .65, 1.) : w < .8 ? vec3(1., .66, .18) : vec3(.35, 1., .55);
	return c * t * fete.w * max(dot(n, -d), 0.) * (7. / (1.2 + l * l * .22)) * (.55 + .75 * fete_b.y);
}
float tamise() { return 1. - fete_b.w * fete.w; }
