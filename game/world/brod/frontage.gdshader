shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float night = 0.0;
uniform float wet = 0.0;
uniform int season = 0;
varying float up;
varying vec2 world_xz;

void vertex() {
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

void fragment() {
	float id = floor(UV2.x + 0.5);
	vec2 grid = vec2(4.,8.);
	vec2 cell = vec2(mod(id, 4.0), floor(id * 0.25));
	vec2 uv = (cell + clamp(fract(UV),vec2(.025),vec2(.975))) / grid;
	// Derivatives from unwrapped coordinates prevent white atlas seams at repeat boundaries.
	vec2 dx = clamp(dFdx(UV),vec2(-.033),vec2(.033)) / grid;
	vec2 dy = clamp(dFdy(UV),vec2(-.033),vec2(.033)) / grid;
	vec3 ink = textureGrad(paint,uv,dx,dy).rgb;
	vec3 albedo = ink * COLOR.rgb;
	float road = float(id == 25.);
	float marking = float(id == 26.);
	float paving = float(id == 11. || id == 15.);
	float roof = float(id == 4. || id == 12.);
	// Cool ash asphalt and limestone walks share a base under the warm street light.
	// Keep the painted markings, storefronts and window atlas in their own colors.
	float stone = max(road, paving);
	float value = dot(albedo, vec3(.27, .58, .15));
	vec3 mineral_tone = mix(vec3(.88, .94, 1.0), vec3(.65, .74, .83), road);
	albedo = mix(albedo, mix(albedo, vec3(value), .82) * mineral_tone, stone);
	float upward = smoothstep(.43,.88,up);
	float patches = .48 + .21 * sin(world_xz.x*1.13+world_xz.y*.54) + .19 * sin(world_xz.y*1.64-world_xz.x*.37);
	float dampness = wet * upward * (.46 + .54*patches);
	albedo *= 1.0 - dampness * (.15 + road*.25);
	float snow = 0.;
	if (season == 2 && up>.35) {
		float edge = smoothstep(.68,.98,abs(UV2.y));
		snow = upward * (road * (.018 + edge*(.58+.25*patches)) + marking*.04
			+ paving*(.32+.41*patches) + roof*(.87+.11*patches)
			+ (1.-max(max(road,marking),max(paving,roof))) * (.62+.23*patches));
		albedo=mix(albedo,vec3(.79,.84,.86),clamp(snow,0.,1.));
	}
	ALBEDO = albedo;
	ROUGHNESS = mix(.92,.43,dampness*(1.-snow));
	SPECULAR = .15+dampness*.25;
	float glass = smoothstep(-.025,.035,ink.b-ink.r) * (1.0 - smoothstep(.51,.74,ink.r));
	float glow = UV2.y >= 1.5 ? 1.0 : glass;
	float film = smoothstep(.45,.66,patches) * dampness;
	float grazing = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 gleam = vec3(.024,.035,.052) * film * grazing;
	EMISSION = road == 0. ? vec3(.99,.57,.20) * clamp(UV2.y,0.,1.) * glow * night * 1.7 : gleam;
}
