shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D swatch : source_color, hint_default_white, filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 ornament = texture(swatch,UV).rgb;
	ALBEDO = COLOR.rgb * mix(vec3(1.), ornament, COLOR.a);
	ROUGHNESS = UV2.x;
	METALLIC = UV2.y;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
