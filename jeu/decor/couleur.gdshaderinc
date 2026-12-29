#include "res://decor/fete.gdshaderinc"
// Dans ce moteur de rendu, les couleurs arrivent et repartent telles quelles : la conversion se fait ici.
#include "res://decor/air.gdshaderinc"
#include "res://decor/soleil.gdshaderinc"
uniform sampler3D lut : filter_linear, repeat_disable; uniform float expo = 1.50;
vec3 lin(vec3 c) { return c * (c * (c * .305306011 + .682171111) + .012522878); }
vec3 oeil_(vec3 e) {   // l'oeil s'habitue aux lampes : leur orange se calme, le bleu du soir reste ; les coins sombres s'ouvrent
	float l = dot(e, vec3(.2126, .7152, .0722)) + 1e-5; vec3 k = e / l; float ch = smoothstep(.15, 1.1, k.r - k.b); return mix(k, vec3(1.045, 1., .885), ch * .66) * mix(air_a.rgb, vec3(1.), max(ch, repere.w)) * l * clamp(pow(l / .30, -.24), .8, 1.9);
}
vec3 oeil_c(vec3 e) { float l = dot(e, vec3(.2126, .7152, .0722)) + 1e-5; vec3 k = e / l; return mix(k, vec3(1.045, 1., .885), smoothstep(.15, 1.1, k.r - k.b) * .5 * smoothstep(6., 1.5, l)) * l; }
vec3 sortie(vec3 c) {   // courbe film (AgX) lue dans une table, puis surplus de lumiere pour le halo
	c = max(c * expo, vec3(0.)); float l = max(c.r, max(c.g, c.b)); vec3 k = (log2(c + .00048828) + 11.) / 17.;
	return textureLod(lut, clamp(k, 0., 1.) * .975 + .0125, 0.).rgb + c * clamp(l - 3., 0., 14.) / max(l, 1e-4) * .09;
}
