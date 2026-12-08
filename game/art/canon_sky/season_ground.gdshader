shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D soil : filter_linear_mipmap, repeat_enable;
uniform bool painted_base = false;
uniform vec4 paint : source_color = vec4(1.0);
uniform float snow = 0.;
uniform float autumn = 0.;
uniform float rain = 0.;
varying vec3 at;
varying float brod_grass;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Brod's verges carry a softer loam tone into the open meadows outside town.
	vec2 distance_to_brod = abs(at.xz - vec2(-145.0, 145.0));
	brod_grass = 1.0 - max(smoothstep(230.0, 490.0, distance_to_brod.x),
		smoothstep(200.0, 440.0, distance_to_brod.y));
}

void fragment(){
	float patch = .55+.20*sin(at.x*.075+sin(at.z*.081))+.15*cos(at.z*.141);
	float shore = smoothstep(-.1,3.8,at.y);
	vec3 sample_color = texture(soil, at.xz * 0.39).rgb;
	float grain = dot(sample_color,vec3(.27,.58,.15));
	vec3 pigment = painted_base ? paint.rgb : COLOR.rgb;
	float lowland = brod_grass * (1.0 - smoothstep(.3, 3.8, abs(at.y))) * float(!painted_base);
	pigment = mix(pigment, pigment.g * vec3(.96, 1.0, .73), lowland * .75);
	// Keep the texture's grain without importing its yellow cast into every patch.
	vec3 soil_tint = mix(sample_color, vec3(grain), brod_grass * .80);
	pigment *= mix(vec3(.32), vec3(1.85), soil_tint);
	vec3 meadow_tone = vec3(.85 + .09 * patch, .97, 1.08 - .04 * patch);
	pigment *= mix(vec3(1.0), meadow_tone, brod_grass);
	pigment *= .92 + .11 * patch;
	float stones = sin(at.x * 12.0 + cos(at.z * 9.1) * 2.4) * cos(at.z * 15.0 + sin(at.x * 6.7));
	float blade = 1.0 - smoothstep(.07, .22, abs(sin(at.x * 8.4 + at.z * .47 + sin(at.z * 1.1) * 2.4)));
	float sharp = 1.0 - smoothstep(.08, .45, length(fwidth(at.xz)));
	pigment *= .89 + patch * .20 + (stones * .07 - blade * .11 * shore) * sharp;
	pigment = mix(pigment,pigment*vec3(1.31,.90,.68),autumn*shore);
	pigment = mix(pigment,vec3(.72,.79,.82),snow*max(shore,float(painted_base))*(.62+.30*patch+.07*grain));
	ALBEDO = pigment * (1.-rain*.12);
	ROUGHNESS = 1.-.28*rain;
}
