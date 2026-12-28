shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "perso.gdshaderinc"
uniform float finesse = 15.; uniform float couche = 1.0; uniform vec3 souffle = vec3(0.);
varying flat ivec2 sl; varying vec2 mo; varying vec3 rp; varying float h; varying vec3 wp; varying vec3 wn; varying vec4 la; varying vec4 lb; varying vec4 lc;
void vertex() {   // chaque couche decoupe la meme touffe un peu plus haut ; les poils retombent
	int k = int(CUSTOM1.x); sl = ivec2(k >> 19, (k >> 14) & 31); mo = vec2(float((k >> 7) & 127), float(k & 127)) / 127.; rp = CUSTOM0.xyz; h = fract(CUSTOM0.w); float l = floor(CUSTOM0.w) * 1e-4;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 pe = vec3(0., -1., -.25) + souffle; pe -= NORMAL * dot(NORMAL, pe); VERTEX += (NORMAL * h * (1. - .38 * h) + pe * h * h * couche) * l * 1.35; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 g = grille(wp); la = textureLod(so0, g, 0.); lb = textureLod(so1, g, 0.); lc = textureLod(so2, g, 0.); if (l < .0008) VERTEX -= NORMAL * .012; else VERTEX += NORMAL * .0008;   // le maillage de la fourrure est plus grossier que la peau : sans cette marge il plonge dessous et laisse des plaques nues
}
void fragment() {
	float px = length(fwidth(rp)) * finesse, f = smoothstep(.02, .10, px);   // au loin, les brins se fondent au lieu de scintiller
	float t = texture(fil, rp * finesse).r; float co = t - h * mix(.92, .75, f); if (h > .001) { ALPHA = clamp(co / max(fwidth(t) * 1.4, .004) + .5, 0., 1.); ALPHA_SCISSOR_THRESHOLD = .5; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = rp.xy * finesse * 64.; }
	float w = clamp(fwidth(mo.x) * .8, .03, .5); float k = smoothstep(.5 - w, .5 + w, mo.x + (t - .5) * .10); vec3 al = mix(pal[sl.x], pal[sl.y], k).rgb; float v = texture(fil, rp * finesse * .23 + .41).r;
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float nv = clamp(dot(N, V), 0., 1.); al *= mix(mix(.42, .80, f), mix(1.10, .98, f), h) * (.80 + .5 * v);
	vec3 e = irr(la, lb, lc, normalize(N + V * .25)) * mo.y; e += phares(wp, N) * .8; if (fete.w > .01) e = e * tamise() + facettes(wp, N) * eclat; vec3 T = normalize(N + vec3(0., -.7, 0.)); vec3 D = normalize(vec3(dot(vec3(la.y, lb.y, lc.y), LUMI), dot(vec3(la.z, lb.z, lc.z), LUMI), dot(vec3(la.w, lb.w, lc.w), LUMI)) + projecteur_dir * dot(projecteur, LUMI) + vec3(0., .02, 0.)); float th = dot(T, normalize(D + V)); float br = pow(max(1. - th * th, 0.), 14.) * h;
	vec3 c = al * e + e * br * .10 + al * e * pow(1. - nv, 3.) * h * 1.3; ALBEDO = sortie(c);
}
