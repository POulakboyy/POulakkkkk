shader_type spatial;
// Ombre douce d'une bille sous la suspension : noire au contact, elle s'efface en s'eloignant.
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
void fragment() { float d = length(UV - .5) * 2.; float c = 1. - smoothstep(.0, .55, d); float g = 1. - smoothstep(.15, 1., d); ALBEDO = vec3(.004, .012, .005); ALPHA = clamp(.62 * c + .42 * g * g, 0., .88); }
