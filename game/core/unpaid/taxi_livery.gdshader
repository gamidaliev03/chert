shader_type spatial;

// Kostya's shift car uses the city's cream-and-jade livery. Its openable
// doors share the same stamped panels as his private yellow sedan.
uniform float panel_origin;
varying float height;
varying float enamel;

void vertex() {
	height = VERTEX.y + panel_origin;
	enamel = COLOR.r > 0.78 && COLOR.g > 0.31 && COLOR.b < 0.33 ? 1.0 : 0.0;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (enamel > 0.5 && height < 1.355) {
		float tone = mix(0.69, 1.0, smoothstep(0.39, 0.75, COLOR.g));
		vec3 lower = vec3(0.057, 0.69, 0.64);
		vec3 cream = vec3(0.991, 0.953, 0.765);
		paint = mix(lower, cream, smoothstep(0.714, 0.731, height)) * tone;
		paint = mix(paint, vec3(0.995, 0.709, 0.064), smoothstep(0.665, 0.676, height) * (1.0 - smoothstep(0.703, 0.712, height)));
	}
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(paint, vec3(2.2));
	ROUGHNESS = mix(0.588, 0.395, enamel);
	METALLIC = 0.074;
}
