// Personnages : un seul materiau. La lumiere de la piece est lue par sommet dans deux petites grilles.
shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D haut : filter_linear, repeat_disable; uniform sampler2D bas : filter_linear, repeat_disable;
// adoucit la teinte et les ecarts : on doit toujours reconnaitre ses potes
vec3 doux(vec3 l) { return pow(mix(l, vec3(dot(l, vec3(0.3, 0.55, 0.15))), 0.5) + 0.02, vec3(0.62)); }
varying vec3 lum; varying vec3 bord;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec2 g = vec2(w.x + 11.0, w.z + 17.0) / 22.0;
	vec3 h = textureLod(haut, g, 0.0).rgb; vec3 b = textureLod(bas, g, 0.0).rgb; h *= h * 4.0; b *= b * 4.0; h = doux(h); b = doux(b);
	vec3 cote = (textureLod(haut, g + n.xz * 0.07, 0.0).rgb); cote *= cote * 4.0; cote = doux(cote);
	float k = dot(n, vec3(0.30, 0.80, 0.52)) * 0.5 + 0.5; k *= k;
	lum = (mix(b * 0.9, h * 0.62 + cote * 0.45, k) + vec3(0.10, 0.09, 0.09)) * COLOR.a;
	bord = (h + cote) * 0.5 * COLOR.a + 0.03;
}
void fragment() {
	vec3 c = COLOR.rgb; c *= c * (c * 0.3 + 0.7);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); f *= f * f;
	c = c * lum * 2.6 + bord * f * 0.26;
	ALBEDO = c * (1.0 + c * 0.12) / (1.0 + c * 0.75);
}
