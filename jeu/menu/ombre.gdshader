shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;
uniform vec2 taille; uniform float flou = .03;
void fragment() { vec2 p = (UV - .5) * (taille + 4. * flou) - vec2(-.006, .014); vec2 q = abs(p) - taille * .5; float d = length(max(q, 0.)) + min(max(q.x, q.y), 0.); float t = clamp((d + .012) / (flou + .012), 0., 1.); ALBEDO = vec3(.012, .006, .003); ALPHA = .80 * (1. - t) * (1. - t); }
