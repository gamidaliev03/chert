shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"
#include "res://world/brod/rain.gdshaderinc"

uniform float night = 0.;
uniform float wet = 0.;
uniform int season = 0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float line(float t,float width,float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(t));
}

float joints(vec2 p, float aa) {
	vec2 gap = .5-abs(fract(p)-.5);
	return line(min(gap.x,gap.y),.018,aa)*(1.-smoothstep(.07,.52,aa));
}

vec3 mosaic(vec2 v,float aa,vec3 paint) {
	// Compass rose in pale granite, a sandstone ring and eight slate points.
	float radius=length(v);
	vec2 a=abs(v);
	vec2 b=abs(vec2(v.x+v.y,v.x-v.y))*.7071068;
	vec3 cream = vec3(.93,.841,.719);
	vec3 slate = vec3(.226,.325,.399);
	float points = max(.0,1.992-max(a.x,a.y)-min(a.x,a.y)*4.14);
	float shade = step(.0,v.x*v.y)*.23;
	float spokes = max(.0,1.536-max(b.x,b.y)-min(b.x,b.y)*3.95);
	vec3 marble=mix(cream,paint,.22);
	marble=mix(marble,slate*1.28,smoothstep(.0,aa,spokes));
	marble=mix(marble,mix(paint,slate,shade),smoothstep(.0,aa,points));
	marble=mix(marble,cream,line(radius-.249,.052,aa));
	marble=mix(marble,paint,line(radius-2.171,.101,aa));
	marble=mix(marble,slate,line(radius-2.46,.083,aa));
	return marble;
}

void fragment() {
	int k = int(round(UV2.x));
	float aa=clamp(length(fwidth(UV))*.33,.001,.35);
	vec3 c=COLOR.rgb;
	float br=speckle(wp.xz*.422);
	bool tar=k==1 || k==4;
	float grain = lumin(detail_tex(surfaces,tar ? vec2(.0) : vec2(1.,.0),wp.xz*.547));
	float shine=.1;
	if (k==0 || k==7 || k==2 || k==3) {
		vec2 p = UV * (k==0 ? vec2(1.39,2.38) : vec2(2.348,3.35));
		p.x+=step(.5,fract(p.y*.5))*.5;
		if (k==0) {
			vec2 ribbon=abs(fract(UV/4.8)-.5)*4.8;
			c*=1.-line(min(ribbon.x,ribbon.y),.098,aa)*.094;
		}
		if (k==2) {
			vec2 v=UV/UV2.y;
			c=mix(vec3(.68,.677,.627),mosaic(v,aa,COLOR.rgb),line(length(v),2.623,aa));
			c=mix(c,COLOR.rgb,line(max(abs(v.x),abs(v.y))-3.43,.115,aa));
			shine=.254;
		}
		if (k==3) {
			c=mix(vec3(.78,.764,.71),c,smoothstep(2.01-aa,2.01+aa,max(abs(UV.x),abs(UV.y)-.29)));
			c=mix(c,vec3(.89,.663,.307),line(UV.x+1.715,.164,aa));
		}
		c*=.956+.182*(spot(floor(p))-.5)+(grain-.62)*.747+.119*(br-.5);
		c*=1.-joints(p,aa*2.31)*.252;
	} else if (k==1) {
		c*=.99+clamp((grain-.36)*1.48,-.26,.34)+(br-.5)*.19;
		c*=1.-line(abs(UV.y)-.76,.26,aa)*.082;
		float edge=abs(UV.y)-UV2.y;
		c=mix(c,vec3(.788,.78,.699),line(edge+.188,.052,aa)*.87);
		c=mix(c,vec3(.839,.748,.569),line(UV.y,.043,aa)*line(fract(UV.x*.19)-.5,.194,aa*.19));
		c=mix(c,vec3(.69,.638,.565),line(edge+.05,.076,aa));
	} else if (k==4) {
		c*=.95+clamp((grain-.36)*.866,-.18,.22);
		c=mix(vec3(.255,.31,.37),c,smoothstep(.042,.237,grain+.16*br));
	} else if (k==6) {
		c*=.972+(grain-.62)*.69;
		c*=1.-line(fract(UV.y*.876),.038,aa)*.42;
		c*=1.-line(abs(UV.x)-.15,.038,aa)*.25;
	} else {
		vec2 a=abs(UV);
		c*=1.-line(fract(UV.y*14.)-.5,.241,aa*14.)*line(a.y,.224,aa)*line(a.x,.112,aa)*.8;
		shine=.5;
	}
	float film=wet*smoothstep(.35,.72,br+.27*(grain-.5));
	float snow=float(season==2)*(.58+.39*br)*(tar ? .26 : .87);
	c=mix(c,vec3(.86,.894,.938),snow);
	c*=1.-wet*.19-film*.17;
	ALBEDO=c;
	SPECULAR=shine+.31*film;
	ROUGHNESS=.91-.41*film-.23*shine;
	EMISSION=c*night*(tar ? .013 : .046);
	if (film>.01 && brod_drizzle>.015 && length(VERTEX)<19.) {
		EMISSION+=vec3(.37,.56,.76)*rain_sheen(wp.xz,length(VERTEX))*film;
	}
}

