shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Tirage sous verre : l'image recoit la lumiere de la piece, la vitre renvoie les lampes.
uniform sampler2D image : filter_linear_mipmap_anisotropic; uniform vec4 cadre = vec4(0., 0., 1., 1.); uniform vec3 couleur = vec3(1.35, .92, .60); uniform float gain = 1.; uniform float mat = 0.;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); vec3 g = grille(wp); vec3 e = irr(textureLod(so0, g, 0.), textureLod(so1, g, 0.), textureLod(so2, g, 0.), N);
	vec3 c = pow(texture(image, cadre.xy + UV * cadre.zw).rgb, vec3(2.0)) * (e * gain + couleur * .10 * (1. - UV.y * .6)); float nv = max(dot(N, V), 0.); c += reflet(wp, reflect(-V, N), .03) * (.04 + .96 * pow(1. - nv, 5.)) * (1. - mat); ALBEDO = sortie(c);
}
