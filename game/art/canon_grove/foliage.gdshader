shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D spray_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind_strength : hint_range(0.0, 1.0) = 0.42;
uniform float fall = 0.0;
uniform float snow = 0.0;
uniform float cutoff : hint_range(0.05, 0.85) = 0.35;

void vertex() {
    vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float crown = smoothstep(2.5, 10.0, VERTEX.y);
    float pulse = sin(TIME * 1.45 + world.x * 0.36 + world.z * 0.28);
    float flutter = sin(TIME * 2.95 + world.z * 1.23 + world.x * 0.67);
    VERTEX.xz += vec2(1.0, 0.38) * ((0.075 * pulse + 0.025 * flutter) * wind_strength * crown);
    NORMAL = normalize(vec3(0.20 * NORMAL.x, 0.94, 0.20 * NORMAL.z));
}

void fragment() {
    vec4 texel = texture(spray_texture, UV);
    ALBEDO = texel.rgb * vec3(0.85, 0.91, 0.91);
    ALBEDO = mix(ALBEDO, vec3(1.35,.73,.24)*dot(texel.rgb,vec3(.24,.65,.11)), fall);
    ALBEDO = mix(ALBEDO, vec3(.65,.70,.72), .57*snow);
    ALPHA = texel.a;
    ALPHA_SCISSOR_THRESHOLD = cutoff;
    ROUGHNESS = 1.0;
    BACKLIGHT = vec3(0.035);
}
