shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Une etape de l'equation des ondes. r : hauteur, g : hauteur d'avant, b : ecume. Les bords du bassin renvoient les ondes.
uniform sampler2D avant : filter_nearest, repeat_disable; uniform vec4 gouttes[10]; uniform int nb = 0; uniform vec2 taille = vec2(256., 124.);
void fragment() {
	vec2 t = 1. / taille; vec4 c = textureLod(avant, UV, 0.); vec2 m = t * .5, M = 1. - t * .5;
	float g = textureLod(avant, clamp(UV - vec2(t.x, 0.), m, M), 0.).r, d = textureLod(avant, clamp(UV + vec2(t.x, 0.), m, M), 0.).r, h = textureLod(avant, clamp(UV - vec2(0., t.y), m, M), 0.).r, b = textureLod(avant, clamp(UV + vec2(0., t.y), m, M), 0.).r;
	// vitesse des rides ~1,3 m/s ; le frottement mange vite les petites rides et laisse vivre la grande houle
	float lap = g + d + h + b - 4. * c.r, vit = c.r - c.g, vl = textureLod(avant, clamp(UV - vec2(t.x, 0.), m, M), 0.).g + textureLod(avant, clamp(UV + vec2(t.x, 0.), m, M), 0.).g + textureLod(avant, clamp(UV - vec2(0., t.y), m, M), 0.).g + textureLod(avant, clamp(UV + vec2(0., t.y), m, M), 0.).g - 4. * c.g;
	float n = c.r + vit * .9975 + lap * .30 + (lap - vl) * .055 - c.r * .0009; float e = max(c.b * .983 - .0008, 0.);
	for (int i = 0; i < nb; i++) { vec2 q = (UV - gouttes[i].xy) * vec2(10., 4.8); float r = length(q) / gouttes[i].z; n += gouttes[i].w * (1. - r * r * 2.) * exp(-r * r * 2.); e += abs(gouttes[i].w) * 4. * smoothstep(1.5, .4, r) * step(.02, abs(gouttes[i].w)); }
	vec2 bo = min(UV, 1. - UV) * vec2(10., 4.8); n *= mix(.982, 1., smoothstep(0., .35, min(bo.x, bo.y)));   // la goulotte avale une partie de la vague
	COLOR = vec4(clamp(n, -.35, .35), c.r, clamp(e, 0., 1.), 1.);
}
