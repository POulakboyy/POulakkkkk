// Piscine : le fond et les parois sont calcules dans le shader (rayon refracte dans une boite), donc une seule surface a dessiner.
shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable; uniform sampler2D caustique : filter_linear_mipmap, repeat_enable; uniform samplerCube reflet : source_color, filter_linear_mipmap;
uniform vec3 bmin = vec3(-4.95, -1.45, -13.75); uniform vec3 bmax = vec3(4.95, -0.13, -9.05);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec2 p = wp.xz; float loin = length(wp - CAMERA_POSITION_WORLD);
	vec2 a = texture(vagues, p * 0.16 + vec2(0.013, 0.009) * TIME).xy + texture(vagues, p.yx * 0.29 - vec2(0.017, -0.012) * TIME).xy - 1.0;
	vec3 n = normalize(vec3(a.x, 11.0 + loin * 0.5, a.y)); vec3 nr = normalize(vec3(a.x, 15.0, a.y));
	vec3 t = refract(v, nr, 0.752); vec3 m = max((bmin - wp) / t, (bmax - wp) / t); m.y = (bmin.y - wp.y) / min(t.y, -0.05); float d = min(min(m.x, m.z), m.y);
	vec3 q = wp + t * d; vec3 mur = step(m, vec3(d + 0.0005)); vec2 uv = mur.y > 0.5 ? q.xz : (mur.x > 0.5 ? q.zy : q.xy);
	// carrelage : petites mosaiques, joints adoucis avec la distance
	vec2 g = uv * 6.0; vec2 fw = fwidth(g) + 0.02; vec2 j = smoothstep(vec2(0.0), fw + 0.05, abs(fract(g) - 0.5) * -1.0 + 0.5); float joint = mix(1.0, j.x * j.y, clamp(1.4 - max(fw.x, fw.y) * 1.6, 0.0, 1.0));
	float grain = fract(sin(dot(floor(g), vec2(12.99, 78.23))) * 43758.5); vec3 carreau = mix(vec3(0.30, 0.66, 0.70), vec3(0.36, 0.74, 0.77), grain) * mix(0.80, 1.0, joint);
	// lampes sous l'eau : trois par grand cote, cone doux
	float lum = 0.0; for (int i = 0; i < 3; i++) { float lx = -3.3 + 3.3 * float(i); vec3 l1 = q - vec3(lx, -0.75, bmin.z); vec3 l2 = q - vec3(lx, -0.75, bmax.z); lum += 1.0 / (0.55 + dot(l1, l1)) + 1.0 / (0.55 + dot(l2, l2)); }
	vec2 cq = q.xz + q.y * 0.35; float c = min(textureLod(caustique, cq * 0.31 + TIME * vec2(0.011, 0.007), clamp(loin * 0.12, 0.0, 3.0)).r, textureLod(caustique, cq.yx * 0.27 - TIME * vec2(0.009, -0.012), clamp(loin * 0.12, 0.0, 3.0)).r);
	vec3 fond = carreau * (0.26 + 0.62 * lum) * (0.86 + 0.95 * c) * vec3(0.86, 1.0, 1.0);
	// l'eau absorbe le rouge puis le vert, et renvoie un peu de lumiere
	vec3 absb = exp(-d * vec3(0.42, 0.085, 0.05)); vec3 corps = vec3(0.015, 0.30, 0.36) * (0.6 + 0.6 * lum);
	vec3 dessous = fond * absb + corps * (1.0 - absb.g * absb.g);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 5.0); vec3 rv = reflect(v, n); rv.y = abs(rv.y); vec3 r = textureLod(reflet, rv, 0.8).rgb; r += r * r * 1.5;
	float bord = min(min(wp.x - bmin.x, bmax.x - wp.x), min(wp.z - bmin.z, bmax.z - wp.z)); 
	vec3 col = mix(dessous, r, clamp(f, 0.0, 0.92)) + smoothstep(0.05, 0.0, bord) * vec3(0.05, 0.12, 0.13);
	ALBEDO = col * (1.0 + col * 0.1) / (1.0 + col * 0.45);
}
