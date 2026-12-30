// Decor brillant : atlas + reflet pre-calcule, recale sur les murs de la piece.
shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform samplerCube reflet : source_color, filter_linear_mipmap;
uniform vec3 centre; uniform vec3 bmin; uniform vec3 bmax; uniform float flou = 1.6;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 n = normalize(wn); vec3 r = reflect(v, n);
	vec3 t = max((bmax - wp) / r, (bmin - wp) / r);
	vec3 d = wp + r * max(min(min(t.x, t.y), t.z), 0.0) - centre;
	float f = 1.0 - abs(dot(v, n)); f *= f;
	ALBEDO = texture(atlas, UV).rgb + textureLod(reflet, d, flou).rgb * COLOR.r * (0.10 + 0.75 * f * f);
}
