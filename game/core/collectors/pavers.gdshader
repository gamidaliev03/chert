shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

varying vec2 p;

void vertex() {
	p = VERTEX.xz + vec2(24.,0.);
}

void fragment() {
	vec3 tarmac = detail_tex(surfaces, vec2(0.),p*.387);
	vec3 block = detail_tex(surfaces, vec2(1.,0.),p*.35);
	float dirt = speckle(p*.52)*.62 + speckle(p*.157)*.38;
	float rub = lumin(tarmac);
	float wear = smoothstep(.28,.5,rub+sin(p.x*11.1)*.04);
	float verge = smoothstep(3.34,3.42,abs(p.y));
	float concrete = step(8.,p.x)*(1.-step(24.,p.x))+step(40.,p.x);
	vec3 slate = vec3(.36,.391,.445)*(.78+.61*rub);
	vec3 stone = block*vec3(1.11,1.03,.91);
	vec3 paint = mix(stone,slate,concrete*(1.-verge));
	vec2 slab = vec2(p.x/1.48,p.y/1.14);
	vec2 joints = abs(fract(slab)-.5);
	float seam = smoothstep(.485,.499,max(joints.x,joints.y));
	paint *= 1.-.114*seam*(1.-verge)*(1.-concrete);
	float stop = 1.-smoothstep(.099,.123,abs(abs(p.y)-3.32));
	float edge = step(.32,fract(p.x*.53))*(1.-smoothstep(.036,.055,abs(abs(p.y)-3.0)));
	float zebra = (1.-smoothstep(.265,.286,abs(fract(p.x*.57)-.5))) * (1.-smoothstep(2.1,2.2,abs(p.y)));
	zebra *= step(40.6,p.x)*(1.-step(47.65,p.x));
	float bay = (1.-smoothstep(.056,.077,abs(abs(p.y)-2.47))) * step(9.,p.x)*(1.-step(22.7,p.x));
	float diagonal = step(.0,sin(p.x*6.75+p.y*7.27)) * step(2.5,abs(p.y))*(1.-step(3.23,abs(p.y)));
	diagonal *= step(9.,p.x)*(1.-step(22.7,p.x));
	paint = mix(paint,vec3(.91,.82,.625),max(.55*zebra,max(edge,bay))*(.27+.49*wear));
	paint = mix(paint,vec3(.98,.65,.22),max(stop,diagonal*.66)*(.5+.39*wear));
	paint *= .92+.13*dirt;
	float patch = smoothstep(.684,.77,dirt+rub*.21);
	NORMAL = normalize(NORMAL + vec3(.021*(rub-.5),.038*(block.r-.45),.0));
	ALBEDO = paint*mix(1.,.81,patch);
	ROUGHNESS = mix(.935,.32,patch);
	SPECULAR = .21+.32*patch;
}
