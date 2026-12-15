shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

uniform float night = 0.;
uniform float wet = 0.;
uniform int season = 0;
uniform sampler2D panorama : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 position_m;
varying vec3 world_normal;

void vertex(){
	position_m = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_normal = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	float type = floor(UV2.x+.5);
	vec3 pos = position_m;
	vec2 wall = vec2(abs(world_normal.x)>.70 ? pos.z : pos.x, -pos.y);
	float near = 1.-smoothstep(32.,96.,length(pos-CAMERA_POSITION_WORLD));
	float upward = smoothstep(.22,.90,world_normal.y);
	float damp = wet*upward;
	float plaster = lumin(detail_tex(surfaces,vec2(.0,1.),wall*.298));
	// Stone, shutters and tiles are sampled in world metres. Only the
	// glass and its reveals repeat with the spacing of the actual bays.
	vec3 paint = COLOR.rgb*(.968+clamp(plaster-.783,-.24,.17)*near);
	vec3 result = paint;
	vec3 light = vec3(.0);
	float spec = .14;
	float rough = .89;
	if (type<2.5) {
		vec2 local = fract(UV);
		vec2 pane = (local-vec2(.5,.467))*vec2(1.92,1.86);
		float seed = spot(vec2(UV2.y,floor(UV.y)+.51));
		float intensity = (seed>.43 ? .15+.62*seed : .024);
		vec3 timber = vec3(1.,.882,.641);
		vec2 edge = abs(pane);
		float border = max(edge.x,edge.y);
		if (type>1.5){
			border = max(edge.y,length(vec2(pane.x,min(.0,pane.y+.472))));
		}
		float sill = step(.524,pane.y)*step(pane.y,.617)*step(edge.x,.697);
		float shadow = step(.617,pane.y)*step(pane.y,.704)*step(edge.x,.674);
		float inside = 1.-smoothstep(.473,.49,border);
		// Occupancy, furnishings and blind height vary independently per flat.
		// Opaque panes stay in the wall batch, even on the far skyline.
		float flat_id = spot(vec2(floor(UV.y)-3.,UV2.y+.19));
		vec2 square = clamp(pane+.5,vec2(.01),vec2(.99));
		square.x = mix(square.x,1.-square.x,step(.5,seed));
		vec3 glass = detail_tex(fronts,vec2(.0),square);
		glass *= mix(vec3(.72,.91,1.18),vec3(1.17,.964,.839),flat_id);
		if (flat_id>.34) {
			float shine = smoothstep(-.18,.12,pane.x*.43-pane.y);
			vec3 sky = mix(vec3(.036,.093,.122),vec3(.167,.329,.484),shine);
			glass = mix(glass,sky,flat_id>.61 ? .91 : .56);
			if (flat_id>.69) {
				float pull = (flat_id-.69)*2.1+.175;
				vec3 textile = mix(vec3(.164,.344,.311),vec3(.83,.603,.395),step(.51,seed));
				textile *= .91 + near*.114*cos(square.y*135.);
				glass = mix(glass,textile,1.-smoothstep(pull-.014,pull,square.y));
				glass *= 1.-.36*step(abs(square.y-pull),.016);
			}
			float frame = min(abs(pane.x),abs(pane.y+.173));
			frame = min(frame,abs(max(edge.x,edge.y)-.462));
			glass = mix(glass,timber*.863,1.-smoothstep(.013,.026,frame));
		}
		glass *= .73+.27*smoothstep(-.47,-.31,pane.y);
		float dark = 1.-smoothstep(.28,.68,lumin(glass));
		if (type>.5 && type<1.5) {
			float blades = step(.62,edge.x)*step(edge.x,.802)*step(edge.y,.515);
			vec3 shutter = mix(vec3(.037,.189,.176),vec3(.091,.272,.323),step(.41,seed));
			shutter *= .94+.14*near*cos(wall.y*48.);
			result = mix(result,shutter,blades);
		}
		result *= 1.-.21*shadow;
		result *= .86+.14*smoothstep(.0,.104,local.y);
		result = mix(result,timber,max(sill,1.-smoothstep(.53,.562,border)));
		result = mix(result,vec3(.14,.086,.055),1.-smoothstep(.494,.51,border));
		result = mix(result,glass,inside);
		vec3 bulb = mix(vec3(1.,.514,.157),vec3(.877,.683,.424),flat_id);
		light = (bulb*night*intensity*dark+glass*.118)*inside;
		rough = mix(rough,.32,inside);
		spec += inside*.14;
	} else if (type<3.5) {
		vec2 q = UV;
		float tile = .83+.144*sin(fract(q.x)*6.28318);
		tile *= .76+smoothstep(.0,.11,fract(q.y))*.24;
		tile *= .878+.214*spot(floor(q));
		result = mix(paint*.86,paint*tile,near);
		float snow = float(season==2)*(.88+.091*tile);
		result = mix(result,vec3(.874,.917,.97),snow);
		rough = .621;
	} else if (type<4.5) {
		vec3 brick = detail_tex(fronts,vec2(0.,1.),wall*.533);
		result = brick*COLOR.rgb;
	} else if (type>8.5) {
		vec3 foliage = detail_tex(fronts,vec2(.0),vec2(UV.x*4.,UV.y));
		result = mix(foliage,vec3(.041,.159,.134),.72);
		light = vec3(.21,.139,.069)*night;
	} else if (type>7.5) {
		// Vary the height of the spines within each of five shelves.
		vec2 grid = vec2(UV.x*49.,UV.y*5.);
		vec2 cell = floor(grid);
		vec2 edge = fract(grid);
		float spine = spot(cell);
		vec3 tint = mix(vec3(.13,.326,.31),vec3(.807,.426,.152),spine);
		if (spine>.62) { tint = vec3(.518,.135,.118); }
		if (spine<.21) { tint = vec3(.222,.152,.341); }
		float bind = step(.041,edge.x)*step(.141+.33*spot(cell+2.138),edge.y);
		float stripe = step(abs(edge.y-.778),.031)+step(abs(edge.y-.613),.038);
		tint = mix(tint,vec3(.913,.697,.359),stripe);
		result = mix(vec3(.062,.034,.029),tint,.88*bind);
		if (edge.y>.919) { result = vec3(.334,.153,.061); }
		light = result*(.28+.517*night);
	} else if (type>5.5) {
		vec3 print_rgb = texture(panorama,UV).rgb;
		if (type>6.5) {
			print_rgb = mix(print_rgb,lumin(print_rgb)*vec3(1.17,1.,.817),.71);
		}
		result = print_rgb;
		light = print_rgb*(.27+night*.58);
		rough = .41;
		spec = .28;
	}
	ALBEDO = result*(1.-.21*damp);
	EMISSION = light;
	ROUGHNESS = mix(rough,.386,damp);
	SPECULAR = spec+.21*damp;
}
