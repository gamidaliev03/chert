shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool patrol=false;
uniform bool hero=false;

varying vec3 paint;
void vertex() {
	vec3 c=COLOR.rgb;
	bool red=c.r>.29 && c.g<.112 && c.b<.08 && c.r>2.*c.g;
	bool gold=c.r>.83 && c.g>.64 && c.b<.5;
	if (patrol && red) {
		c=mix(vec3(.48,.61,.71),vec3(.93,.96,1.),smoothstep(.40,.82,c.r));
	}
	if (patrol && gold) { c=vec3(.018,.142,.549); }
	paint=OUTPUT_IS_SRGB ? mix(c*12.92,1.055*pow(max(c,vec3(.0)),vec3(1./2.4))-.055,step(vec3(.0031308),c)) : c;
}
void fragment() {
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	ALBEDO=paint*vec3(1.043,1.022,1.);
	METALLIC=hero ? .125 : .101;
	ROUGHNESS=hero ? .335 : .406;
	SPECULAR=.523;
	EMISSION=paint*.054+vec3(.048,.069,.08)*rim;
}

