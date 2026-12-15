shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

// UV is chainage in metres. UV2 contains the moving outer and inner
// kerbs. The packed red channel marks standing water in the wheel tracks.
uniform vec3 sun_dir=vec3(-.4,.4,-.82);
uniform vec3 patrol_a;
uniform vec3 patrol_b;
uniform vec3 patrol_c;
uniform vec3 leader;
uniform vec2 beam;
uniform float flash=.0;
uniform float stopping=.0;
uniform float boost=.0;
varying vec3 ground;

void vertex() {
	ground=VERTEX;
}

float line(float d,float r) {
	float aa=max(fwidth(d)*.64,.004);
	return 1.-smoothstep(r-aa,r+aa,abs(d));
}

float fringe(float k,float s) {
	return line(mod(s-k,9.)-4.5,2.48)*line(k,.076);
}

float pool(vec3 car) {
	vec3 v=ground-car;
	return max(.0,1.-length(v*vec3(.23,.51,.11)));
}

void fragment() {
	float x=UV.x;
	float s=UV.y;
	float bank=abs(x);
	float curb=UV2.x-bank;
	float offset=bank-UV2.y;
	float crosswalk=COLOR.g;
	float overpass=smoothstep(384.,463.,s)-smoothstep(626.,708.,s);
	float divider=smoothstep(416.,431.,s)-smoothstep(665.,681.,s);
	vec3 aggregate=detail_tex(surfaces,vec2(.0),UV*vec2(.178,.186));
	float scale=length(fwidth(UV));
	float grit=clamp(.67+1.46*(lumin(aggregate)-.22),.31,1.42);
	float drip=speckle(UV*vec2(1.42,.41));
	float dark=speckle(UV*vec2(.31,.127)+vec2(14.413,5.13));
	float fractures=smoothstep(.49,.751,drip*.41+dark*.64);
	float puddle=smoothstep(.14,.68,COLOR.r*1.4+(.213*drip-.104));
	float guide=.5*(UV2.x+UV2.y);
	float d=abs(bank-guide);
	float wheels=1.-smoothstep(.28,.76,abs(d-.72));
	float paint_wear=clamp(.42+drip*.56+grit*.19,.45,1.);
	float wet=clamp(.174+.39*dark+.195*fractures-.16*wheels+puddle,.0,1.);
	vec3 tar=vec3(.301,.336,.391)*grit;
	tar*=.903+.123*drip-.05*wheels;
	tar*=1.-.24*wet;
	tar*=.64+.36*smoothstep(.0,.68,min(curb,offset+9.*(1.-divider)));
	float rain_gutter=line(curb-.214,.144);
	tar*=1.-.23*rain_gutter;
	float double_line=line(bank-.143,.049)*(1.-divider);
	float border=line(curb-.361,.064)+divider*line(offset-.46,.066);
	float lane=fringe(bank-guide,s);
	float parking=line(mod(s,5.25)-2.63,.058)*step(5.3,bank)*(1.-smoothstep(2.,39.,s));
	float road_edge=line(curb-.673,.047);
	float shoulder=line(offset-.779,.045)*divider;
	float both=max(road_edge,shoulder);
	float scuff=clamp(.77+dark*.3,.5,1.);
	float split_zone=smoothstep(385.,394.,s)-smoothstep(419.,422.,s);
	float diverge=step(bank,(s-385.)*.054)*split_zone;
	float fork=line(mod(s-bank*1.18,3.)-1.5,.265)*diverge;
	float check=min(abs(s-302.),min(abs(s-738.),abs(s-1146.)));
	float finish=line(check,.68);
	float squares=mod(floor((s-302.)/.68)+floor(x/.68),2.);
	vec3 white=vec3(.989,.933,.802);
	vec3 ochre=vec3(1.,.627,.167);
	vec3 tar_paint=mix(tar,white,clamp(lane+double_line+border+parking,0.,1.)*paint_wear*(1.-crosswalk));
	tar_paint=mix(tar_paint,ochre,max(both,fork)*paint_wear);
	float zebra=line(mod(bank+.6,1.2)-.6,.32)*crosswalk*step(1.,curb);
	tar_paint=mix(tar_paint,white,clamp(zebra*paint_wear,.0,1.));
	tar_paint=mix(tar_paint,mix(vec3(.063,.184,.203),white,squares),finish*scuff);
	float grading=step(960.,s)*(1.-smoothstep(1123.,1161.,s));
	tar_paint=mix(tar_paint,tar_paint*vec3(1.08,.969,.907),grading);
	vec3 view=normalize((INV_VIEW_MATRIX*vec4(VIEW,.0)).xyz);
	vec3 reflect_dir=reflect(-view,vec3(0.,1.,0.));
	float rim=pow(1.-clamp(view.y,.0,1.),2.15);
	vec3 sky=mix(vec3(.96,.715,.484),vec3(.34,.69,.88),smoothstep(.04,.421,reflect_dir.y));
	float sun=pow(max(.0,dot(reflect_dir,sun_dir)),105.);
	vec2 warped=ground.xz+reflect_dir.xz*(6.44/max(.24,reflect_dir.y));
	float row=fract(warped.y*.036);
	float horizon=smoothstep(.13,.78,abs(reflect_dir.x)+.12*dark);
	vec2 wall=vec2(warped.y*.199,reflect_dir.y*3.21)+vec2(drip-.5,dark-.5)*.302;
	vec3 windows=detail_tex(fronts,vec2(.0),wall);
	vec3 facade=mix(vec3(.35,.186,.113),vec3(.81,.568,.332),row);
	vec3 mirrored=mix(sky,windows*.69+facade*.392,horizon*(1.-.47*overpass));
	float sheen=rim*(.068+.171*wet)+puddle*(.14+.31*rim);
	vec3 reflected=mirrored*sheen*mix(.77,1.,drip)+vec3(1.,.604,.23)*sun*(.046+.227*wet);
	vec3 sirens=vec3(.11,.346,1.)*flash+vec3(1.,.114,.043)*(1.-flash);
	float emergency=max(max(pool(patrol_a),pool(patrol_b)),pool(patrol_c));
	vec3 tail=leader;
	tail.xz-=beam*2.1;
	vec2 rel=ground.xz-tail.xz;
	float side=abs(dot(rel,vec2(beam.y,-beam.x)));
	float longi=dot(rel,beam);
	float lamp=line(side-.575,.235)*.3+max(.0,1.-side*.61)*.64;
	float brake=lamp*(1.-smoothstep(.0,3.6,abs(longi)));
	vec3 aura=vec3(.981,.045,.025)*(.052+.43*stopping);
	aura+=vec3(.104,1.,.842)*boost*.72;
	ALBEDO=tar_paint*(1.-.283*puddle);
	SPECULAR=.157+.199*wet;
	ROUGHNESS=mix(.729,.262,wet)+.068*drip;
	EMISSION=reflected+sirens*emergency*emergency*.26+aura*brake;
}

