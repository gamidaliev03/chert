shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never,cull_disabled;
uniform vec4 tint: source_color=vec4(1.,.52,.15,.65);
uniform bool streak=false;
void fragment(){
	vec2 xy=UV*2.-1.;
	float mask=clamp(1.-length(xy),0.,1.);
	if(streak){
		mask=(1.-smoothstep(.0,1.,abs(xy.x)))*smoothstep(-1.,-.76,xy.y)*(1.-smoothstep(.1,1.,xy.y));
	}
	ALBEDO=tint.rgb;
	ALPHA=tint.a*mask*mask;
}

