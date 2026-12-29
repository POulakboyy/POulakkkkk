shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// La toile du salon : l'image du projecteur d'un cote, son reflet plus sombre au travers de l'autre. Deroule : 0 remontee, 1 en place.
uniform sampler2D image : source_color, filter_linear_mipmap, repeat_disable; uniform float allume = 0.; uniform float neige = 0.; uniform vec2 curseur = vec2(-1.); uniform float clic = 0.; uniform float deroule = 0.; uniform float salle = .30; uniform vec2 taille = vec2(3.2, 1.8);
varying vec2 u; varying float f;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { u = UV; float bas = u.y * deroule; VERTEX.x += sin(TIME * .9 + u.x * 2.) * .006 * u.y * u.y; VERTEX.y = -bas * taille.y; f = VERTEX.y; }
void fragment() {
	vec2 q = vec2(u.x, u.y * deroule + 1. - deroule); bool dos = !FRONT_FACING; vec2 b = min(q, 1. - q) * taille; float bord = smoothstep(.034, .038, min(b.x, b.y));
	vec3 toile = vec3(.86, .83, .77) * salle * (.93 + .07 * sin(u.y * 900.) * smoothstep(.0009, .0002, fwidth(u.y)));
	vec2 v = (q * taille - .036) / (taille - .072); vec3 c = texture(image, v).rgb; vec2 r = v - .5; float n = h(floor(v * vec2(320., 180.)) + floor(TIME * 24.)); c = mix(c, vec3(.30, .34, .42) * (.35 + .65 * n), neige); c *= 1. - .22 * dot(r, r);
	if (curseur.x >= 0. && !dos) {   // une fleche dessinee au pinceau
		vec2 p = (v - curseur) * vec2(1.7778, 1.) * mix(34., 27., clic); float d = max(max(-p.x, p.x * .72 - p.y * 1.0), p.y * .82 + p.x * .52 - 1.0); d = min(d, max(abs(p.x - p.y * .42 - .10) - .10, max(.5 - p.y, p.y - 1.28))); float w = fwidth(d) + .02; c = mix(c, vec3(.02), smoothstep(.16 + w, .16 - w, d)); c = mix(c, vec3(1., .86, .55), smoothstep(w, -w, d)); }
	vec3 al = toile + c * allume * (dos ? .34 : 1.); al = mix(vec3(.012) + toile * .02, al, bord); ALBEDO = al;
}
