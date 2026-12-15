shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
#include "res://world/brod/samples.gdshaderinc"

// Front and back doors share a household. Each pane and call button uses
// the same value as that household's doorbell, for up to 16 storeys.
uniform float activity[32];
uniform float darkness : hint_range(0.,1.) = .0;
uniform float strength : hint_range(0.,1.) = 1.;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float soft(float x, float blur) {
	return 1.-smoothstep(-blur,blur,x);
}

float reflection(vec2 uv,float key) {
	float t = mod(TIME + key*23.9,25.3);
	float dir = key>.54 ? 1. : -1.;
	float walk = (t-4.4)*.278;
	vec2 p = uv-vec2(.5+dir*walk,.473-.014*cos(t*5.59));
	float head = soft(length(p*vec2(1.12,.965))-.084,.026);
	float neck = soft(length((p-vec2(.0,.092))*vec2(1.,.58))-.052,.027);
	float shoulder = soft(length((p-vec2(.0,.328))*vec2(1.,.616))-.168,.041);
	float arm = soft(length((p-vec2(.131*dir,.423))*vec2(1.67,.441))-.123,.037);
	return max(max(head,neck),max(shoulder,arm));
}

void fragment() {
	int mode = int(floor(UV2.x+.5));
	float value = activity[clamp(mode%32,0,31)];
	float lit = smoothstep(.51,.94,value);
	float sleeping = smoothstep(.11,.28,value)*(1.-lit);
	vec3 color = vec3(.02);
	float opacity = strength;
	if(mode>=32) {
		if (mode<64) {
			color = mix(vec3(.129,.188,.222),vec3(.18,.474,.498),sleeping);
			color = mix(color,vec3(.951,.694,.154),lit);
			color *= 1.+.51*darkness;
			opacity *= 1.-smoothstep(.428,.496,length(UV-.5));
		} else {
			color = mix(vec3(.133,.219,.246),vec3(.077,.101,.134),darkness);
			float trim = max(abs(UV.x-.5),abs(UV.y-.5));
			color += vec3(.24,.29,.24)*smoothstep(.419,.457,trim);
			color *= 1.-.19*step(.5,fract(UV.y*23.));
		}
	} else {
		float key = UV2.y;
		float dist = length(CAMERA_POSITION_WORLD-place);
		float near = 1.-smoothstep(15.,27.,dist);
		vec2 uv = UV;
		vec2 d = abs(uv-.5);
		float screen = max(d.x,d.y);
		float frame = max(soft(abs(uv.x-.5)-.018,.008),soft(abs(uv.y-.313)-.016,.011));
		frame = max(frame,smoothstep(.438,.464,screen));
		vec3 original = detail_tex(fronts,vec2(.0),uv);
		float texture_detail = lumin(original);
		vec3 reflection_color = mix(vec3(.026,.073,.119),vec3(.151,.322,.401),smoothstep(.036,.428,uv.x*.62-uv.y));
		vec3 shade = mix(original,reflection_color,.542);
		float ripples = .93+.07*cos(73.*uv.x+4.37*key);
		float cloth = smoothstep(.236+.144*key,.263+.144*key,d.x+.036*sin(uv.y*5.+key));
		float shape = reflection(uv,key)*near;
		vec3 paper = mix(vec3(.918,.338,.095),vec3(1.,.723,.301),.36+.41*key);
		vec3 warm = paper*(.85+.44*texture_detail)*(1.-.55*shape);
		vec3 cold = reflection_color*(.34+.191*texture_detail);
		vec3 inside = mix(cold,warm,lit);
		inside = mix(inside,inside*.73*vec3(.991,.714,.637)*ripples,cloth);
		shade = mix(shade,inside,.143+.857*darkness);
		vec3 edges = mix(vec3(.566,.472,.351),vec3(.082,.091,.114),darkness);
		color = mix(shade,edges,frame);
		opacity *= (.08+.906*darkness)*near;
		if(COLOR.r<.5) {
			vec2 p = vec2(uv.x-.5,min(.0,uv.y-.332)*1.487);
			opacity *= 1.-smoothstep(.483,.504,length(p));
		}
	}
	ALBEDO = color;
	ALPHA = clamp(opacity,.0,1.);
}

