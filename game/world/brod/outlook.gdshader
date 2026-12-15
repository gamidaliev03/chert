shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D outlook : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float daylight = 1.;
uniform float dusk = .0;
uniform float rain = .0;
uniform float width = .62;
uniform float crop_height=.86;
uniform float travel=.119;
uniform float offset = .54;

float random_drop(vec2 p) {
	vec3 nd=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	nd+=dot(nd,nd.yzx+33.33);
	return fract((nd.x+nd.y)*nd.z);
}

void fragment() {
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	vec2 sample_uv=vec2(offset+(UV.x-.5)*width,.49+(UV.y-.5)*crop_height);
	sample_uv+=vec2(clamp(-ray.x,-1.,1.)*travel,clamp(ray.y,-1.,1.)*.055);
	sample_uv=clamp(sample_uv,vec2(.005),vec2(.995));
	float streak=.0;
	if (rain>.01) {
		vec2 cell=UV*vec2(74.,21.);
		float lane=random_drop(vec2(floor(cell.x),0.));
		cell.y-=TIME*(.23+lane*.68);
		float drop=random_drop(floor(cell));
		vec2 local=fract(cell)-vec2(.5,.32);
		local.x+=.14*sin(cell.y*1.35+lane*18.);
		streak=(1.-smoothstep(.0,.056,abs(local.x)))*smoothstep(.16,.89,drop);
		float bulb=1.-smoothstep(.02,.18,length(local*vec2(1.,2.73)));
		sample_uv+=local*bulb*.097*rain;
		streak=rain*(streak*.18+bulb*.31);
	}
	vec3 town=texture(outlook,sample_uv).rgb;
	float contrast=dot(town,vec3(.27,.62,.11));
	float lamps=smoothstep(.81,.96,contrast)*smoothstep(.12,.34,sample_uv.y);
	vec3 evening=town*vec3(.11,.20,.36)+vec3(1.,.55,.22)*lamps*.66;
	vec3 morning=mix(town,town*vec3(1.12,.62,.47)+vec3(.22,.07,.05),dusk*.83);
	vec3 light=mix(evening,morning,daylight);
	light=mix(light,vec3(.26,.33,.41)*(.49+contrast)*(.33+.64*daylight),rain*.53);
	vec2 edge=min(UV,1.-UV);
	float frame=smoothstep(.0,.048,min(edge.x,edge.y));
	float pane=1.-smoothstep(.0,.085,abs(UV.x+.34*UV.y-.38-ray.x*.12));
	ALBEDO=light*(.81+.19*frame)+vec3(.057,.069,.076)*pane+vec3(streak);
}
