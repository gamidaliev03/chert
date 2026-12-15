shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

varying vec2 xz;
void vertex(){
	xz=VERTEX.xz;
}

void fragment() {
	vec2 p=xz;
	float soil=speckle(p*.463+3.);
	vec3 slab=detail_tex(surfaces,vec2(1.,0.),p*.313);
	float grit=lumin(detail_tex(surfaces,vec2(.0),p*.41));
	float dust=lumin(detail_tex(surfaces,vec2(0.,1.),p*.739));
	vec3 grey=vec3(lumin(slab));
	vec3 limestone=mix(slab,grey,.46)*vec3(1.08,1.02,1.04);
	vec3 sand=vec3(.61,.52,.43)*(.63+.86*grit);
	float border=min(11.96-abs(p.x),8.99-abs(p.y));
	float stain=smoothstep(.48,.91,soil+.06*sin(p.x+p.y*5.))*(.61+.19*dust);
	vec3 ground=mix(limestone,sand,stain*.54);
	ground*=.973+.187*(grit-.38)+.31*(dust-.8);
	ground*=.83+.17*smoothstep(.0,.88,border);
	ALBEDO=ground;
	ROUGHNESS=.76+.2*stain;
	SPECULAR=.19;
	NORMAL_MAP=vec3(.5-clamp(dFdx(dust)*.081,-.08,.08),.5-clamp(dFdy(dust)*.103,-.08,.08),1.);
}

