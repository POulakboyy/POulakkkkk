shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying float vie; varying float pres;
void vertex() { vie = INSTANCE_CUSTOM.x; vec3 v = INSTANCE_CUSTOM.yzw; vec3 o = MODEL_MATRIX[3].xyz; vec3 t = normalize(v + vec3(0., 1e-3, 0.)); vec3 c = normalize(cross(t, CAMERA_POSITION_WORLD - o)); float s = length(MODEL_MATRIX[0].xyz); vec3 p = o + c * VERTEX.x * s + t * VERTEX.y * s * (1. + length(v) * .55); pres = smoothstep(.35, 1.3, distance(o, CAMERA_POSITION_WORLD)); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.); }
void fragment() { vec2 q = UV * 2. - 1.; float r = dot(q, q); float e = smoothstep(1., .3, r); float h = smoothstep(.35, .0, length(q - vec2(-.25, -.3))); ALBEDO = (vec3(.10, .16, .20) * e + vec3(.75, .8, .8) * h * e) * smoothstep(0., .25, vie) * pres; }
