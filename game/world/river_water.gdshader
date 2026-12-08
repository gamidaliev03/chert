shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 world_position;
uniform vec4 current_color : source_color = vec4(0.25, 0.39, 0.42, 1.0);
uniform vec4 bank_color : source_color = vec4(0.64, 0.62, 0.46, 1.0);
uniform bool regional = false;
uniform float darkness : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = regional ? 0.5 : min(UV.y, 1.0 - UV.y);
	float line = sin(world_position.x * 0.81 + world_position.z * 2.6 - TIME * 0.8);
	float wake = sin(world_position.z * 1.44 - world_position.x * 0.37 + TIME * 0.57);
	float broken = sin(world_position.z * 0.29 + world_position.x * 0.45 + wake);
	float soft_line = 0.035 + smoothstep(0.47, 0.97, line * broken) * 0.085;
	float inshore = smoothstep(0.01, 0.24, edge);
	float foam = (1.0 - smoothstep(0.011, 0.041, edge)) * smoothstep(-0.45, 0.7, broken);
	vec3 body = mix(bank_color.rgb * 0.66, current_color.rgb, inshore);
	ALBEDO = body * mix(0.86, 0.55, darkness) + vec3(soft_line + foam * 0.135);
	EMISSION = body * mix(0.47, 0.46, darkness);
	ROUGHNESS = mix(0.56, 0.85, inshore) + soft_line;
	SPECULAR = 0.30;
}
