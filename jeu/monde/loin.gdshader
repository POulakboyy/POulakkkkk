shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://decor/air.gdshaderinc"
#include "res://decor/couleur.gdshaderinc"
// Une maison vue de tres loin : couleur et lumiere sont deja melangees, il ne reste que l'heure et la brume.
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { vec3 c = COLOR.rgb * COLOR.rgb * 6.; ALBEDO = sortie(brume(oeil_(c), wp, CAMERA_POSITION_WORLD)); }
