shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "couleur.gdshaderinc"
// Fumees de cheminee et papillons de nuit : rien ne se calcule ailleurs que sur la carte. INSTANCE_CUSTOM : genre, phase, hasard, taille
varying vec2 u; varying float al; varying float g; varying vec3 co;
void vertex() {
	g = INSTANCE_CUSTOM.x; float p = INSTANCE_CUSTOM.y, r = INSTANCE_CUSTOM.z; vec3 o = MODEL_MATRIX[3].xyz; float t = TIME; vec2 q = VERTEX.xy;
	if (g < .5) { float l = fract(t * .055 + p); o += vec3(l * l * 2.6 + .30 * sin(l * 9. + r * 6.), l * 5.2, .25 * sin(l * 7. + r * 9.)); float s = INSTANCE_CUSTOM.w * (.25 + 1.5 * l), a = r * 6.3 + l * 1.4; q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q * s; al = smoothstep(0., .10, l) * (1. - l) * (1. - l) * .30; co = mix(vec3(.42, .30, .27), vec3(.20, .18, .27), l); }
	else { float a = t * (2.6 + r * 3.) + p * 40., b = t * (3.7 - r * 2.) + r * 30.; o += vec3(sin(a) * cos(b * .7), sin(b) * .55, cos(a * .8 + r)) * (.16 + .30 * r); q *= vec2(.030 * (.35 + .65 * abs(sin(t * 34. + p * 50.))), .022); al = .9; co = vec3(1.25, 1.02, .70); }
	vec4 c = VIEW_MATRIX * vec4(o, 1.); c.xy += q; POSITION = PROJECTION_MATRIX * c; u = UV * 2. - 1.;
}
void fragment() { float r = length(u); ALBEDO = sortie(co); ALPHA = al * (g < .5 ? pow(max(1. - r, 0.), 1.6) : smoothstep(1., .55, r)); }
