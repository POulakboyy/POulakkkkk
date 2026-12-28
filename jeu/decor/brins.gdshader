shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, alpha_to_coverage;
#include "res://perso/perso.gdshaderinc"
#include "lumiere.gdshaderinc"
// L'herbe suit la camera : les memes touffes tournent en rond autour de soi, chacune toujours au meme endroit du sol. Le masque dit ou il y a de la pelouse.
uniform sampler2D feuil : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D gazon : filter_linear, repeat_disable; uniform float cote = 26.; varying vec3 te; varying vec3 wp;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() {
	float i = float(INSTANCE_ID); vec2 b = vec2(h(vec2(i, 1.7)), h(vec2(i, 9.2))) * cote, c = CAMERA_POSITION_WORLD.xz - INV_VIEW_MATRIX[2].xz * cote * .32; vec2 p = c + mod(b - c, cote) - cote * .5; vec2 u = (p - vec2(-88., -17.2)) / vec2(176., 101.25);
	float m = textureLod(gazon, u, 0.).r; vec2 cel = floor((p - b) / cote + .5) + b; float r = h(cel * 7.), r2 = h(cel * 13. + 3.), z = h(floor(p * .35)); float ta = smoothstep(.80, .98, m) * smoothstep(cote * .5, cote * .5 - 3.5, length(p - c)) * mix(.45, 1., r) * mix(.75, 1.25, z) * (u.x > 0. && u.x < 1. && u.y > 0. && u.y < 1. ? 1. : 0.);
	float a = r2 * 6.283; vec3 v = VERTEX * vec3(1., .62, 1.) * ta; v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz; float t = TIME * 1.7 + p.x * .5 + p.y * .4; v.xz += vec2(sin(t), cos(t * .7)) * .05 * VERTEX.y * VERTEX.y * ta; wp = vec3(p.x, -.055, p.y) + v; VERTEX = wp;
	vec3 g = grille(vec3(p.x, .3, p.y)); vec3 e = irr(textureLod(so0, g, 0.), textureLod(so1, g, 0.), textureLod(so2, g, 0.), normalize(vec3(v.x, 1.2, v.z))); te = e * mix(.50, .84, UV.y < .5 ? 1. : 0.) * mix(vec3(.78, .95, .70), vec3(1.02, 1.02, .74), r2 * .5 + z * .5); UV = vec2(.5) + UV * vec2(.5, .5);
}
void fragment() {
	vec4 a = texture(feuil, UV); vec2 d = fwidth(UV * 1024.); ALPHA = a.a * (1. + max(log2(max(d.x, d.y)), 0.) * .28); ALPHA_SCISSOR_THRESHOLD = .5; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV * 1024.;
	ALBEDO = sortie(lin(a.rgb) * (te + phares(wp, vec3(0., 1., 0.)) * .6));
}
