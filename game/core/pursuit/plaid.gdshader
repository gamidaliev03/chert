shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 local;
void vertex() {
	local=VERTEX;
}
void fragment() {
	vec2 p=vec2(local.x,local.y+local.z*.67);
	vec2 cell=fract(p*7.65);
	vec2 b=1.-smoothstep(vec2(.176),vec2(.215),abs(cell-.5));
	vec2 edge=1.-smoothstep(vec2(.029),vec2(.044),abs(cell-.179));
	vec3 weave=mix(vec3(.342,.045,.02),vec3(1.,.39,.144),.5*(b.x+b.y));
	weave=mix(weave,vec3(1.,.841,.604),min(1.,.78*max(edge.x,edge.y)+.63*b.x*b.y));
	ALBEDO=weave;
	ROUGHNESS=.712;
	EMISSION=weave*.079;
}

