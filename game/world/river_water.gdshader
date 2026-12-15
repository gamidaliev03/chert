shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform bool regional = false;
uniform float darkness : hint_range(0.,1.) = .0;
uniform float rain = .0;
uniform float dusk = .0;
uniform vec3 sun_dir = vec3(-.75,.6,.22);
varying vec3 world_p;

float hash12(vec2 v) {
	vec3 p = fract(vec3(v.xyx)*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float turbulence(vec2 v) {
	vec2 p=floor(v);
	vec2 f=smoothstep(vec2(.0),vec2(1.),fract(v));
	return mix(mix(hash12(p),hash12(p+vec2(1.,0.)),f.x),
	           mix(hash12(p+vec2(0.,1.)),hash12(p+1.),f.x),f.y);
}

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 p=world_p.xz;
	float t=TIME;
	vec3 eye=CAMERA_POSITION_WORLD-world_p;
	float span=length(eye);
	vec3 aim=normalize(eye);
	float near=1.-smoothstep(12.,98.,span);
	float swell=sin(p.x*.52+p.y*1.78+t*1.53)+.42*cos(p.x*1.41-p.y*.39-t*.93);
	vec2 wind = vec2(p.x*.853+p.y*.521,p.y*.853-p.x*.521);
	float texture1=turbulence(wind*vec2(3.21,5.93)+vec2(-t*.77,1.63*t+swell));
	float texture2=turbulence(vec2(wind.x*4.5+t*.56,wind.y*3.61-1.83*t-swell*.31));
	float chop=turbulence(vec2(wind.x*8.4,wind.y*13.2-t*3.1+swell*.53));
	float micro=1.-smoothstep(.054,.29,length(fwidth(p)));
	chop=mix(.5,chop,micro);
	vec2 offset=vec2((texture1-.5)*.354+.07*sin(wind.y*2.65-.57*t),
	                 (texture2-.5)*.32+.088*swell+.147*(chop-.5));
	offset*=mix(.26,1.,near)*(1.+.42*rain);
	vec3 n=normalize(vec3(offset.x,1.,offset.y));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	vec3 bounce=reflect(-aim,n);
	float fresnel=pow(1.-clamp(dot(n,aim),.0,1.),3.15);
	float edge=regional ? .5 : min(UV.y,1.-UV.y);
	float coast=1.-smoothstep(.01,.296,edge);
	float pier=1.-smoothstep(5.,35.,length(p-vec2(360.,1550.)));
	float warm=1.-smoothstep(.024,.117,abs(bounce.y));
	vec3 deep=mix(vec3(.053,.29,.48),vec3(.10,.46,.59),.34+.28*swell);
	if (!regional) {
		deep=mix(deep,vec3(.14,.45,.46),.28+coast*.43);
	}
	deep=mix(deep,vec3(.17,.57,.59),.46*pier+.31*coast);
	vec3 sky=mix(vec3(.45,.74,.91),vec3(.16,.50,.79),smoothstep(.05,.8,bounce.y));
	sky=mix(sky,vec3(.95,.58,.38),warm*dusk*.87);
	vec3 surface=mix(deep,sky,.32+.6*fresnel);
	if (!regional) {
		float horizon=.18+.19*turbulence(vec2(bounce.x*8.3+p.x*.041,bounce.z*5.78));
		float reflected_bank=1.-smoothstep(horizon-.07,horizon+.04,bounce.y);
		surface=mix(surface,surface*vec3(.54,.68,.62),reflected_bank*.75);
	}
	surface=mix(surface,vec3(.33,.46,.57),rain*.58);
	surface*=1.+.16*(texture1-.5)+.136*(texture2-.5)+.18*(chop-.5);
	float light=max(dot(bounce,normalize(sun_dir)),0.);
	float sun=pow(light,33.)*.39+pow(light,311.)*1.94;
	float sparkle=smoothstep(.836,.969,.5*texture1+.5*chop+.096*texture2)*near;
	float froth=(1.-smoothstep(.007,.048,edge))*smoothstep(.18,.76,texture2);
	vec3 gleam=mix(vec3(.91,.96,1.),vec3(1.,.54,.29),dusk);
	float glint=(sun+.69*sparkle)*(1.-rain*.87)*(1.-darkness*.84);
	// The pier lanterns break into long, uneven ribbons below their true positions.
	vec3 lights=vec3(.0);
	if (regional) {
		// Project three strips of quay lamps onto disturbed water. Blend
		// unresolved bulbs into their average, instead of aliasing at night.
		float dz=min(-.016,bounce.z);
		float z=clamp((1551.94-p.y)/dz,.0,44.);
		float x=p.x+bounce.x*z;
		float y=bounce.y*z;
		float band=smoothstep(.07,.91,y)*(1.-smoothstep(3.56,5.4,y));
		float phase=(x-354.13)*9.78;
		float blur=smoothstep(.34,3.52,fwidth(phase));
		float chain=mix(pow(max(0.,.54+.46*cos(phase)),3.),.31,blur);
		float width=1.-smoothstep(5.5,7.,abs(x-360.2));
		float lanterns=width*band*pier*(.093+.74*chain);
		float wall=clamp((1542.-p.y)/dz,.0,63.);
		float center=p.x+bounce.x*wall;
		float limit=1.-smoothstep(28.,76.,distance(p,vec2(381.,1558.)));
		float w=1.-smoothstep(6.,10.,abs(center-373.96));
		float reflection=smoothstep(.0,1.4,bounce.y*wall)*(1.-smoothstep(3.,6.,bounce.y*wall));
		float windows=w*reflection*limit*(.176+.112*sin(1.47*center));
		float tower=1.-smoothstep(.44,3.13,abs(center-402.55));
		windows+=tower*limit*smoothstep(.08,5.,bounce.y*wall)*.31;
		lights=vec3(1.,.54,.23)*darkness*(lanterns+windows)*(.44+chop)*smoothstep(.0,.17,-bounce.z);
	}
	ALBEDO=surface*(.68-.21*darkness);
	EMISSION=surface*mix(.28,.076,darkness)+gleam*glint+lights+vec3(.39,.49,.49)*froth;
	ROUGHNESS=.36+rain*.18;
	SPECULAR=.26;
}
