shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, blend_mix, depth_draw_never;
void fragment() { float r = max(1.0 - length(UV - 0.5) * 2.0, 0.0); ALBEDO = vec3(0.0); ALPHA = r * r * (3.0 - 2.0 * r) * 0.62 * COLOR.a; }
