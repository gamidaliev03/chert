shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	float cell = floor(UV2.x+.5);
	vec2 grid = vec2(8.,4.);
	vec2 uv = (vec2(mod(cell,8.),floor(cell/8.)) + clamp(fract(UV),vec2(.023),vec2(.977)))/grid;
	ALBEDO = textureGrad(atlas,uv,clamp(dFdx(UV),vec2(-.03),vec2(.03))/grid,clamp(dFdy(UV),vec2(-.03),vec2(.03))/grid).rgb*COLOR.rgb;
	ROUGHNESS = .88;
}
