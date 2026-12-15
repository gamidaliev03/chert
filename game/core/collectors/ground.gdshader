shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 hue : source_color = vec4(1.);
uniform float amount = 1.;
uniform float shadow = .52;
uniform float spin = .0;
uniform int shape = 0;
uniform float strength = .0;

void fragment() {
	vec2 p = (UV-vec2(.5))*2.;
	float r = length(p);
	float a = atan(p.y,p.x);
	float k = .0;
	float shade = 0.;
	if (shape==0) {
		shade = (1.-smoothstep(.07,.83,r))*shadow;
		float arc = smoothstep(-.67,-.45,cos(a*5.+spin*.68));
		float ring = 1.-smoothstep(.028,.058,abs(r-.828));
		k = ring * mix(.29,1.,arc) + strength*.24*(1.-smoothstep(.51,.87,r));
	} else if (shape==1) {
		float scale = .75+.045*cos(spin*3.6);
		float ring = 1.-smoothstep(.028,.073,abs(r-scale));
		float arc = smoothstep(-.62,-.41,cos(a*3.+spin*1.41));
		k = (.16+strength*.28)*(1.-smoothstep(scale-.07,scale,r)) + ring * mix(.39,.97,arc);
	} else if (shape==2) {
		float band = 1.-smoothstep(.862,.952,abs(p.x));
		float stripe = 1.-smoothstep(.15,.24,abs(fract(p.y*3.5+abs(p.x)*.33-spin*1.54)-.5));
		k = (.14+.36*stripe+.13*strength)*band + .82*(1.-smoothstep(.024,.055,abs(abs(p.x)-.905)));
		k *= 1.-smoothstep(.92,1.,abs(p.y));
	} else {
		float spread = .183+.749*strength;
		k = (.69*(1.-smoothstep(.019,.061,abs(r-spread))) + .18*(1.-smoothstep(spread-.13,spread,r)));
	}
	float opacity = clamp(k*amount*hue.a,0.,1.);
	ALBEDO = mix(vec3(.035,.045,.068),hue.rgb,opacity/max(.0001,opacity+shade));
	ALPHA = min(1.,opacity+shade);
}
