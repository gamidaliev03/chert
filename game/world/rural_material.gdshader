shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform sampler2D loam : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int finish = 0;
uniform float wet = 0.0;
varying vec3 world;
varying vec3 wall_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wall_normal = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 wall = vec2(wall_normal.x > wall_normal.z ? world.z : world.x, world.y);
	vec2 axes = finish == 1 || finish == 3 || wall_normal.y > .75 ? world.xz : wall;
	vec2 rate = finish == 0 ? vec2(.52, .57) : vec2(.73, .61);
	vec2 tile = vec2(1.0, 0.0);
	if (finish == 1) { tile.x = 2.0; }
	if (finish == 2) { tile.x = 6.0; }
	vec2 pixel = (tile + mix(vec2(.012), vec2(.988), fract(axes * rate))) / vec2(8.0, 4.0);
	float grain = dot(texture(atlas, pixel).rgb, vec3(.24, .65, .11));
	float dirt = dot(texture(loam, axes * .37).rgb, vec3(.24, .65, .11));
	float patches = sin(world.x * 1.52 + world.z * .97) * sin(world.z * .33 + world.y * 1.4);
	vec3 paint = pow(max(COLOR.rgb, vec3(.005)), vec3(1.71));
	float detail = finish == 3 ? mix(.61, 1.48, dirt) : mix(.74, 1.23, smoothstep(.035, .37, grain));
	if (finish == 0 && wall_normal.y < .75) {
		float course = world.y * 5.7;
		float seam = 1.0 - smoothstep(.029, .089 + fwidth(course) * .4, fract(course));
		float board = sin(floor(course) * 2.66 + floor(wall.x * 1.1) * .69);
		detail *= 1.02 - .29 * seam + .078 * board;
	}
	if (finish == 1) {
		float rib = world.z * 4.65;
		float seam = 1.0 - smoothstep(.04, .17 + fwidth(rib) * .36, fract(rib));
		detail *= .94 + .17 * seam;
	}
	if (finish == 2) { detail *= mix(.80, 1.28, smoothstep(.055, .25, grain)); }
	ALBEDO = paint * (detail + .075 * patches) * (1.0 - wet * .18);
	ROUGHNESS = mix(.95, .79, wet * .40);
}
