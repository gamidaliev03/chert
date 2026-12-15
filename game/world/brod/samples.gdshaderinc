uniform sampler2D surfaces : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fronts : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// Mirrored quadrants have uninterrupted edges even on hand-painted, non-periodic
// materials. Feed unwrapped derivatives through the mirror at material boundaries.
vec3 detail_tex(sampler2D sheet, vec2 tile, vec2 p) {
	vec2 local = 1.0 - abs(fract(p * .5) * 2.0 - 1.0);
	vec2 uv = (tile + mix(vec2(.008),vec2(.992),local)) * .5;
	vec2 dx = clamp(dFdx(p)*.49, vec2(-.011), vec2(.011));
	vec2 dy = clamp(dFdy(p)*.49, vec2(-.011), vec2(.011));
	return textureGrad(sheet, uv, dx, dy).rgb;
}
float lumin(vec3 rgb) {
	return dot(rgb,vec3(.24,.64,.12));
}
float spot(vec2 p) {
	vec3 x = fract(p.xyx * vec3(.1031,.1030,.0973));
	x += dot(x, x.yzx + 33.33);
	return fract((x.x+x.y)*x.z);
}
float speckle(vec2 p) {
	vec2 a = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(spot(a),spot(a+vec2(1.,0.)),f.x),
	           mix(spot(a+vec2(0.,1.)),spot(a+vec2(1.)),f.x),f.y);
}
vec3 decorative_window(vec3 original, float night, float power) {
	float dark = 1. - smoothstep(.42,.82,lumin(original));
	float shade = smoothstep(-.09,.024,original.b-original.r);
	return vec3(1.,.59,.24) * night * power * dark * mix(.18,1.,shade);
}
