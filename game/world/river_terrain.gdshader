shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 day_air : source_color = vec4(0.60, 0.65, 0.61, 1.0);
uniform vec4 night_air : source_color = vec4(0.30, 0.36, 0.44, 1.0);
uniform float darkness : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_position;
varying vec3 world_normal;
varying float distance_to_eye;

void vertex() {
	VERTEX.y += UV.x * 1.47;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	distance_to_eye = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float slope = dot(normalize(world_normal), normalize(vec3(-0.42, 0.63, 0.65)));
	float lighting = mix(0.67, 1.08, smoothstep(0.20, 0.96, slope));
	float mottling = sin(world_position.x * 0.47 + sin(world_position.z * 0.18)) * cos(world_position.z * 0.35 - world_position.x * 0.20);
	float spacing = mix(0.11, 0.21, smoothstep(30.0, 150.0, distance_to_eye));
	vec3 ground = COLOR.rgb * (lighting + mottling * spacing);
	vec3 air = mix(day_air.rgb, night_air.rgb, darkness);
	float atmospheric = smoothstep(33.0, 310.0, distance_to_eye) * 0.84;
	ALBEDO = mix(ground * mix(1.04, 0.54, darkness), air, atmospheric);
}
