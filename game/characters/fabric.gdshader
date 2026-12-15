shader_type spatial;
render_mode cull_disabled;

uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform sampler2D fabric_print : source_color, filter_linear_mipmap;
uniform bool tailored = false;
uniform vec3 jacket : source_color = vec3(1.0);
uniform vec3 trousers : source_color = vec3(1.0);
uniform vec3 hair : source_color = vec3(1.0);
uniform bool personal = false;
uniform bool uniformed = false;
uniform float rain = 0.0;

void fragment() {
	vec3 src = texture(cloth, UV).rgb;
	vec3 display = OUTPUT_IS_SRGB ? src : pow(src, vec3(0.45455));
	vec3 paint = src;
	if (tailored) {
		// Preserve subtle creases from the original windbreaker but keep the
		// old team's crest out of the new screen print.
		float tone = dot(display, vec3(0.26, 0.64, 0.10));
		float folds = clamp(0.55 + 1.88 * tone, 0.77, 1.08);
		if (UV.x > 0.66 && UV.x < 0.84 && UV.y < 0.45) {
			folds = 1.0;
		}
		paint = texture(fabric_print, UV).rgb * (OUTPUT_IS_SRGB ? folds : pow(folds, 2.2));
	}
	if (personal) {
		// Godot's Compatibility renderer works in display space. Adapt
		// fabric luminance for Forward+ while keeping the original UVs.
		float value = dot(display, vec3(0.26, 0.64, 0.10));
		vec3 pigment = vec3(0.0);
		float fold = 1.0;
		float coverage = 0.0;
		if (COLOR.r > 0.9 && !uniformed) {
			coverage = 0.92 * (1.0 - smoothstep(0.53, 0.66, value));
			pigment = jacket;
			fold = clamp(0.09 + value * 2.03, 0.32, 1.36);
		} else if (COLOR.g > 0.9 && !uniformed) {
			coverage = 0.9;
			pigment = trousers;
			fold = clamp(0.16 + value * 2.88, 0.4, 1.45);
		} else if (COLOR.b > 0.9) {
			coverage = 0.85;
			pigment = hair;
			fold = clamp(0.49 + value * 1.38, 0.5, 1.09);
		}
		paint = mix(src, pigment * (OUTPUT_IS_SRGB ? fold : pow(fold, 2.2)), coverage);
	}

	// Broad warm bounce from above the face and a softer edge on the
	// opposite cheek. Keep the directional light and world shadows intact.
	float skin = smoothstep(0.074, 0.176, display.r - display.g)
		* smoothstep(0.257, 0.46, display.b) * (1.0 - smoothstep(0.63, 0.8, display.b));
	float daylight = max(0.0, dot(NORMAL, vec3(-0.58, 0.66, 0.48)));
	float edge = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 2.3);
	float rim = edge * smoothstep(-0.68, 0.7, NORMAL.x + NORMAL.y * 0.51);
	vec3 fill = vec3(1.0, 0.88, 0.79) * (0.119 + 0.231 * daylight)
		+ vec3(1.0, 0.83, 0.57) * rim * 0.364;
	fill += vec3(1.0, 0.94, 0.85) * skin * (0.082 + 0.096 * daylight);
	fill += vec3(0.41, 0.59, 0.85) * edge * 0.053;
	ALBEDO = paint;
	EMISSION = (paint + vec3(0.034)) * fill * (OUTPUT_IS_SRGB ? 1.0 : 0.48);
	float catchlight = smoothstep(0.929, 0.97, min(display.r, min(display.g, display.b)));
	EMISSION += vec3(0.34, 0.31, 0.28) * catchlight;
	SPECULAR = mix(0.24, 0.31, skin);
	ROUGHNESS = mix(0.87, 0.76, skin);
	if (rain > 0.001) {
		float damp = rain * max(COLOR.r, COLOR.g);
		damp *= 0.68 + 0.32 * smoothstep(-0.40, 0.64, NORMAL.y);
		ALBEDO *= mix(vec3(1.0), vec3(0.68, 0.72, 0.77), damp);
		EMISSION *= 1.0 - 0.34 * damp;
		SPECULAR = mix(SPECULAR, 0.52, damp);
		ROUGHNESS = mix(ROUGHNESS, 0.34, damp);
	}
}
