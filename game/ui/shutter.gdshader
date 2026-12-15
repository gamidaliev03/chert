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
	COLOR=vec4(result,1.);
}
