shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform bool regional = false;
uniform sampler2D houses : hint_default_black, repeat_disable, filter_linear;
uniform vec3 air_mass = vec3(0.); // clouds, river mist, precipitation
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

// Take a footprint on a vertical plane, with the low frequencies of
// the normal map doing the bending. The silhouettes are the two strips
// painted by north/fronts.gd. No readback, no second scene camera.
vec4 bank(vec3 here,vec3 ray,float wall,float row) {
	float reach=(here.z-wall)/max(.012,-ray.z);
	vec2 at=here.xy+ray.xy*clamp(reach,0.,168.);
	vec4 house=textureLod(houses,vec2(.5+at.x/384.,row*.5+clamp(at.y,.0,55.6)/112.),0.);
	float pass=smoothstep(.026,.28,-ray.z)*smoothstep(0.,1.4,at.y)
		*(1.-smoothstep(90.,164.,reach))*step(.0,reach);
	float lit=smoothstep(.56,.9,house.a);
	vec3 color=house.rgb*vec3(.82,.92,1.);
	color=mix(color,vec3(1.,.59,.19)*1.61,lit*darkness);
	return vec4(color,min(1.,house.a*2.)*pass);
}

// Sunny Bridge in the river. Side walls at x=-45 +/- 2.42 with the
// same graded deck, two arches, piers and 16 m lamp spacing as avenue.gd.
vec4 crossing(vec3 here,vec3 ray) {
	float hand=sign(here.x+45.);
	float ahead=max(.025,-hand*ray.x);
	float dist=(abs(here.x+45.)-2.42)/ahead;
	vec2 at=here.zy+ray.zy*clamp(dist,.0,103.);
	float s=-at.x;
	float h=at.y-(.80+(s-20.)*.271);
	float edge=clamp(.085+dist*.013,.07,1.11);
	float t=clamp((s-28.)/32.,.0,1.);
	float arch=4.*t*(1.-t)*7.2;
	float u=clamp((s-60.)/20.,.0,1.);
	arch+=4.*u*(1.-u)*4.35;
	float arc=1.-smoothstep(.12,.38+edge,abs(h-arch));
	float girder=1.-smoothstep(.28,.72+edge,abs(h+.22));
	float pier=(1.-smoothstep(.4,1.12+edge,min(abs(s-28.),abs(s-60.))))*step(h,.18);
	float uprights=(1.-smoothstep(.0,.14+edge,abs(mod(s+1.,2.)-1.)))*.49*step(.0,h)*step(h,arch);
	float lantern=1.-smoothstep(.0,.9+edge,length(vec2(mod(s-10.,16.)-8.,(h-3.32)*.53)));
	vec3 colour=mix(vec3(.048,.21,.26),vec3(.78,.70,.54),pier);
	colour=mix(colour,vec3(.9,.20,.083),arc);
	colour=mix(colour,vec3(1.,.59,.18)*1.96,darkness*lantern);
	float opacity=max(max(arc,girder),max(pier,max(uprights,lantern*darkness)));
	opacity*=smoothstep(.0,.3,-hand*ray.x)*smoothstep(-.6,.4,at.y)*step(0.,dist);
	opacity*=smoothstep(17.,21.,s)*(1.-smoothstep(80.,89.,s))*(1.-smoothstep(75.,102.,dist));
	return vec4(colour,opacity);
}

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 p=world_p.xz;
	float t=TIME;
	vec3 eye=CAMERA_POSITION_WORLD-world_p;
	float span=max(length(eye),.0001);
	vec3 aim=eye/span;
	float cloud=air_mass.x;
	float mist=air_mass.y;
	float storm=air_mass.z;
	float overcast=clamp(.78*cloud+.71*mist+.18*storm,.0,1.);
	float pixel=length(fwidth(p));
	float near=1.-smoothstep(12.,98.,span);
	float wind_field=turbulence(p*.482+vec2(.063,-.246)*t);
	float swell=.67*sin(p.x*.52+p.y*1.78+t*1.53+wind_field*5.04)
		+.32*cos(p.x*1.41-p.y*.39-t*.93-3.1*wind_field)+(wind_field-.5)*1.05;
	swell*=1.-.93*smoothstep(.41,2.11,pixel);
	vec2 wind = vec2(p.x*.853+p.y*.521,p.y*.853-p.x*.521);
	float texture1=turbulence(wind*vec2(3.21,5.93)+vec2(-t*.77,1.63*t+swell));
	float texture2=turbulence(vec2(wind.x*4.5+t*.56,wind.y*3.61-1.83*t-swell*.31));
	float chop=turbulence(vec2(wind.x*8.4,wind.y*13.2-t*3.1+swell*.53));
	float micro=1.-smoothstep(.017,.157,pixel);
	float ripple=1.-smoothstep(.055,.31,pixel);
	texture1=mix(.5,texture1,ripple);
	texture2=mix(.5,texture2,ripple);
	chop=mix(.5,chop,micro);
	vec2 offset=vec2((texture1-.5)*.354+.07*sin(wind.y*2.65-.57*t),
	                 (texture2-.5)*.32+.088*swell+.147*(chop-.5));
	offset*=mix(.24,.86,near)*(1.+.51*storm);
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
	sky=mix(sky,vec3(.64,.75,.82),overcast*.79);
	vec3 surface=mix(deep,sky,.32+.6*fresnel);
	vec3 reflected_light=vec3(0.);
	float occluded=.0;
	if (!regional) {
		float horizon=.18+.19*turbulence(vec2(bounce.x*8.3+p.x*.041,bounce.z*5.78));
		float reflected_bank=1.-smoothstep(horizon-.07,horizon+.04,bounce.y);
		surface=mix(surface,surface*vec3(.54,.68,.62),reflected_bank*.65);
		// Filter steep wind ripples out of distant verticals. Slender windows
		// break up mostly along Y; their lateral position is easy to recognise.
		vec3 low_n=normalize(vec3(offset.x*.29,1.,offset.y*.37));
		vec3 ray=reflect(-aim,low_n);
		vec4 top=bank(world_p,ray,-103.,1.);
		vec4 bottom=bank(world_p,ray,-66.,0.);
		vec4 bridge=crossing(world_p,ray);
		float contrast=(.37+.55*fresnel)*(1.-overcast*.50)*(1.-storm*.24);
		vec3 glass=mix(surface,top.rgb,top.a);
		glass=mix(glass,bottom.rgb,bottom.a);
		glass=mix(glass,bridge.rgb,bridge.a);
		surface=mix(surface,glass,contrast);
		reflected_light=max(glass-vec3(.71,.38,.11),vec3(0.))*darkness*contrast*vec3(.66,.61,.51);
		occluded=max(max(top.a,bottom.a),bridge.a);
	}
	surface=mix(surface,vec3(.33,.46,.57),overcast*.35+storm*.18);
	surface*=1.+.16*(texture1-.5)+.136*(texture2-.5)+.18*(chop-.5);
	float light=max(dot(bounce,normalize(sun_dir)),0.);
	float sun=pow(light,29.)*.35+pow(light,mix(82.,251.,ripple))*mix(.63,1.43,ripple);
	float sparkle=smoothstep(.86,.97,.5*texture1+.5*chop+.096*texture2)*near*micro;
	float froth=(1.-smoothstep(.007,.041,edge))*smoothstep(.34,.81,texture2);
	vec3 gleam=mix(vec3(.91,.96,1.),vec3(1.,.54,.29),dusk);
	float glint=(sun+.59*sparkle)*(1.-overcast*.975)*(1.-darkness*.94)*(1.-occluded*.78);
	float shimmer=1.-smoothstep(.0,.009+.018*min(.35,pixel),abs(edge-.012-.009*swell-.007*texture2));
	froth=min(1.,froth*.72+shimmer*(.23+.52*wind_field))*(.56+.44*near);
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
	EMISSION=surface*mix(.28,.076,darkness)+gleam*glint+lights+reflected_light+vec3(.34,.45,.48)*froth*(1.-darkness*.77);
	ROUGHNESS=.4+overcast*.17;
	SPECULAR=.26;
}
