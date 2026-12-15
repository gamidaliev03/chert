shader_type spatial;
render_mode diffuse_lambert,specular_schlick_ggx;
uniform vec4 ink: source_color=vec4(.7,.1,.15,1.);
uniform bool stripe=false;
varying float band;
void vertex(){
	band=abs(NORMAL.y);
}
void fragment(){
	vec3 ball=ink.rgb;
	if(stripe) ball=mix(ball,vec3(1.,.943,.816),smoothstep(.52,.6,band));
	float edge=1.-max(0.,dot(VIEW,NORMAL));
	vec3 reflected=reflect(-VIEW,NORMAL);
	float gleam=1.-smoothstep(.165,.32,distance(reflected,normalize(vec3(-.46,.64,.61))));
	float gleam2=(1.-smoothstep(.11,.35,distance(reflected,normalize(vec3(.37,.62,.74)))))*.39;
	ALBEDO=ball*(1.-edge*.53);
	EMISSION=ball*.083+vec3(1.,.949,.83)*(gleam+gleam2)*.864;
	ROUGHNESS=.236;
	SPECULAR=.52;
}

