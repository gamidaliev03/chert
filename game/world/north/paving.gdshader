shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

uniform float wet = 0.;
uniform int season = 0;
uniform float night = 0.;
varying vec2 point;
varying vec2 vertical;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	point = at.xz;
	vertical = vec2(abs(NORMAL.x)>.5 ? at.z : at.x, -at.y);
}

void fragment() {
	// Paths are sampled by the metre. Narrow borders switch to a continuous
	// tramline in the distance, so the yellow and blue stones don't shimmer.
	vec2 p = point;
	float kind = floor(UV2.x+.5);
	if (kind==5.) { p = vertical; }
	float lane = UV2.y;
	float distance_m = length(CAMERA_POSITION_WORLD.xz-p);
	float close = 1.-smoothstep(28.,92.,distance_m);
	vec3 mineral = detail_tex(surfaces,vec2(1.,0.),p*.384);
	float sand = lumin(detail_tex(surfaces,vec2(.0),p*.35));
	vec2 along = (kind == 3. || kind == 2.) ? vec2(p.y,-p.x) : p;
	float side = abs(lane);
	float shoulder = kind==.0 ? .594 : .847;
	float lane_spot = 1.-smoothstep(shoulder-.044,shoulder+.044,side);
	vec3 flagstone = mineral*vec3(1.32,1.22,1.10);
	vec3 cobble = mineral*vec3(.883,.93,1.04)+vec3(.014);
	// Offset each second row and round the stone corners.
	vec2 blocks = along*vec2(2.76,4.24);
	blocks.x += mod(floor(blocks.y),2.)*.5;
	vec2 uv = abs(fract(blocks)-.5);
	float edge = max(uv.x,max(uv.y,(uv.x+uv.y)*.59));
	float join = smoothstep(.416,.49,edge);
	float variation = spot(floor(blocks));
	cobble *= mix(1.,(.879+.23*variation)*(.972-.47*join),close);
	cobble *= (.908+.47*sand);
	vec3 color = mix(flagstone,cobble,lane_spot);
	if (kind==5.) {
		vec2 cell = p * vec2(1.22,2.51);
		cell.x += .5*mod(floor(cell.y),2.);
		vec2 margins = abs(fract(cell)-.5);
		float joints = smoothstep(.441,.496,max(margins.x,margins.y));
		vec3 block = mix(vec3(.633,.45,.339),vec3(.89,.737,.567),spot(floor(cell)));
		color = block*(.73+sand*.66)*(.94-.34*joints*close);
		float coping = 1.-smoothstep(.165,.189,lane-UV.y);
		color = mix(color*.862,vec3(.845,.674,.473),coping);
	} else if (kind==4.) {
		vec2 local = p-vec2(-91.,-95.);
		float r = length(local);
		float angle = atan(local.y,local.x);
		float ray = step(.0,cos(angle*12.));
		float ring = 1.-smoothstep(.04,.071,abs(r-3.36));
		ring += 1.-smoothstep(.04,.082,abs(r-2.71));
		vec3 petal = mix(vec3(.078,.275,.292),vec3(.94,.56,.126),ray);
		petal = r<1.39 ? vec3(.953,.693,.202) : petal;
		color = mix(flagstone,petal*(.68+mineral),1.-smoothstep(2.49,2.53,r));
		color = mix(color,vec3(.074,.276,.266),ring);
	} else {
		float stripe = 1.-smoothstep(.017,.035,abs(side-shoulder));
		float tooth = step(.5,fract(along.x*.495));
		vec3 border = mix(vec3(.054,.271,.351),vec3(.938,.62,.149),tooth);
		if (kind == 3.) {
			stripe = max(stripe,1.-smoothstep(.011,.025,abs(side-.78)));
			border = mix(vec3(.944,.74,.352),border,step(.822,side));
			color = mix(color,mineral*vec3(.57,.89,.98),smoothstep(.81,.88,side));
		}
		color = mix(color,border,stripe*(.44+.56*close));
	}
	float stain = .5+.22*cos(p.y*1.42-p.x*.39)+.21*sin(p.x*1.19+p.y*.48);
	float damp = wet*(.57+.43*stain);
	float snow = float(season==2)*(.14+.35*stain+.41*smoothstep(.76,.96,side));
	ALBEDO = mix(color*(1.-.26*damp),vec3(.81,.864,.92),kind==5. ? .0 : snow);
	ROUGHNESS = mix(.91,.40,damp*(1.-snow));
	SPECULAR = .135+.33*damp;
	EMISSION = color*night*.063;
}
