shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float fall = 0.0;
uniform float snow = 0.0;
varying flat float view_index;
void vertex() {
    vec3 world_position = MODEL_MATRIX[3].xyz;
    vec3 toward_eye = CAMERA_POSITION_WORLD - world_position;
    vec2 dir = normalize(toward_eye.xz + vec2(0.00001));
    vec3 x_axis = normalize(MODEL_MATRIX[0].xyz);
    vec3 z_axis = normalize(MODEL_MATRIX[2].xyz);
    float local_angle = atan(dot(vec3(dir.x, 0.0, dir.y), x_axis), dot(vec3(dir.x, 0.0, dir.y), z_axis));
    view_index = mod(floor(local_angle / 1.57079633 + 0.5), 4.0);
    vec3 right = vec3(dir.y, 0.0, -dir.x);
    mat4 facing = mat4(vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
                       vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
                       vec4(dir.x, 0.0, dir.y, 0.0), MODEL_MATRIX[3]);
    MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}
void fragment() {
    vec4 sample_color = texture(atlas, vec2((view_index + UV.x) * 0.25, UV.y));
    float leaves = smoothstep(-.03, .06, sample_color.g - sample_color.r);
    vec3 bronze = sample_color.rgb * vec3(1.65, 1.03, .49) + vec3(.035, .008, 0.0);
    ALBEDO = mix(sample_color.rgb, bronze, .81 * fall * leaves);
    ALBEDO = mix(ALBEDO, ALBEDO * .55 + vec3(.27, .32, .35), .65 * snow * leaves);
    ALPHA = sample_color.a;
    ALPHA_SCISSOR_THRESHOLD = 0.28;
    NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
    ROUGHNESS = 1.0;
}
