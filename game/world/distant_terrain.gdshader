shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform bool crown = false;
uniform vec2 live_center;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float twilight : hint_range(0.0, 1.0) = 0.0;
uniform vec4 morning_air : source_color = vec4(0.63, 0.68, 0.67, 1.0);
uniform vec4 evening_air : source_color = vec4(0.33, 0.38, 0.47, 1.0);
uniform vec4 surface_water : source_color = vec4(0.25, 0.37, 0.41, 1.0);

varying vec3 world_p;
varying float sightline;

void vertex() {
	if (crown) {
		float root_distance = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
		VERTEX *= smoothstep(56.0, 84.0, root_distance);
	} else {
		vec2 from_live = abs((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - live_center);
		float edge = max(from_live.x, from_live.y);
		VERTEX.y -= 8.0 * (1.0 - smoothstep(348.0, 592.0, edge));
	}
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sightline = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec3 air = mix(evening_air.rgb, morning_air.rgb, daylight);
	air = mix(air, vec3(0.29, 0.24, 0.25), twilight * 0.19);
	float distance_mix = smoothstep(1400.0, 4100.0, sightline);
	float haze = distance_mix * mix(0.16, 0.20, daylight);
	vec3 soil = COLOR.rgb;
	float patch = sin(world_p.x * 0.036 + sin(world_p.z * 0.018)) * sin(world_p.z * 0.027 - world_p.x * 0.009);
	float cover = smoothstep(655.0, 1010.0, UV.y);
	soil *= 1.0 + cover * patch * 0.14;
	if (crown) {
		ALBEDO = mix(soil * 0.94, air * 0.75, haze);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = air * haze * 0.16;
	} else {
		float water = 1.0 - smoothstep(-0.73, -0.45, UV.x);
		float ripples = sin(world_p.x * 0.22 + world_p.z * 0.44 + sin(world_p.z * 0.18) - TIME * 0.62);
		float wash = (0.017 + smoothstep(0.35, 1.0, ripples) * 0.025) * (1.0 - distance_mix * 0.71);
		vec3 current = surface_water.rgb * mix(0.63, 0.91, daylight) + vec3(wash);
		ALBEDO = mix(mix(soil, air * 0.74, haze), current, water);
		ROUGHNESS = mix(1.0, 0.73, water);
		SPECULAR = 0.20 * water;
		EMISSION = air * haze * 0.14 + current * water * mix(0.17, 0.36, daylight);
	}
}
