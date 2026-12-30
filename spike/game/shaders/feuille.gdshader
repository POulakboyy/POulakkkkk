// Feuillage : idem, visible des deux cotes.
shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled, cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
void fragment() { ALBEDO = texture(atlas, UV).rgb; }
