shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform float night = 0.0;
uniform float winter = 0.0;
varying vec2 floor_xy;
varying float run;
varying float family;
varying float roll;
varying float stream_phase;

// One mesh for the whole fountain. UV2 selects the pool, the brass cup,
// an inward jet, the falling curtain, or the glints above a landing.
void vertex() {
	family = UV2.x;
	run = UV.x;
	roll = UV.y;
	stream_phase = UV2.y;
	float t = TIME*(1.-.92*winter);
	floor_xy = VERTEX.xz;
	if (family<1.5) {
		VERTEX.y += .0047*sin(t*2.11+VERTEX.x*4.39+VERTEX.z*2.73);
	} else if (family<3.5) {
		float weight = sin(run*3.14159265);
		VERTEX.y += (family<2.5 ? .127 : .019)*sin(2.37*t+stream_phase)*weight;
		VERTEX.xz *= 1.+sin(t*4.18-run*5.04+stream_phase)*weight*.018;
		if (winter>.5) { VERTEX *= .0001; }
	} else {
		float f = fract(t*(1.57+run)+stream_phase*.458);
		vec2 wave = vec2(cos(stream_phase),sin(stream_phase));
		VERTEX.y += 4.*f*(1.-f)*(.052+.143*run) - .026;
		VERTEX.xz += (.292*f-.141)*wave;
		if (winter>.5) { VERTEX *= .0001; }
	}
}

void fragment() {
	float t = TIME*(1.-.92*winter);
	vec2 p = floor_xy;
	float d = length(p);
	float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.3);
	float glint = 0.;
	float head = 0.;
	vec3 dye = vec3(.20,.72,.76);
	if (family<1.5) {
		float angle = atan(p.y,p.x+.00001);
		float spoke = fract(angle*1.27323954+.5)-.5;
		float landing = length(vec2(spoke*.84,d-(family<.5 ? 1.079 : .561)));
		float ripple = sin(landing*35.-t*6.56);
		float foam = smoothstep(.57,1.,ripple)*(1.-smoothstep(.0,.57,landing));
		float wave = sin(12.21*p.x+sin(p.y*5.2+t)+t*1.86)*cos(7.47*p.y-t*1.23);
		float echo = sin(6.487*p.x+9.26*p.y-t*2.387)+sin(-14.2*p.x+13.12*p.y+t*2.006);
		float pools = smoothstep(.48,.98,wave+.18*echo);
		float wall = family<.5 ? smoothstep(1.77,2.12,d) : smoothstep(.46,.64,d);
		dye = mix(vec3(.026,.327,.446),vec3(.196,.758,.751),.74+.16*wave-.42*wall);
		glint = min(.67,pools*.3+foam*.65+.15*(1.-smoothstep(.0,.24,landing)));
		head = .66-.19*wall+glint*.39;
		NORMAL=normalize(NORMAL+vec3(.072*wave,.056*echo,.041*ripple));
	} else if (family<3.5) {
		float fall = run*8.76- t*(family<2.5 ? 3.23 : 4.29);
		float silk = sin(fall+stream_phase)*.382+sin(2.34*fall+roll*6.+stream_phase)*.21+.5;
		dye = mix(vec3(.114,.664,.781),vec3(.415,.887,.929),roll);
		glint = .24+.53*smoothstep(.46,.97,silk)+.173*fresnel;
		head = .87;
	} else {
		glint = .96;
		head = 1.;
	}
	vec3 color = mix(dye,vec3(.868,.988,1.),clamp(glint+.197*fresnel,0.,1.));
	color=mix(color,vec3(.769,.903,.972),.73*winter);
	ALBEDO = color;
	EMISSION = color*(.107+glint*.117+head*night*.64);
	SPECULAR = .54;
	ROUGHNESS = .263;
}
