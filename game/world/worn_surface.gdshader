shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float weathering : hint_range(0.0, 1.0) = 0.5;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float detail_scale : hint_range(0.1, 10.0) = 1.0;
varying vec3 world_position;
varying vec3 world_normal;

float hash_value(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float mottling(vec2 point) {
	vec2 cell = floor(point);
	vec2 corner = fract(point);
	corner = corner * corner * (3.0 - 2.0 * corner);
	float bottom = mix(hash_value(cell), hash_value(cell + vec2(1.0, 0.0)), corner.x);
	float top = mix(hash_value(cell + vec2(0.0, 1.0)), hash_value(cell + vec2(1.0)), corner.x);
	return mix(bottom, top, corner.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 direction = abs(normalize(world_normal));
	vec2 point = world_position.xy;
	if (direction.x > 0.5) {
		point = world_position.zy;
	}
	if (direction.y > 0.5) {
		point = world_position.xz;
	}
	point *= detail_scale;
	float cloud = mottling(point * 1.35);
	float granulation = mottling(point * 18.0);
	float peeled = smoothstep(0.79, 0.86, mottling(point * vec2(2.9, 7.2) + vec2(46.67)));
	float moisture = (1.0 - smoothstep(0.0, 0.42, world_position.y)) * (1.0 - direction.y);
	float patina = (cloud - 0.5) * 0.31 + (granulation - 0.5) * 0.13;
	float wet = rain * mix(0.65, 1.0, cloud);
	float film = smoothstep(0.44, 0.64, cloud) * smoothstep(0.56, 0.96, direction.y) * wet;
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = paint.rgb * (1.0 + weathering * (patina - moisture * 0.23 - peeled * 0.25)) * (1.0 - wet * 0.29);
	ROUGHNESS = mix(0.86, 0.98, cloud) - wet * 0.30 - film * 0.22;
	EMISSION = vec3(0.025, 0.037, 0.055) * film * grazing;
}
