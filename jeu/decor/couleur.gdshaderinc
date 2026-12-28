// Dans ce moteur de rendu, les couleurs arrivent et repartent telles quelles : la conversion se fait ici.
uniform sampler3D lut : filter_linear, repeat_disable; uniform float expo = 1.30;
vec3 lin(vec3 c) { return c * (c * (c * .305306011 + .682171111) + .012522878); }
vec3 sortie(vec3 c) {   // courbe film (AgX) lue dans une table, puis surplus de lumiere pour le halo
	c = max(c * expo, vec3(0.)); float l = max(c.r, max(c.g, c.b)); vec3 k = (log2(c + .00048828) + 11.) / 17.;
	return textureLod(lut, clamp(k, 0., 1.) * .975 + .0125, 0.).rgb + c * clamp(l - 3., 0., 14.) / max(l, 1e-4) * .09;
}
