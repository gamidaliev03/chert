shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

void fragment() {
	// A staggered daisy repeat in the cloth UVs, independent of its pleats.
	vec2 cloth=UV*vec2(5.6,10.2);
	vec2 cell=floor(cloth);
	cloth.x+=.5*mod(cell.y,2.);
	vec2 q=fract(cloth)-.5;
	float a=atan(q.y,q.x)+dot(cell,vec2(.31,.71));
	float r=length(q);
	float blur=clamp(fwidth(r),.025,.21);
	float petal=.249+.066*cos(6.*a);
	float flower=1.-smoothstep(petal-blur,petal+blur,r);
	float gold=1.-smoothstep(.066-blur*.53,.085+blur*.53,r);
	float cross_grain=sin(636.*UV.x)*cos(645.*UV.y);
	vec3 yarn=COLOR.rgb*(1.+.037*cross_grain);
	yarn=mix(yarn,vec3(.99,.933,.736),flower);
	yarn=mix(yarn,vec3(1.,.631,.204),gold);
	float hem=1.-smoothstep(.009,.015,abs(UV.y-.96));
	ALBEDO=mix(yarn,vec3(.851,.731,.486),hem);
	EMISSION=ALBEDO*.057;
	ROUGHNESS=.96;
}
