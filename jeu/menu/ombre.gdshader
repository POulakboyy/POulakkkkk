shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back, fog_disabled;
uniform vec2 taille; uniform float flou = .03;
void fragment() { vec2 p = (UV - .5) * (taille + 4. * flou) - vec2(-.006, .014); vec2 q = abs(p) - taille * .5; float d = length(max(q, 0.)) + min(max(q.x, q.y), 0.); ALBEDO = vec3(mix(.30, 1., smoothstep(-.012, flou, d))); }
