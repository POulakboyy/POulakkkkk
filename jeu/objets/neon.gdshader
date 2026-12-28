shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// La lueur des neons sous la caisse, posee sur la route.
uniform vec4 teinte = vec4(0., .6, 1., 1.);
varying vec2 q;
void vertex() { q = VERTEX.xz; }
void fragment() { vec2 d = abs(q) - vec2(.72, 1.72); float s = length(max(d, vec2(0.))) + min(max(d.x, d.y), 0.); float a = exp(-abs(s) * 3.4) * smoothstep(1.35, .2, s); ALBEDO = pow(teinte.rgb, vec3(2.2)) * a * 1.5 + vec3(1.) * a * a * a * .12; }
