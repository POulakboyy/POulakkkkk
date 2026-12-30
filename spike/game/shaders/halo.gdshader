// Halos des lampes et neons : remplace l'effet "bloom" plein ecran.
shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, blend_add, depth_draw_never;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); vec3 d = normalize(CAMERA_POSITION_WORLD - c);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), vec4(c + d * 0.22, 1.0));
}
void fragment() { float r = max(1.0 - length(UV - 0.5) * 2.0, 0.0); ALBEDO = COLOR.rgb * (r * r * r * 0.42); }
