shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Shutter blur for the current camera only. Weights follow the vanishing
// point and lateral slip. No previous frame, so no trails on camera cuts.
uniform sampler2D street : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 focus=vec2(.5,.45);
uniform vec2 sweep=vec2(0.);
uniform float run=0.;
uniform float flash=0.;
uniform bool light_mode=false;
uniform int stock=0;

// Grade the 3D scene in display space, never the HUD. A pure mix at
// both ends keeps black ink and luminous signs from growing a halo.
vec3 film(vec3 rgb){
	vec3 c=clamp(rgb,vec3(0.),vec3(1.));
	float y=dot(c,vec3(.2126,.7152,.0722));
	float shoulder=4.*y*(1.-y);
	vec3 ink=c;
	if(stock==1){
		vec3 tint=mix(vec3(-.036,.014,.051),vec3(.061,.026,-.059),smoothstep(.06,.86,y));
		ink+=shoulder*(tint+(c-y)*.097+vec3((y-.47)*.068));
	}else if(stock==2){
		// Simulate the retained silver with a luminance overlay; ease
		// the roll-off under street lamps and preserve the dark lane.
		vec3 silver=mix(2.*c*y,1.-2.*(1.-c)*(1.-y),smoothstep(.31,.69,y));
		ink=mix(c,silver,.48);
		ink=mix(ink,vec3(dot(ink,vec3(.2126,.7152,.0722))),.37);
		ink+=vec3(.002,.009,.017)*shoulder+vec3(.008,.012,.023)*(1.-smoothstep(.08,.48,y));
	}else{
		vec3 low=vec3(.043,-.011,.084);
		vec3 high=vec3(.071,-.007,.013);
		ink+=shoulder*(mix(low,high,smoothstep(.17,.77,y))+(c-y)*.23);
	}
	return clamp(ink,vec3(0.),vec3(1.));
}

void fragment(){
	vec2 p=SCREEN_UV;
	vec2 r=p-focus;
	vec2 q=vec2(r.x*1.08,r.y);
	float dist=length(q);
	float edge=smoothstep(.205,.603,dist);
	float lane=smoothstep(.175,.466,abs(r.x));
	float wall=max(lane,edge*.89);
	float strength=clamp(length(sweep)*6.+abs(run)+flash,0.,1.);
	vec2 v=(r*(.051*run+.026*flash)+sweep)*wall;
	vec3 here=textureLod(street,p,0.).rgb;
	vec3 result=here;
	if(wall*strength>.012){
		vec3 trace=here*.24;
		trace+=(textureLod(street,p-v*.26,0.).rgb+textureLod(street,p+v*.26,0.).rgb)*.2;
		if (light_mode){
			trace+=(textureLod(street,p-v*.50,0.).rgb+textureLod(street,p+v*.50,0.).rgb)*.18;
		}else{
			trace+=(textureLod(street,p-v*.48,0.).rgb+textureLod(street,p+v*.48,0.).rgb)*.12;
			trace+=(textureLod(street,p-v*.67,0.).rgb+textureLod(street,p+v*.67,0.).rgb)*.06;
		}
		result=mix(here,trace,smoothstep(.0,.44,wall*strength));
	}
	float rim=smoothstep(.37,.744,dist);
	result*=1.-rim*(.081*strength+.05*flash);
	result+=vec3(.073,.046,.014)*rim*flash;
	if (stock>0)result=film(result);
	COLOR=vec4(result,1.);
}
