shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform float clock = 0.;
uniform vec2 ferry = vec2(0.);
uniform float strength = 0.;
uniform vec3 tint : source_color = vec3(0.077,0.48,0.52);
varying vec2 p;

float wave(vec2 st) {
	return .043*sin(st.y*3.7+st.x*.73+clock*2.21)
		+.026*sin(st.x*3.44-st.y*1.14+clock*1.8)
		+.013*sin(st.y*6.2+st.x*1.51-clock*2.93);
}

void vertex() {
	p = VERTEX.xz;
	VERTEX.y += wave(p);
}

void fragment() {
	float w = wave(p);
	float dx = (wave(p+vec2(.018,0.))-w)/.018;
	float dz = (wave(p+vec2(0.,.018))-w)/.018;
	NORMAL = normalize(mat3(VIEW_MATRIX)*normalize(vec3(-dx,1.,-dz)));
	float glitter = sin(p.y*9.+w*33.+clock)+cos(p.x*4.12+w*41.);
	float light = smoothstep(1.58,1.92,glitter)*.41;
	vec2 d = p-ferry;
	float wake = abs(d.x)-.62-.19*d.y;
	float foam = exp(-23.*abs(wake)) * smoothstep(-.9,.45,d.y) * (1.-smoothstep(.75,4.,d.y));
	foam *= (.72+.32*sin(13.*d.y+clock*12.))*strength;
	foam += .37*smoothstep(7.1,8.6,abs(p.x+w*4.));
	ALBEDO = mix(tint*(1.+w*3.35),vec3(.77,.903,.77),clamp(light+foam,0.,1.));
	ROUGHNESS = .36;
	SPECULAR = .42;
}
