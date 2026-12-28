shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, blend_mix, depth_draw_never;
uniform sampler2D caustique : filter_linear_mipmap, repeat_enable; uniform samplerCube reflet : source_color, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec2 p = wp.xz;
	vec3 n = normalize(vec3(sin(p.x * 3.1 + TIME * 1.1) * 0.02 + sin(p.y * 5.3 - TIME * 1.4) * 0.018, 1.0, sin(p.y * 2.7 + TIME * 0.9) * 0.02 + sin(p.x * 4.7 + TIME * 1.3) * 0.018));
	vec2 q = p - v.xz / min(v.y, -0.25) * 0.7;
	float c = min(texture(caustique, q * 0.42 + TIME * 0.022).r, texture(caustique, q * 0.37 - vec2(TIME * 0.026, -0.3)).r);
	float f = 1.0 - clamp(dot(-v, n), 0.0, 1.0); f = f * f * f;
	vec3 r = textureLod(reflet, reflect(v, n), 0.6).rgb;
	ALBEDO = mix(vec3(0.02, 0.36, 0.46) + c * vec3(0.55, 1.0, 1.0) * 1.3, r, f * 0.8); ALPHA = clamp(0.20 + c * 0.55 + f * 0.75, 0.0, 1.0);
}
