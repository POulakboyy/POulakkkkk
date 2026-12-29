shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
// Halo d'une lampe dans l'air du soir : toujours face a la camera, plus discret de pres.
global uniform vec4 air_c; uniform float solaire = 0.;
varying vec2 q; varying vec3 c; varying float k;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float t = length(MODEL_MATRIX[0].xyz); vec3 v = o - CAMERA_POSITION_WORLD; float l = length(v); vec3 z = v / l; vec3 x = normalize(cross(z, vec3(0., 1., 0.))), y = cross(x, z); q = VERTEX.xy * 2.; k = smoothstep(1.2, 6., l) * .8 + .2; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o - z * .12 + (x * VERTEX.x + y * VERTEX.y) * t * 2., 1.); c = COLOR.rgb * mix(1., .12 + .88 * air_c.w, solaire); }
void fragment() { float r = length(q); if (r > 1.) discard; float a = pow(1. - r, 3.) * .34 + pow(max(1. - r * 3.2, 0.), 2.) * .5; ALBEDO = c * a * k; }
