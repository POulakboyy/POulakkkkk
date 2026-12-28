shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
#include "res://decor/lumiere.gdshaderinc"
// Objet mobile (balle, verre, queue de billard) : prend la lumiere de l'endroit ou il se trouve.
uniform vec4 teinte = vec4(1.); uniform float rug = .4; uniform float metal = 0.; uniform float emission = 0.; uniform int motif_type = 0; uniform sampler2D chiffres : filter_linear_mipmap;
varying vec3 wp; varying vec3 wn; varying vec4 la; varying vec4 lb; varying vec4 lc; varying vec3 lp; varying vec4 co; varying flat float num;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 g = grille(wp); la = textureLod(so0, g, 0.); lb = textureLod(so1, g, 0.); lc = textureLod(so2, g, 0.); lp = VERTEX; co = COLOR; num = INSTANCE_CUSTOM.x; }
void fragment() {
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); vec4 c = co * teinte; vec3 al = lin(c.rgb); float ro = rug;
	if (motif_type == 1) {   // bille : bande, pastille et numero
		vec3 q = normalize(lp); float w = fwidth(q.y) + .004; if (num > 8.5) al = mix(vec3(.86, .82, .72), al, smoothstep(.56 + w, .56 - w, abs(q.y)));
		if (num > .5) { float r = length(q.yz); float dv = smoothstep(.42 + w, .42 - w, r); al = mix(al, vec3(.86, .82, .72), dv); if (r < .36) { vec2 u = vec2(q.z * sign(q.x), -q.y) / .36 * .5 + .5; float n = num - 1.; vec2 k = (vec2(mod(n, 4.), floor(n / 4.)) + clamp(u, .02, .98)) / 4.; al = mix(al, vec3(.01), texture(chiffres, k).r); } } else al = vec3(.86, .82, .72);
	} else if (motif_type == 2) {   // ballon de plage
		vec3 q = normalize(lp); float a = fract(atan(q.z, q.x) / TAU * 6.); int k = int(floor(atan(q.z, q.x) / TAU * 6. + 6.)) % 3; al = k == 0 ? vec3(.72, .05, .04) : k == 1 ? vec3(.86, .80, .66) : vec3(.03, .22, .42); al = mix(al, vec3(.86, .80, .66), smoothstep(.965, .97, abs(q.y))); al *= 1. - .35 * smoothstep(.02, .0, min(a, 1. - a) * length(q.xz));
	} else if (motif_type == 3) al = texture(chiffres, UV).rgb * texture(chiffres, UV).rgb;   // carte a jouer
	else if (motif_type == 4) {   // de : points creuses, l'as en rouge
		vec3 q = lp / .0085, a = abs(q); int f; vec2 u; if (a.y > a.x && a.y > a.z) { f = q.y > 0. ? 1 : 6; u = q.xz; } else if (a.x > a.z) { f = q.x > 0. ? 3 : 4; u = q.yz; } else { f = q.z > 0. ? 2 : 5; u = q.xy; }
		float d = 9.; vec2 b = abs(u); if (f == 1 || f == 3 || f == 5) d = length(u); if (f == 2 || f == 3) d = min(d, min(length(u - .5), length(u + .5))); if (f >= 4) d = min(d, length(b - .5)); if (f == 6) d = min(d, length(b - vec2(.5, 0.)));
		float r = f == 1 ? .30 : .185, w = fwidth(d) + .01; float k = smoothstep(r + w, r - w, d); al = mix(al, f == 1 ? vec3(.42, .02, .02) : vec3(.012), k); ro = mix(ro, .5, k);
	} else if (motif_type == 5) {   // jeton : six touches creme sur la tranche, un filet sur le dessus
		float an = abs(fract(atan(lp.z, lp.x) / TAU * 6.) - .5), rr = length(lp.xz), w = fwidth(rr) + .0002; float t = smoothstep(.16, .13, an) * smoothstep(.0162 - w, .0162 + w, rr); t = max(t, smoothstep(w, 0., abs(rr - .0118) - .0004)); al = mix(al, vec3(.80, .74, .60), t);
	}
	float nv = max(dot(N, V), 1e-3); vec3 e = irr(la, lb, lc, N) * mix(.55, 1., N.y * .5 + .5) + phares(wp, N) * .8; vec3 f0 = mix(vec3(.045), al, metal); vec2 f = brdf(ro, nv);
	ALBEDO = sortie(al * (1. - metal) * e + reflet(wp, reflect(-V, N), ro) * eclat * (f0 * f.x + f.y) + al * emission);
}
