shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

uniform int district = 0;
uniform float half_road = 5.1;
uniform float distance_to_port = 376.;
uniform float sunset = .0;

// The path UV is the physical sideways offset and the distance from the
// starting grid. Paint and joints stay level through banking and hairpins.
float curb_line(float d,float w) {
	float aa=max(fwidth(d)*.71,.002);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}

vec3 cobbles(vec2 p,vec3 stone,vec3 grit) {
	float curve = district==1 ? .089 : .033;
	vec2 row=vec2(p.x,p.y+curve*p.x*p.x);
	vec2 grid=row*vec2(3.06,4.84);
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 block=floor(grid);
	vec2 q=abs(fract(grid)-.5);
	float key=spot(block);
	float bevel=max(q.x+.21*pow(q.y*2.,5.)*.12,q.y);
	float scale=length(fwidth(row))*3.6;
	float level=1.-smoothstep(.032,.63,scale);
	float joint=smoothstep(.425-.32*scale,.497+.12*scale,bevel);
	vec3 stone_tint=mix(vec3(.84,.865,.91),vec3(1.14,1.05,.95),key);
	vec3 pigment=mix(stone,grit,.27)*mix(vec3(1.),stone_tint,level);
	pigment *= 1. + level*(.136*smoothstep(.276,.43,bevel)-.37*joint);
	return pigment;
}

void fragment() {
	float x = UV.x;
	float s = UV.y;
	float kind = floor(UV2.x+.5);
	vec3 paint = COLOR.rgb;
	float shine = 0.;
	if (kind<.5) {
		vec3 stone=detail_tex(surfaces,vec2(1.,0.),UV*.286);
		vec3 aggregate=detail_tex(surfaces,vec2(0.),UV*.256);
		float wear=speckle(UV*vec2(1.72,.393));
		vec3 land=mix(vec3(.51,.489,.458),vec3(.318,.327,.365),float(district==2));
		if (district==0) {
			paint=cobbles(UV*vec2(.90,.94),stone*vec3(1.06,.998,.87),aggregate);
			float trace=curb_line(abs(x)-1.61,.38);
			paint*=1.003-.045*trace;
		} else {
			paint=cobbles(UV,stone*land*1.73,aggregate);
			shine=.261+.43*wear;
		}
		float distance_in=half_road-abs(x);
		float channel=curb_line(distance_in-.394,.328);
		paint*=1.-.18*channel;
		paint*=.72+.28*smoothstep(.0,.68,distance_in);
		float stripes=curb_line(distance_in-.467,.054);
		float split=curb_line(distance_in-.714,.047);
		float double_edge=district==0 ? .0 : split;
		float broken=step(.46,fract((s+.83)/5.94))*curb_line(x,.047);
		float center=district==0 ? broken*.24 : .0;
		if (district==2) {
			center+=.19*curb_line(abs(x)-.84,.049);
			center+=.37*curb_line(abs(x)-.84,.021);
		}
		float coverage=clamp(wear+.42,.52,1.);
		paint=mix(paint,vec3(.904,.829,.651),clamp(stripes+center,.0,1.)*coverage);
		paint=mix(paint,vec3(.967,.626,.188),double_edge*coverage);
		float race=min(abs(s),abs(s-distance_to_port));
		float patch=curb_line(race-.307,.307);
		float squares=mod(floor((x+half_road)*1.63)+floor(s*1.63),2.);
		vec3 first=mix(vec3(.985,.925,.761),vec3(.095,.207,.251),squares);
		paint=mix(paint,first,patch*.97);
		if (s>distance_to_port+2.5 && s<distance_to_port+32.) {
			float stopper=curb_line(mod(s-.36*abs(x)-distance_to_port,3.1)-1.55,.13);
			paint=mix(paint,vec3(1.,.769,.254),stopper*.65*coverage);
		}
		if (s<-.66 && s>-12.) {
			float line=curb_line(mod(s+1.16,3.85)-1.97,.053);
			float side=curb_line(mod(x+1.31,2.62)-1.31,.056);
			float box=max(line*step(.33,abs(mod(x+1.31,2.62)-1.31)),side*step(1.18,mod(s+1.16,3.85)));
			paint=mix(paint,vec3(.975,.86,.561),box*coverage);
		}
		paint*=.781+.092*wear;
	} else if (kind<1.5) {
		float stripe=floor((s-.144*UV.x)*.87);
		vec3 first=district==0 ? vec3(.71,.865,.584) : vec3(.105,.68,.63);
		vec3 second=district==0 ? vec3(.957,.638,.197) : vec3(1.,.721,.219);
		paint=mix(first,second,mod(stripe,2.));
		paint*=.82+.117*lumin(detail_tex(surfaces,vec2(0.),UV*.554));
		paint*=.77+.23*curb_line(fract((s-.144*UV.x)*.87)-.5,.487);
	} else if (kind<2.5) {
		paint=detail_tex(surfaces,vec2(1.,0.),UV*.338)*vec3(1.07,1.005,.91);
		paint*=.639+.16*smoothstep(half_road+.28,half_road+.79,abs(x));
	} else if (kind<3.5) {
		vec3 turf=detail_tex(surfaces,vec2(1.),UV*.154);
		float bands=speckle(UV*.081);
		paint*=.732*mix(vec3(.38,.59,.32),turf*vec3(1.04,1.,.79),.63)*(.86+.36*bands);
	} else if (kind<4.5) {
		vec3 brick=detail_tex(fronts,vec2(.0,1.),UV*.361);
		paint*=mix(vec3(lumin(brick)),brick,.53)*vec3(1.17,1.11,1.04);
	} else if (kind>5.5) {
		float seam=curb_line(fract(UV.x*4.4)-.5,.476);
		paint*=.81+.22*seam+.053*speckle(UV*vec2(23.,.71));
	}
	ALBEDO=paint;
	ROUGHNESS=.91-.499*shine;
	SPECULAR=.09+.39*shine;
	EMISSION=paint*sunset*.059;
}
