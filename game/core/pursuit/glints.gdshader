shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.,.846,.45,1.);
uniform float strength=.65;
uniform float streak=.17;
void vertex() {
	mat4 axis=mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_MATRIX=VIEW_MATRIX*axis;
}
void fragment() {
	vec2 d=UV*2.-1.;
	float corona=pow(max(.0,1.-length(d)),3.62);
	float bar=exp(-abs(d.y)*26.)*pow(max(.0,1.-abs(d.x)),2.);
	ALBEDO=tint.rgb;
	ALPHA=(corona+streak*bar)*strength*tint.a;
}

