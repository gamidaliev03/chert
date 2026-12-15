shader_type spatial;
render_mode cull_disabled;

// A cool strip of sky and warm paving reflected by the steel basket.
// All moving groups share this material and use the Blender colour layer.
void fragment() {
	vec3 base = COLOR.rgb;
	vec3 display = pow(base, vec3(0.45455));
	float saturation = max(display.r, max(display.g, display.b)) - min(display.r, min(display.g, display.b));
	float metal = (1.0 - smoothstep(0.152, 0.25, saturation)) * smoothstep(0.29, 0.52, display.g);
	vec3 reflection = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float horizon = 1.0 - smoothstep(0.0, 0.135, abs(reflection.y - 0.09));
	float sun = pow(max(0.0, dot(reflection, normalize(vec3(-0.5, 0.56, 0.66)))), 22.0);
	vec3 bounced = mix(vec3(0.22, 0.15, 0.09), vec3(0.29, 0.40, 0.58), smoothstep(-0.22, 0.22, reflection.y));
	bounced += vec3(0.66, 0.61, 0.50) * horizon + vec3(0.91, 0.82, 0.59) * sun;
	float rim = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 2.0);
	ALBEDO = (OUTPUT_IS_SRGB ? display : base) * (1.0 - 0.22 * metal);
	EMISSION = metal * bounced + (0.08 + 0.14 * rim) * ALBEDO;
	METALLIC = 0.43 * metal;
	SPECULAR = 0.36 + 0.21 * metal;
	ROUGHNESS = 0.62 - 0.37 * metal;
}
