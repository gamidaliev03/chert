shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform float wind=.0;
uniform float phase=.0;
void vertex() {
	float u=UV.y;
	float wave=sin(phase*12.-u*11.);
	float slack=sin(u*3.2);
	VERTEX.y+=u*(.356*wind-.33)+(.051+.157*wind)*wave*u+.151*slack;
	VERTEX.x+=u*wind*.254*sin(phase*4.17-u*6.);
	VERTEX.z*=.56+wind*.44;
}
void fragment() {
	float x=UV.x;
	float y=UV.y;
	float band=step(.35,fract(y*56.));
	float token=step(.07,x)*step(x,.863-.31*fract(floor(y*56.)*.475));
	float barcode=step(.862,y)*step(y,.955)*step(.5,fract(x*14.2));
	float red=step(.69,y)*step(y,.74)*step(.12,x)*step(x,.88);
	ALBEDO=mix(vec3(1.,.973,.798),vec3(.27,.249,.214),max(barcode,band*token)*.763);
	ALBEDO=mix(ALBEDO,vec3(.891,.215,.103),red);
	ROUGHNESS=.79;
	EMISSION=ALBEDO*.18;
}

