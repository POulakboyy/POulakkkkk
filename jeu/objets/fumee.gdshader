shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://perso/perso.gdshaderinc"
varying float vie; varying float alea; varying vec3 e; varying float prox; varying float dens;
void vertex() { vie = INSTANCE_CUSTOM.x; alea = INSTANCE_CUSTOM.y; vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); vec4 v = VIEW_MATRIX * vec4(o, 1.); float a = alea * 6.28 + vie * (alea - .5) * 3.; v.xy += mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s; dens = INSTANCE_CUSTOM.z; prox = smoothstep(.25, .8, -v.z); POSITION = PROJECTION_MATRIX * v; vec3 g = grille(o); e = irr(textureLod(so0, g, 0.), textureLod(so1, g, 0.), textureLod(so2, g, 0.), vec3(0., .3, 0.)); }
void fragment() { vec2 q = UV * 2. - 1.; float r = length(q); float n = texture(fil, vec3(UV * .22 + alea * 3., vie * .10 + alea)).r * .8 + texture(fil, vec3(UV * .55 - alea, vie * .16)).r * .5; float d = smoothstep(1., .1, r + (n - .4) * 1.1); ALBEDO = sortie(e * .62); ALPHA = d * dens * prox; }
