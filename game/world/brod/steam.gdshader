shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
void vertex() {
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	float t=1.-UV.y;
	float mist=.12+.26*t;
	float c=UV.x-.49+.15*sin(TIME*2.31-t*6.)*t+.09*sin(TIME*1.36-t*15.)*t;
	float swirl=1.-smoothstep(.0,mist,abs(c));
	ALBEDO=vec3(.92,.90,.87);
	ALPHA=swirl*swirl*smoothstep(.0,.16,t)*(1.-smoothstep(.40,1.,t))*(.37+.11*sin(t*13.-TIME*3.));
}
