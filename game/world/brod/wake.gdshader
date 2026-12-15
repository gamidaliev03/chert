shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float speed = .0;
uniform float distance_ran = .0;
uniform float night = .0;
varying vec2 local_wake;

float fleck(vec2 point) {
	vec3 u=fract(vec3(point.xyx)*vec3(.1031,.1030,.0973));
	u+=dot(u,u.yzx+33.33);
	return fract((u.x+u.y)*u.z);
}
float foam(vec2 v) {
	vec2 p=floor(v);
	vec2 f=smoothstep(vec2(.0),vec2(1.),fract(v));
	return mix(mix(fleck(p),fleck(p+vec2(1.,0.)),f.x),
	           mix(fleck(p+vec2(0.,1.)),fleck(p+1.),f.x),f.y);
}
void vertex() {
	local_wake=vec2(VERTEX.x,VERTEX.z-7.);
}
void fragment() {
	vec2 p=local_wake;
	float t=TIME;
	vec2 pos=p+vec2(.0,4.5*t);
	float cells=foam(pos*vec2(3.3,1.52));
	float lace=foam(pos*vec2(7.24,8.3));
	float run=max(.0,3.78-p.y);
	float edge=run*.26+smoothstep(.0,2.8,run)*.84;
	float spread=.28+.61*smoothstep(1.,15.,run);
	float spray=1.-smoothstep(.0,spread,abs(abs(p.x)-edge+.28*(cells-.5)));
	float trail=smoothstep(2.6,5.1,-p.y)*(1.-smoothstep(.6,1.63+run*.12,abs(p.x)));
	float fade=(1.-smoothstep(6.,16.,-p.y))*smoothstep(.01,.41,run);
	float mask=1.-smoothstep(2.,4.2,-p.y-distance_ran);
	ALBEDO=mix(vec3(.71,.92,1.),vec3(.23,.49,.61),night)*(.71+.54*lace);
	ALPHA=(1.-pow(1.-max(spray,trail*.74),2.))*speed*fade*mask*smoothstep(.19,.75,cells*.54+lace*.58);
}
