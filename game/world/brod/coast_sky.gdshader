shader_type sky;

uniform sampler2D ranges_and_bay : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D evening_valley : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 zenith : source_color = vec4(0.46, 0.55, 0.63, 1.0);
uniform vec4 horizon : source_color = vec4(0.78, 0.73, 0.68, 1.0);
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.0;
uniform vec2 cloud_offset = vec2(0.);
uniform float sea_mist : hint_range(0.0, 1.0) = 0.0;
uniform float winter : hint_range(0.0, 1.0) = 0.0;
uniform float autumn : hint_range(0.0, 1.0) = 0.0;

float stellar_seed(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float cloud_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.), vec2(1.), fract(point));
	float left = mix(stellar_seed(cell), stellar_seed(cell + vec2(0., 1.)), blend.y);
	float right = mix(stellar_seed(cell + vec2(1., 0.)), stellar_seed(cell + vec2(1.)), blend.y);
	return mix(left, right, blend.x);
}

uniform sampler2D cumulus : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun_dir = vec3(.78,.48,.36);

void sky() {
	vec3 dir=normalize(EYEDIR);
	float az=atan(dir.x, abs(dir.z)<.00001 ? .00001 : -dir.z);
	float elev=asin(clamp(dir.y,-1.,1.));
	float u=abs(fract(az/TAU+.53)*2.-1.);
	float v=.61-elev/.53;
	vec3 original=texture(ranges_and_bay,vec2(u,clamp(v,.001,.999))).rgb;
	float ridge=.278+.226*smoothstep(.065,.68,u);
	float rock=smoothstep(ridge-.052,ridge+.029,v);
	float value=dot(original,vec3(.27,.58,.15));
	// The faint blue of distant limestone is maintained below the cloud deck.
	vec3 hills=mix(original*vec3(.91,1.01,1.06),vec3(.46,.63,.774),.382);
	hills=mix(hills,vec3(value*1.18,value*.87,value*.59),autumn*rock*.45);
	hills=mix(hills,vec3(.59,.65,.72)*(.47+value),winter*rock*.59);
	hills*=mix(vec3(.17,.22,.38),vec3(1.),daylight);
	vec3 air=mix(horizon.rgb,zenith.rgb,pow(max(.0,dir.y),.46));
	// A narrow strip of painted morning clouds is shared with the kitchen view.
	float cloud_u=abs(fract(az/TAU*2.+.25)*2.-1.);
	float cloud_v=.135-(elev-.095)*.57;
	vec3 clouds=texture(cumulus,vec2(.37+.626*cloud_u,clamp(cloud_v,.003,.13))).rgb;
	float depth=smoothstep(.035,.13,elev)*(1.-smoothstep(.245,.41,elev));
	depth*=daylight*(1.-dusk*.76)*(1.-cloud_cover);
	vec3 paint=mix(air,clouds,depth*.82);
	paint=mix(paint,hills,rock);
	float to_sun=max(.0,dot(dir,sun_dir));
	float warm=pow(to_sun,2.)*dusk;
	vec3 painted_dusk=texture(evening_valley,vec2(u,clamp(v,.002,.998))).rgb;
	paint=mix(paint,painted_dusk,warm*.54*(1.-rock));
	paint+=vec3(.37,.18,.064)*warm*pow(1.-max(dir.y,0.),1.5)*(1.-rock);
	paint+=vec3(1.,.56,.25)*pow(to_sun,138.)*(.42+.49*dusk)*daylight*(1.-rock);
	// A softly feathered fan anchored to the solar plane. Using the sky
	// direction keeps a ray fixed when the camera turns. No screen UVs.
	vec3 tangent=normalize(vec3(sun_dir.z,0.,-sun_dir.x));
	vec2 plane=vec2(dot(dir,tangent),dot(dir,cross(sun_dir,tangent)));
	float a=atan(plane.y,abs(plane.x)<.00001?.00001:plane.x);
	float ribs=.53+.2*cos(a*13.+1.3)+.16*cos(a*21.-.9)+.11*cos(a*37.+1.17);
	float shafts=pow(ribs,2.)*smoothstep(.69,.984,to_sun)*(1.-smoothstep(.999,.99985,to_sun));
	shafts*=daylight*(.068+.158*dusk+.09*cloud_cover)*(1.-cloud_cover*.93);
	paint+=mix(vec3(.92,.82,.63),vec3(1.,.59,.24),dusk)*shafts*(1.-rock)*(1.-sea_mist);
	float disc=smoothstep(.99953,.99988,to_sun)*(1.-rock);
	paint+=mix(vec3(.64,.72,.88),vec3(1.,.91,.66),daylight)*disc;
	float veil=(1.-smoothstep(.008,.248,elev))*(.53+.13*cloud_cover);
	paint=mix(paint,horizon.rgb,veil);
	vec2 stars=vec2(az,elev)*112.;
	vec2 cell=floor(stars);
	float radius=.21+.12*stellar_seed(cell+3.);
	float star=(1.-smoothstep(radius*.26,radius,length(fract(stars)-.5)))*step(.985,stellar_seed(cell));
	float clear_night=(1.-daylight)*(1.-cloud_cover)*(1.-dusk)*smoothstep(.15,.59,elev);
	paint+=star*clear_night*vec3(.73,.79,.85);
	if (cloud_cover>.0) {
		vec2 deck=dir.xz*vec2(2.8,4.3)/(max(.03,dir.y)+.24)-cloud_offset;
		float field=.68*cloud_noise(deck)+.23*cloud_noise(deck*2.4+8.)+.09*cloud_noise(deck*5.1-17.);
		float opacity=smoothstep(.63-.46*cloud_cover,.79-.36*cloud_cover,field);
		float shade=smoothstep(.26,.72,field);
		vec3 weather=mix(vec3(.065,.091,.14),vec3(.43,.50,.57),daylight);
		weather*=mix(1.15,.62,shade);
		vec3 rim=mix(vec3(.56,.60,.74),vec3(1.,.75,.46),dusk);
		float silver=smoothstep(.27,.48,shade)*(1.-smoothstep(.52,.69,shade));
		weather+=rim*silver*pow(to_sun,5.)*.28*daylight*(1.-cloud_cover*.62);
		weather+=vec3(.17,.094,.080)*dusk*(.18+.46*warm)*(1.-shade);
		weather=mix(weather,original*(.16+.62*daylight),.46*smoothstep(.0,.19,v));
		paint=mix(paint,weather,cloud_cover*(1.-rock)*(.45+.54*opacity));
	}
	float bank=sea_mist*(1.-smoothstep(.014,.53,elev));
	vec3 low_air=mix(vec3(.093,.138,.213),vec3(.626,.714,.795),daylight);
	low_air+=vec3(.18,.079,.016)*warm;
	COLOR=mix(paint,low_air,bank);
}
