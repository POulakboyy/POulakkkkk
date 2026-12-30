// Le soleil et son ombre, sur toute la grande carte. air_c : ce qu'il eclaire, w : lampes allumees. carte_ombre : voir fabrique/ombre.py.
global uniform vec4 air_c; global uniform sampler2D carte_ombre : filter_linear, repeat_disable; global uniform sampler2D carte_bords : filter_linear, repeat_disable;
vec4 cache_(vec2 w) { vec2 u = (w - vec2(-2240., -2140.)) / 4200.; return vec4(textureLod(carte_ombre, u, 0.).rg, textureLod(carte_bords, u, 0.).rg); }   // soleil, distance de ce qui cache, bord de route, feuillage
vec2 cache2_(vec2 w) { return textureLod(carte_ombre, (w - vec2(-2240., -2140.)) / 4200., 0.).rg; }
float perce(vec2 o, float h) {   // o : lu dans la carte ; h : hauteur au-dessus du sol ; 1 au soleil
	float te = air_s.y / length(air_s.xz), d = o.g * o.g * 300. + .5; float ta = o.r * .8 - max(h, 0.) / d; float w = .012 + .9 / (d + 12.); return smoothstep(-w, w, te - ta);
}
float au_soleil(vec2 w, float h) { return air_c.g < .01 ? 0. : perce(cache2_(w), h); }
global uniform sampler2D carte_relief : filter_nearest, repeat_disable;   // hauteur du sol (2 octets), herbe, foret
float sol_(vec2 w) { vec4 a = textureLod(carte_relief, (w - vec2(-2240., -2140.)) / 4200., 0.); return (a.r * 65280. + a.g * 255.) / 65535. * 600. - 100.; }
vec3 vers_soleil() { return normalize(air_s.xyz); }
float feuillage(vec4 o, sampler2DArray t, vec2 w, float lf) { if (o.a < .008 || air_c.g < .01) return 0.; vec2 z = textureLod(t, vec3(w / 23., 14.), lf - 4.52).rg - .5; float p = textureLod(t, vec3(w / 11.7 + z * .10, 2.), max(lf - 3.55, 0.) + 2.5).g * .55 + textureLod(t, vec3(w.yx / 5.3 - z * .08, 14.), max(lf - 2.41, 0.) + 2.).g * .45; return o.a * (1. - perce(o.rg, 0.)) * smoothstep(.34, .56, p) * .55; }   // sous un arbre, des taches de soleil, floues
vec3 nuit_(vec3 c) { float l = dot(c, vec3(.2126, .7152, .0722)); return mix(c, vec3(.86, .98, 1.25) * l * 1.12, .62 * air_c.w); }   // de nuit, l'oeil perd les couleurs : pas de monde tout bleu
vec3 jour(vec3 c) {   // de jour, l'oeil voit plus de contraste et des couleurs plus franches que le soir
	float j = 1. - air_c.w, l = dot(c, vec3(.2126, .7152, .0722)) + 1e-5; float m = l * pow((l + .01) / .11, .10 * j) ; return max(mix(vec3(l), c, 1. + .02 * j), vec3(0.)) * m / l;
}
vec3 phares(vec3 p, vec3 n) {   // ce qui s'ajoute dehors a la lumiere du soir deja calculee : les phares, et de jour le soleil et le grand ciel
	vec3 e = phares_(p, n); if (air_c.g < .01 && air_c.w > .999 || dedans(p) && p.y < 3.3 && p.y > -.05) return e;
	vec2 w = p.xz + repere.xz + n.xz * 1.3; float j = 1. - air_c.w; vec3 S = vers_soleil(); float nl = max(dot(n, S), 0.); if (nl > 0. && air_c.g > .01) e += air_c.rgb * nl * perce(cache2_(w), p.y + repere.y - sol_(w)); return e + soir(n) * 1.9 * j;
}
