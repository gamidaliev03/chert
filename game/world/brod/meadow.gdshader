shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://world/brod/samples.gdshaderinc"
uniform bool painted_base = false;
uniform vec4 paint : source_color = vec4(.42,.55,.30,1.);
uniform float snow = 0.;
uniform float autumn = 0.;
uniform float rain = 0.;
varying vec3 at;

void vertex() {
	at=(MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p=at.xz;
	float patch=speckle(p*.052);
	float sun=speckle(p*.24+3.);
	float broad=speckle(p*.012);
	vec3 turf=detail_tex(surfaces,vec2(1.),p*.368);
	vec3 soil=detail_tex(surfaces,vec2(1.,0.),p*.254);
	float grain=lumin(turf);
	vec3 pigment=mix(vec3(.22,.35,.20),vec3(.48,.602,.268),patch*.58+broad*.42);
	pigment=mix(pigment,painted_base ? paint.rgb : COLOR.rgb,.17);
	pigment*=clamp(.94+(grain-.37)*1.66+.23*(sun-.46),.55,1.5);
	float town=1.-max(smoothstep(66.,147.,abs(p.x)),smoothstep(128.,210.,abs(p.y-109.)));
	float shore=(1.-smoothstep(-.42,1.45,at.y+patch*.36))*(1.-town);
	float beach=max(shore,(1.-smoothstep(.12,.30,patch))*.76);
	vec3 sand=mix(vec3(.62,.50,.345),soil,.38)*(1.+.19*(sun-.5));
	pigment=mix(pigment,sand,beach);
	pigment=mix(pigment,pigment*vec3(1.34,.93,.74),autumn);
	float mountain=smoothstep(95.,164.,at.y)*smoothstep(2200.,2850.,-p.y);
	pigment=mix(pigment,vec3(.75,.82,.91)*(.94+.16*(sun-.5)),max(snow,mountain)*(.69+.31*patch));
	ALBEDO=pigment*(1.-rain*.17);
	ROUGHNESS=1.-.25*rain;
}
