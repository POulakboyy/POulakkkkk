shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
// Ombre portee douce sous un engin : la lumiere du quartier est deja calculee, celle-ci s'y ajoute.
uniform vec2 demi = vec2(.8, 1.8); uniform float force = .8;
varying vec2 q;
void vertex() { q = VERTEX.xz; }
void fragment() { vec2 d = abs(q) - demi + .35; float s = length(max(d, vec2(0.))) + min(max(d.x, d.y), 0.); ALBEDO = vec3(.004, .003, .006); ALPHA = force * (1. - smoothstep(-.28, .62, s)); }
