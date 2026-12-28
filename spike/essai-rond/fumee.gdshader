shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, blend_mix, depth_draw_never;
void vertex() { vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), vec4(c, 1.0)); }
void fragment() { float r = max(1.0 - length(UV - 0.5) * 2.0, 0.0); ALBEDO = vec3(0.62, 0.60, 0.66); ALPHA = COLOR.a * r * r * (3.0 - 2.0 * r); }
