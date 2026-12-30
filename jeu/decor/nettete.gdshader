shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Derniere passe sur l'image 3D : les bords en escalier sont lisses dans leur sens, puis le detail est raffermi sans jamais deborder. Le HUD, dessine apres, n'est pas touche.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear; uniform float force = .5; uniform float pas = 1.;   // pas : taille d'un pixel 3D a l'ecran
float lu(vec3 c) { return dot(c, vec3(.30, .59, .11)); }
void fragment() {
	vec2 p = SCREEN_PIXEL_SIZE * pas; vec2 u = SCREEN_UV; vec3 m = textureLod(ecran, u, 0.).rgb, n = textureLod(ecran, u - vec2(0., p.y), 0.).rgb, s = textureLod(ecran, u + vec2(0., p.y), 0.).rgb, e = textureLod(ecran, u + vec2(p.x, 0.), 0.).rgb, w = textureLod(ecran, u - vec2(p.x, 0.), 0.).rgb;
	float lm = lu(m), ln = lu(n), ls = lu(s), le = lu(e), lw = lu(w); float hi = max(lm, max(max(ln, ls), max(le, lw))), lo = min(lm, min(min(ln, ls), min(le, lw))), ct = hi - lo; vec3 c = m;
	if (ct > max(.045, hi * .14)) {   // un bord : on moyenne le long de sa direction
		float nw = lu(textureLod(ecran, u - p, 0.).rgb), se = lu(textureLod(ecran, u + p, 0.).rgb), ne = lu(textureLod(ecran, u + vec2(p.x, -p.y), 0.).rgb), sw = lu(textureLod(ecran, u + vec2(-p.x, p.y), 0.).rgb);
		vec2 d = vec2(-((nw + ne) - (sw + se)), (nw + sw) - (ne + se)); float rd = 1. / (min(abs(d.x), abs(d.y)) + max((nw + ne + sw + se) * .03, .008)); d = clamp(d * rd, -6., 6.) * p;
		vec3 a = .5 * (textureLod(ecran, u - d * .1667, 0.).rgb + textureLod(ecran, u + d * .1667, 0.).rgb), b = a * .5 + .25 * (textureLod(ecran, u - d * .5, 0.).rgb + textureLod(ecran, u + d * .5, 0.).rgb); float lb = lu(b); float mi = min(lm, min(min(nw, ne), min(sw, se))), ma = max(lm, max(max(nw, ne), max(sw, se))); c = lb < mi || lb > ma ? a : b;
		float v[8] = {ln, ls, le, lw, nw, ne, sw, se}; float l1 = 9., l2 = 9.; for (int i = 0; i < 8; i++) { l2 = min(l2, max(l1, v[i])); l1 = min(l1, v[i]); }   // une miette sombre, seule ou a deux (pointe de feuille devant le ciel) : fondue dans ce qui l'entoure ; un fil a deux voisins sombres, il reste
		c = mix(c, max((n + s + e + w) * .25, c), smoothstep(.05, .14, l2 - lm) * .9);
	} else {   // un aplat ou une matiere : on raffermit, borne par les voisins
		vec3 mn = min(m, min(min(n, s), min(e, w))), mx = max(m, max(max(n, s), max(e, w))); vec3 k = sqrt(clamp(min(mn, 1. - mx) / max(mx, .001), 0., 1.)) * -mix(.08, .19, force); c = clamp((m + (n + s + e + w) * k) / (1. + 4. * k), mn * .92, mx * 1.08);
	}
	COLOR = vec4(c, 1.);
}
