shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;

uniform vec4 day_air : source_color = vec4(0.60, 0.65, 0.61, 1.0);
uniform vec4 night_air : source_color = vec4(0.30, 0.36, 0.44, 1.0);
uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D loam : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float autumn = 0.0;
uniform float snow = 0.0;
uniform float wet = 0.0;

varying vec3 world_position;
varying vec3 world_normal;
varying float distance_to_eye;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	distance_to_eye = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec2 position = world_position.xz;
	float broad = sin(position.x * .096 + sin(position.y * .071)) * cos(position.y * .063);
	float grain = dot(texture(loam, position * .33).rgb, vec3(.24, .65, .11));
	float roots = dot(texture(loam, position * .89 + vec2(.19, .31)).rgb, vec3(.24, .65, .11));
	float damp = 1.0 - smoothstep(.0, 3.1, world_position.y);
	float exposed = (1.0 - smoothstep(.35, .70, normalize(world_normal).y)) * .48;
	vec3 grass = COLOR.rgb * mix(vec3(1.24, 1.37, 1.09), vec3(1.58, 1.50, 1.04), broad * .5 + .5);
	grass = mix(grass, grass * vec3(1.47, 1.02, .61), .55 * autumn);
	vec3 dirt = mix(vec3(.14, .095, .055), vec3(.30, .23, .14), clamp(grain * 1.6 + .10, 0.0, 1.0));
	float bend = -44.7 + 4.8 * sin((position.y + 88.0) * .053) + 1.1 * sin(position.y * .16);
	float trail_length = smoothstep(-176.0, -145.0, position.y) * (1.0 - smoothstep(-68.0, -49.0, position.y));
	float trail = (1.0 - smoothstep(.48, 1.34 + .27 * broad, abs(position.x - bend))) * trail_length;
	float wear = clamp(trail * mix(.68, .94, roots) + exposed + max(0.0, broad - .38) * .58 + damp * .23, 0.0, .94);
	vec3 ground = mix(grass, dirt, wear) * mix(.74, 1.31, clamp(roots * 1.5 + .2, 0.0, 1.0));
	ground = mix(ground, vec3(.61, .65, .64) * mix(.73, 1.14, roots), snow * (1.0 - .68 * trail));
	ground *= 1.0 - .18 * wet;
	vec3 air = mix(day_air.rgb, night_air.rgb, darkness);
	float atmospheric = smoothstep(66.0, 324.0, distance_to_eye) * .47;
	ALBEDO = mix(ground, air, atmospheric);
	ROUGHNESS = .94;
}
