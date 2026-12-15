shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"
uniform float night = 0.0;
uniform float floor_tone = 0.0;
varying vec3 pos;
varying vec3 nrm;

float line_aa(float d,float w) {
	float aa=max(.001,fwidth(d)*.71);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
float rim(float d,float w) {
	return 1.-smoothstep(w-.015,w+.015,abs(d));
}

vec3 quilt(vec2 uv,vec3 base) {
	vec2 q=(uv-.5)*2.;
	vec2 v=abs(q);
	float border=max(v.x,v.y);
	vec3 cream=vec3(.9,.68,.367);
	vec3 indigo=vec3(.075,.182,.229);
	vec3 wool=mix(base,indigo,line_aa(border-.865,.085));
	wool=mix(wool,cream,line_aa(border-.77,.013)+line_aa(border-.945,.019));
	float bead=length(vec2(fract((v.x>v.y?q.y:q.x)*10.)-.5,(border-.857)*9.));
	wool=mix(wool,cream,line_aa(bead-.236,.096));
	vec2 med=v*vec2(1.35,1.);
	float dia=med.x+med.y;
	vec2 tile=abs(fract(q*vec2(3.,2.)+.5)-.5);
	float tooth=tile.x+tile.y;
	float field=1.-smoothstep(.689,.728,border);
	wool=mix(wool,cream,line_aa(tooth-.34,.063)*field);
	wool=mix(wool,indigo,1.-smoothstep(.561,.591,dia));
	wool=mix(wool,cream,line_aa(dia-.48,.019)+line_aa(dia-.61,.025));
	float inside=min(dia,length(med)*1.24);
	wool=mix(wool,cream,1.-smoothstep(.259,.29,inside));
	wool=mix(wool,base,1.-smoothstep(.145,.174,dia));
	float thread=.08*sin(q.x*312.)+.05*sin(q.y*267.);
	return wool*(.896+thread*(1.-smoothstep(.003,.018,length(fwidth(q)))));
}

float rosette(vec2 uv) {
	vec2 p=fract(uv)-.5;
	float a=atan(p.y,p.x+.00001);
	float r=length(p);
	float petal=.155+.076*cos(6.*a);
	return 1.-smoothstep(petal-.011,petal+.011,r);
}
void vertex() {
	pos=VERTEX;
	nrm=NORMAL;
}
void fragment() {
	float id=floor(UV2.x+.5);
	vec3 c=COLOR.rgb;
	vec3 normal=abs(nrm);
	vec2 surface=normal.y>.56?pos.xz:vec2(normal.x>normal.z?pos.z:pos.x,-pos.y);
	float matte=.84;
	float shine=.0;
	bool room=id>50.;
	if (id==37. || id==52.) {
		vec3 wash=detail_tex(surfaces,vec2(0.,1.),surface*.385);
		float texture_grey=lumin(wash);
		float stains=speckle(surface*vec2(3.1,1.73))*.42+texture_grey*.63;
		c*=clamp(.74+texture_grey*.53,.72,1.18);
		if (id==52.) {
			matte=.56;
			float scuff=stains+.235*speckle(surface*28.);
			float chipped=smoothstep(.911,.952,scuff);
			c=mix(c,vec3(.669,.53,.347),chipped*.338);
		}
	} else if (id==38. || id==53.) {
		vec2 grain=surface;
		if (id==53.) {
			grain=vec2(surface.x*.694,surface.y*4.77);
			grain.x+=floor(grain.y)*.36;
			vec2 distance_to_join=abs(fract(grain)-.5);
			float knot=spot(floor(grain));
			c*=.802+.368*knot;
			c*=1.-.296*smoothstep(.478,.5,max(distance_to_join.x,distance_to_join.y));
			grain.y*=.19;
		}
		float twist=sin(grain.x*3.2+grain.y*7.);
		float oak=sin(grain.y*196.+twist*3.78+sin(grain.x*3.13)*1.28);
		c*=.944+.057*oak+.136*(speckle(grain*vec2(4.,117.))-.5);
		matte=.663;
	} else if (id==54.) {
		float cloudy=lumin(detail_tex(surfaces,vec2(0.,0.),surface*.627));
		vec2 p=surface*50.;
		float key=spot(floor(p));
		float shard=1.-smoothstep(.089,.235,length(fract(p)-.39-.21*vec2(key,spot(floor(p)+vec2(2.71)))));
		float scale=1.-smoothstep(.137,.92,length(fwidth(p)));
		c*=.963+.353*cloudy;
		c=mix(c,key>.55?vec3(.98,.87,.704):vec3(.141,.089,.056),shard*.48*scale);
		matte=.692;
	} else if (id==55. || id==58.) {
		vec2 pattern=surface*(id==55.?3.383:6.11);
		pattern.x+=floor(pattern.y)*.5;
		float rose=rosette(pattern);
		float petal=length(fract(pattern)-.5);
		float stem=line_aa(sin(pattern.y*3.141593)*.217+fract(pattern.x)-.5,.019);
		float curtain=.957+.044*cos(surface.x*61.);
		if (id==55.) {
			c*=curtain*(1.-.113*rose-.069*stem);
			c=mix(c,vec3(.706,.319,.168),rose*.248);
			c*=.93+.172*speckle(surface*3.);
		} else {
			c=mix(c,vec3(.962,.36,.109),rose*.91);
			c=mix(c,vec3(.94,.733,.371),1.-smoothstep(.029,.051,petal));
			c*=.956+.112*speckle(surface*32.);
		}
	} else if (id==56.) {
		c=quilt(UV,c);
	} else if (id==57. || id==67.) {
		vec2 tile=surface*(id==57.?5.246:2.96);
		vec2 d=abs(fract(tile)-.5);
		float seam=smoothstep(.471,.495,max(d.x,d.y));
		float shade=spot(floor(tile));
		c*=.854+.183*shade;
		if (id==67.) {
			float q=mod(floor(tile.x)+floor(tile.y),2.);
			c*=mix(vec3(1.),vec3(.759,.644,.583),q);
			c=mix(c,vec3(.159,.302,.274),smoothstep(.77,.802,d.x+d.y));
		}
		c=mix(c,vec3(.279,.195,.155),seam*.64);
		matte=.364;
	} else if (id==60.) {
		vec2 q=surface*4.516;
		q=vec2(q.x-q.y,q.x+q.y);
		vec2 diamond=abs(fract(q)-.5);
		float depth=max(diamond.x,diamond.y);
		float join=1.-smoothstep(.025,.068,length(diamond-.5));
		c*=1.129-.493*pow(depth*2.,4.);
		c=mix(c,vec3(.879,.589,.237),join*.569);
		matte=.576;
	} else if (id==61.) {
		c*=.824+.193*normal.z;
		matte=.239;
		shine=.286;
		EMISSION=c*.157;
	} else if (id==41.) {
		matte=.433;
		shine=.205;
	} else if (id==40.) {
		EMISSION=c*(.767+.329*night);
		matte=.625;
	} else if (id==39.) {
		c*=.963+.105*speckle(surface*55.);
	}
	if (room && normal.y<.65 && id!=60. && id!=61.) {
		float rise=smoothstep(-.027,.38,mod(pos.y+.02,3.36));
		c*=.755+.245*rise;
	}
	if (id==54. || id==53. || id==67.) {
		float near_wall=abs(abs(pos.x)-2.78);
		c*=.824+.176*smoothstep(.0,.38,near_wall);
		float from_window=clamp((pos.z+4.24)*.195,.0,1.);
		vec2 ray=vec2(pos.x+.529-from_window*1.37,pos.z+2.093);
		float edge=.129+.19*from_window;
		float light=(1.-smoothstep(1.667,1.667+edge,abs(ray.x)));
		light*=1.-smoothstep(2.274,2.274+edge,abs(ray.y));
		light*=.313+.687*smoothstep(.01,edge,abs(ray.x+.26))*smoothstep(.015,edge,abs(ray.y+.368));
		EMISSION=c*light*vec3(.93,.612,.32)*(1.-night);
	}
	ALBEDO=c;
	ROUGHNESS=matte;
	METALLIC=shine;
}
