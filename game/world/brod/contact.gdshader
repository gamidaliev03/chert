shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 within=abs(UV*2.-1.);
	float radial=length(within);
	float square=max(within.x,within.y);
	float r=mix(square,radial,.47);
	float factor=1.-smoothstep(.27,.985,r);
	ALBEDO=COLOR.rgb;
	ALPHA=factor*UV2.y;
}
