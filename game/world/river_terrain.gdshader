shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://world/brod/samples.gdshaderinc"

uniform float darkness = 0.;
uniform float autumn = 0.;
uniform float snow = 0.;
uniform float wet = 0.;
varying vec3 point;
varying float exposure;

void vertex() {
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	exposure=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}

void fragment() {
	vec2 p=point.xz;
	float near=1.-smoothstep(34.,228.,distance(CAMERA_POSITION_WORLD,point));
	float field=speckle(p*.026+vec2(7.12,15.2));
	float stand=speckle(p*.088+3.16*field);
	float roots=speckle(p*.245+vec2(field,stand));
	float turf=lumin(detail_tex(surfaces,vec2(1.),p*.39));
	float rock=lumin(detail_tex(surfaces,vec2(.0),p*.19));
	float pale=smoothstep(.42,.86,field*.56+stand*.44);
	float steep=1.-smoothstep(.63,.889,exposure);
	float high=smoothstep(2.,39.,point.y);
	float sand=1.-smoothstep(-.14,1.93,point.y+.24*roots);
	vec3 grass=mix(vec3(.204,.345,.214),vec3(.501,.579,.279),pale);
	grass*=.941+(roots-.5)*.218+(turf-.395)*.92*near;
	grass=mix(grass,grass*vec3(1.32,1.02,.77),autumn);
	vec3 earth=mix(vec3(.377,.332,.285),vec3(.669,.545,.374),field);
	earth*=.914+.198*stand+(rock-.353)*.63*near;
	float bend=-44.7+4.8*sin((p.y+88.)*.053)+1.1*sin(p.y*.16);
	float along=smoothstep(-176.,-145.,p.y)*(1.-smoothstep(-68.,-49.,p.y));
	float trail=(1.-smoothstep(.47,1.18+.42*roots,abs(p.x-bend)))*along;
	float erosion=steep*mix(.21,.85,stand)+.25*(1.-smoothstep(.09,.23,roots));
	vec3 ground=mix(grass,earth,clamp(max(max(erosion,sand),trail)*.927,.0,1.));
	vec3 forest=mix(vec3(.123,.222,.197),vec3(.279,.412,.294),stand);
	ground=mix(ground,forest,(1.-near)*(.17+.411*high+.17*field));
	ground=mix(ground,vec3(.73,.80,.87)*(.976+.21*(roots-.5)),snow*(1.-.48*trail));
	ALBEDO=ground*(1.-.197*wet);
	ROUGHNESS=.97-.23*wet;
}
