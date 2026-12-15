shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void vertex(){
	vec3 right=INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz);
	vec3 up=INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right,0.),vec4(up,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=dot(p,p);
	float edge=1.-smoothstep(.0,.89,d);
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a*edge*edge;
}

