shader_type sky;

uniform vec3 sun_dir = vec3(.4,.68,-.63);
uniform float sunset = .0;
uniform sampler2D ranges_and_bay : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D silver_clouds : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D evening_valley : source_color, filter_linear_mipmap, repeat_disable;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float az = atan(dir.x, abs(dir.z)<.00001 ? .00001 : -dir.z);
	float el = asin(clamp(dir.y,-1.,1.));
	float u = abs(fract(az/TAU+.523)*2.-1.);
	float cloud_u = abs(fract(az/TAU*2.+.28)*2.-1.);
	float cloud_v = .137-(el-.037)*.516;
	float relative = max(.0,dot(dir,sun_dir));
	float warm = pow(relative,2.)*sunset;
	vec3 top = mix(vec3(.178,.524,.928),vec3(.279,.434,.737),sunset);
	vec3 low = mix(vec3(.967,.945,.861),vec3(.957,.533,.311),sunset);
	vec3 air = mix(low,top,pow(max(.0,dir.y),.387));
	vec3 clouds = texture(silver_clouds,vec2(.37+.626*cloud_u,clamp(cloud_v,.003,.126))).rgb;
	vec3 gold = texture(evening_valley,vec2(u,clamp(.476-el*.874,.002,.998))).rgb;
	float depth = smoothstep(.018,.14,el)*(1.-smoothstep(.275,.475,el));
	vec3 sky_color = mix(air,mix(clouds,gold,sunset),depth*.88);
	sky_color += warm*mix(vec3(.38,.237,.092),vec3(.087,.024,.008),max(.0,dir.y));
	float v = .574-el/.367;
	vec3 massif = texture(ranges_and_bay,vec2(u,clamp(v,.001,.999))).rgb;
	float level = dot(massif,vec3(.27,.58,.15));
	vec3 hills = mix(massif*vec3(.91,1.01,1.06),vec3(.472,.66,.793),.32);
	hills = mix(hills,vec3(.572,.357,.336)+level*vec3(.406,.381,.358),sunset*.707);
	float rock = smoothstep(.295,.423,v);
	vec3 paint = mix(sky_color,hills,rock);
	float light = pow(relative,175.)*.53+pow(relative,38.)*.23;
	paint += vec3(1.,.506,.16)*light*(.81+.4*sunset)*(1.-rock*.8);
	float solar = smoothstep(.99923,.99965,relative);
	paint += vec3(1.,.957,.779)*solar*(1.-rock);
	float veil = (1.-smoothstep(.003,.126,el))*.537;
	COLOR = mix(paint,low,veil);
}

