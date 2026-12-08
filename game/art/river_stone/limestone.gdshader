shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;
varying vec3 position_world;
varying vec3 normal_world;
void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 side = abs(normal_world);
	vec2 surface = side.x > side.z ? position_world.zy : position_world.xy;
	if (side.y > max(side.x,side.z)) { surface = position_world.xz; }
	vec3 stone = texture(mineral,surface*.73).rgb;
	float crevices = clamp(dot(stone,vec3(.30,.59,.11)),0.0,1.0);
	ALBEDO = stone * (1.0-.27*wet);
	ROUGHNESS = mix(.91,.43,wet) + .07*crevices;
	SPECULAR = .2+.17*wet;
}
