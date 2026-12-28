shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, cull_disabled;
uniform sampler2D ciel : source_color, filter_linear, repeat_enable;
void fragment() { ALBEDO = textureLod(ciel, UV, 0.0).rgb; }
