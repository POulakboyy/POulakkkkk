// L'air du soir, partage par tout ce qui est dehors : couleurs du ciel a cet instant, brume, lampadaires de la grande carte. Tenu a jour par Ciel (decor/ciel.gd) et Monde (monde/monde.gd).
global uniform vec4 repere;   // ce qui est a l'origine : monde = local + repere.xyz ; w : dedans, le soir ne change rien
global uniform vec4 air_z; global uniform vec4 air_h; global uniform vec4 air_g;   // zenith, horizon, lueur du couchant
global uniform vec4 air_s; global uniform vec4 air_a; global uniform vec4 air_l;   // direction du soleil et part de nuit ; force de la lumiere du ciel et pluie ; direction de la lune
global uniform sampler2D carte_lampes : filter_linear, repeat_disable;   // R lampadaires, G sous-bois, B profondeur d'eau, A tunnel
vec4 carte(vec2 w) { return textureLod(carte_lampes, (w - vec2(-2240., -2140.)) / 4200., 0.); }
vec3 horizon(vec3 d) { vec2 h = normalize(d.xz + 1e-5); float s = dot(h, normalize(air_s.xz)) * .5 + .5; return air_h.rgb * mix(.45, 1., s) + air_g.rgb * pow(s, 14.) * .55; }
vec3 brume(vec3 c, vec3 p, vec3 o) { vec3 d = p - o; float l = length(d); float f = 1. - exp(-max(l - 50., 0.) / mix(2400., 480., air_a.w)); return mix(c, horizon(d) * mix(.42, .88, smoothstep(250., 2200., l)), f); }
vec3 soir(vec3 n) {   // la lumiere du ciel sur une face
	vec3 e = mix(vec3(.022, .016, .026), vec3(.070, .062, .118), n.y * .5 + .5) * air_a.rgb; float c = max(dot(n, normalize(vec3(air_s.x, .25, air_s.z))) * .6 + .4, 0.); return e + air_g.rgb * c * c * .075 + vec3(.020, .028, .048) * air_s.w * max(dot(n, air_l.xyz), 0.);
}
const vec3 SODIUM = vec3(1., .56, .22);
void dehors(vec3 p, out vec3 moyen, out vec3 haut) {
	vec4 k = carte(p.xz + repere.xz); float t = smoothstep(0., .25, k.a); vec3 h = soir(vec3(0., 1., 0.)), b = soir(vec3(0., -1., 0.)); float l = k.r * k.r * 4. * exp(-max(p.y + repere.y - 400., 0.)) + k.a * k.a * 4.;
	vec3 c = SODIUM * l * .42; float s = mix(1. - k.g * .45, .08, t); moyen = (h + b) * .5 * s + c; haut = (h - b) * .5 * s + c * .8;
}
