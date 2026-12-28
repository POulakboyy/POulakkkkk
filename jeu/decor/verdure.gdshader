shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled, alpha_to_coverage;
#include "res://perso/perso.gdshaderinc"
#include "lumiere.gdshaderinc"
// Haies, arbres et fleurs de la rue : des rameaux dessines, eclairés par les sondes comme les personnages. INSTANCE_CUSTOM : normale, puis case de la planche + profondeur
uniform sampler2D feuil : filter_linear_mipmap_anisotropic, repeat_disable; varying vec3 te; varying vec3 wp; varying vec3 wn;
void vertex() {
	float c = floor(INSTANCE_CUSTOM.w), f = fract(INSTANCE_CUSTOM.w); UV = (UV + vec2(mod(c, 2.), floor(c * .5))) * .5; vec3 o = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vec3 n = INSTANCE_CUSTOM.xyz;
	float t = TIME * 1.4 + o.x * .35 + o.z * .28; VERTEX.xy += vec2(sin(t + VERTEX.x * 3.), cos(t * .8)) * .018 * clamp(o.y * .5, .2, 1.6); wn = normalize(n + (wp - o) * 1.1);
	vec3 g = grille(vec3(o.x, clamp(o.y, .1, 3.), o.z)); vec4 a = textureLod(so0, g, 0.), b = textureLod(so1, g, 0.), d = textureLod(so2, g, 0.); vec3 ciel = vec3(.105, .098, .165) * (.55 + .45 * n.y) * smoothstep(1.5, 4., o.y); te = COLOR.rgb * (irr(a, b, d, wn) * .85 + irr(a, b, d, -wn) * .30 + ciel) * mix(.38, 1.15, f);
}
void fragment() {
	vec4 a = texture(feuil, UV); vec2 d = fwidth(UV * 1024.); ALPHA = a.a * (1. + max(log2(max(d.x, d.y)), 0.) * .28); ALPHA_SCISSOR_THRESHOLD = .5; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV * 1024.;
	vec3 al = lin(a.rgb); ALBEDO = sortie(al * (te + phares(wp, normalize(wn)) * .7));
}
