shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

// This is the painter's ground plan in metres. The rays are cut into the
// radial tile courses, so a single surface works up close and from the roof.
uniform float night = 0.0;
uniform float wet = 0.0;
uniform float winter = 0.0;
varying vec2 footprint;

void vertex() {
	footprint = VERTEX.xz;
}

float band(float d, float half_width, float edge) {
	return 1.0 - smoothstep(half_width - edge, half_width + edge, abs(d));
}

float edge_of_box(vec2 pos, vec2 size) {
	vec2 dv = abs(pos) - size;
	return length(max(dv, vec2(0.0))) + min(max(dv.x,dv.y),0.0);
}

void fragment() {
	vec2 p = footprint;
	vec2 side = abs(p);
	float pixel = max(.004, .55*length(fwidth(p)));
	float r = max(.0001,length(p));
	float angle = atan(p.y,p.x+.00001);
	float turns = angle / 6.283185307;
	// Running bond in the sandstone paths and small tesserae in the enamel.
	float shore = abs(r - 3.04)-.558;
	float river = abs(r - 7.39)-.578;
	float wave_band = min(shore,river);
	float enamel = 1.-smoothstep(-pixel,pixel,wave_band);
	float density = mix(2.5,6.,step(wave_band,0.));
	float ring = floor(r*density);
	float count = max(12.,floor((ring+.5)*.85)*6.);
	float phase = turns*count+mod(ring,2.)*.5;
	float arc = 6.283185307*(ring+.5)/(count*density);
	vec2 seams = abs(fract(vec2(phase,r*density))-.5);
	vec2 d = (.5-seams)*vec2(arc,1./density);
	float joint = min(d.x,d.y);
	float grain = spot(vec2(mod(floor(phase),count),ring));
	float bevel = 1. - smoothstep(.004-pixel,.009+pixel,joint);
	float relief = band(joint-.019,.006,pixel);
	float fade = 1.-smoothstep(.029,.118,pixel);
	float shadow = bevel*fade;
	vec3 ivory = vec3(.933,.803,.644);
	vec3 cream = vec3(.964,.883,.731);
	vec3 brick = vec3(.686,.332,.205);
	vec3 ochre = vec3(.928,.574,.175);
	vec3 gold = vec3(1.,.796,.338);
	vec3 jade = vec3(.097,.492,.503);
	vec3 deep = vec3(.097,.242,.332);
	vec3 blue = vec3(.169,.593,.675);
	vec3 base = mix(ivory,cream,.39+.27*cos(12.*angle));
	float spoke = abs(fract(turns*24.+.5)-.5)*2.;
	float long_ray = .5+.5*cos(angle*12.);
	float cut = (r-3.31)*.242 + spoke*.945 - .742-long_ray*.103;
	float ray = 1.-smoothstep(-pixel*.75,pixel*.75,cut);
	vec3 shine = mix(ochre,gold,smoothstep(.43,.47,spoke));
	base = mix(base,shine,ray);
	base = mix(base,brick,band(cut,.021,pixel*.6));
	float counterpoint = abs(fract(turns*24.)-.5)*2.;
	float tip = (6.85-r)*.74+counterpoint-.76;
	base=mix(base,brick,step(r,7.)*(1.-smoothstep(-pixel,pixel,tip)));
	base=mix(base,gold,step(r,7.)*band(tip+.23,.048,pixel));
	// Two waves in lapis, green ceramic and white limestone.
	float bend = mix(12.,24.,step(5.,r))*angle;
	float flow = r-mix(3.04,7.39,step(5.,r))-.237*sin(bend);
	vec3 current = mix(deep,jade,smoothstep(-.18,-.078,flow));
	current=mix(current,blue,smoothstep(.155,.24,flow));
	current=mix(current,cream,band(flow,.077,pixel));
	current=mix(current,gold,band(flow+.186,.026,pixel));
	base=mix(base,current,enamel);
	float rim = min(abs(wave_band),abs(r-10.945)-.237);
	base=mix(base,deep,band(rim,.087,pixel));
	base=mix(base,gold,band(rim,.029,pixel));
	float outer = abs(r-10.945);
	base=mix(base,brick,1.-smoothstep(.196-pixel,.196+pixel,outer));
	float diamond = abs(fract(turns*72.)-.5)*.51+outer;
	base=mix(base,gold,1.-smoothstep(.12-pixel,.12+pixel,diamond));
	// Inlaid lines from the sun continue across the public dance floor.
	base=mix(base,jade,band(r-8.286,.035,pixel));
	base=mix(base,brick,band(r-10.427,.028,pixel));
	base=mix(base,mix(vec3(.645,.561,.493),ivory,.46),smoothstep(11.5-pixel,11.5+pixel,r));
	base=mix(base,deep,band(r-11.574,.037,pixel));
	float stone = lumin(detail_tex(surfaces,vec2(1.,0.),p*.385));
	float patina = lumin(detail_tex(surfaces,vec2(0.,1.),p*.42));
	base *= .955+grain*.108+clamp((stone-.68)*.39,-.139,.12)+(patina-.75)*.212;
	base=mix(base,base*vec3(.52,.477,.429),shadow*.79);
	base+=relief*fade*.037;
	// Soft contact at furniture legs and cool leaf shadows under the trees.
	// Symmetry uses only one evaluation of each shape for all four corners.
	vec2 q = side-vec2(7.06,7.48);
	vec2 b = vec2(dot(q,vec2(.727,-.686)),dot(q,vec2(.686,.727)));
	float bench = edge_of_box(b,vec2(1.16,.27));
	float leg = length(abs(b)-vec2(.877,.187));
	float foot = length(side-vec2(5.165,8.98));
	float pot = length(side-vec2(10.49,2.41));
	pot=min(pot,length(vec2(side.x-2.55,p.y+10.61)));
	float entrance = length(vec2(side.x-2.61,p.y-10.91));
	float contact = min(min(foot-.135,entrance-.43),min(pot-.79,r-2.287));
	float occ = .30*(1.-smoothstep(-.15,.19,contact))+.17*(1.-smoothstep(.0,.67,contact));
	occ += .25*(1.-smoothstep(-.29,.58,bench))+.36*(1.-smoothstep(.02,.173,leg));
	occ += .233*(1.-smoothstep(.57,2.48,pot))*(.72+.47*grain);
	float lamp = 1.-smoothstep(.0,4.24,foot);
	float gate = 1.-smoothstep(.0,3.93,entrance);
	float winter_mix = winter*smoothstep(8.525,12.45,r)*.58;
	base=mix(base,vec3(.877,.912,.955),winter_mix);
	base *= (1.-min(.7,occ))*mix(.889,1.,night);
	float glaze = wet*(.52+.45*patina);
	ALBEDO = base*(1.-glaze*.19);
	SPECULAR = .18+glaze*.23+enamel*.106;
	ROUGHNESS = clamp(.861-glaze*.337-enamel*.178+shadow*.14,.288,.92);
	EMISSION = base * night * (vec3(1.,.622,.294)*(.261*lamp+.252*gate)
		+ vec3(.31,.9,1.)*(.26*(1.-smoothstep(2.29,4.77,r)))+vec3(.029));
}
