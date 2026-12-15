shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
void fragment() {
	vec2 q=(UV-.5)*2.;
	float r=length(q);
	float w=atan(q.x+.0001,q.y);
	float edge=r+.076*sin(5.*w)+.037*cos(12.*w+1.8)+sin(20.*w+r)*.021;
	if(edge>.93){discard;}
	float ripple=.5+.5*sin(31.*q.x+18.*q.y+TIME*1.6+sin(q.y*14.));
	float foam=smoothstep(.83,.91,edge)+pow(ripple,16.)*.41;
	vec3 ink=mix(vec3(.011,.19,.35),vec3(.18,.72,.99),.4+.27*cos(q.x*5.-q.y*3.));
	ALBEDO=mix(ink,vec3(.75,.97,1.),foam);
	EMISSION=vec3(.2,.45,.67)*(.29+.5*foam);
	ROUGHNESS=.14;
	SPECULAR=.7;
	ALPHA=.79+foam*.18;
}
