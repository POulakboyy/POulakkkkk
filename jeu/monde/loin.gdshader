shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/air.gdshaderinc"
#include "res://decor/couleur.gdshaderinc"
// Une maison vue de tres loin : couleur et lumiere sont deja melangees, la matiere nue (UV) recoit le soleil du jour.
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb * 6., nu = vec3(UV, UV2.x); nu *= nu; vec3 n = normalize(cross(dFdy(wp), dFdx(wp))); if (dot(n, CAMERA_POSITION_WORLD - wp) < 0.) n = -n;
	c = jour(c + nu * phares(wp, n)); ALBEDO = sortie(brume(oeil_(c), wp, CAMERA_POSITION_WORLD)); }
