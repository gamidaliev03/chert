shader_type sky;

uniform sampler2D evening_valley : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 zenith : source_color = vec4(0.46, 0.55, 0.63, 1.0);
uniform vec4 horizon : source_color = vec4(0.78, 0.73, 0.68, 1.0);
uniform vec4 ground : source_color = vec4(0.42, 0.44, 0.44, 1.0);
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float dusk : hint_range(0.0, 1.0) = 0.0;

void sky() {
	float elevation = EYEDIR.y;
	vec3 atmosphere = mix(horizon.rgb, zenith.rgb, sqrt(max(elevation, 0.0)));
	atmosphere = mix(atmosphere, ground.rgb, smoothstep(0.0, 0.45, -elevation));

	// A single directional painting covers the northern valley, feathered into the rest of the sky.
	// atan(0, 0) is undefined at the pole; the painting fades out well below it.
	float north = -EYEDIR.z;
	float azimuth = atan(EYEDIR.x, abs(north) < 0.0001 ? 0.0001 : north);
	float u = 0.5 + azimuth / 2.85;
	float v = 0.75 - asin(clamp(elevation, -1.0, 1.0)) / 0.92;
	float edges = smoothstep(0.0, 0.12, u) * smoothstep(0.0, 0.12, 1.0-u)
	            * smoothstep(0.0, 0.18, v) * smoothstep(0.0, 0.09, 1.0-v);
	vec3 valley = texture(evening_valley, clamp(vec2(u,v), vec2(0.0), vec2(1.0))).rgb;
	float twilight = max(1.0-daylight, dusk);
	COLOR = mix(atmosphere, valley * mix(0.50, 1.0, dusk), edges * twilight);
}
