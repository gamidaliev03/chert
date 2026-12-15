shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled;

uniform float brightness = .87;
uniform float warmth = .0;
void fragment() {
	float depth=UV.y;
	float margin=.033+.083*depth;
	float u=UV.x;
	vec2 line=abs(UV-vec2(.38,.55));
	float cross_x=smoothstep(.0,margin,line.x);
	float cross_y=smoothstep(.0,margin,line.y);
	float shape=smoothstep(.0,margin,u)*smoothstep(.0,margin,1.-u);
	shape*=smoothstep(.0,margin,depth)*smoothstep(.0,margin,1.-depth);
	float slats=.84+.10*sin(u*30.+depth);
	ALBEDO=mix(vec3(1.,.80,.44),vec3(1.,.46,.15),warmth);
	ALPHA=shape*slats*brightness*(.39-.16*depth)*(.19+.81*cross_x*cross_y);
}
