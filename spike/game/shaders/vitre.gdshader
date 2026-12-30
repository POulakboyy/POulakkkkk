shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, blend_add, depth_draw_never, cull_disabled;
uniform samplerCube reflet : source_color, filter_linear_mipmap; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float f = 1.0 - abs(v.z); ALBEDO = textureLod(reflet, vec3(v.x, v.y, -v.z), 0.0).rgb * (0.10 + f * f * 0.5); }
