shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"

uniform float night = 0.;
uniform float hour = 8.;
uniform float wet = 0.;
uniform int season = 0;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX * NORMAL;
}

float hand(vec2 p,float turns,float len,float weight) {
	vec2 axis = vec2(sin(6.283185*turns),cos(6.283185*turns));
	return 1.-smoothstep(weight*.59,weight,length(p-axis*clamp(dot(p,axis),-.068,len)));
}

float band(float d, float width, float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}

void fragment() {
	float kind = floor(UV2.x+.5);
	vec3 normal = abs(world_n);
	vec2 wall = normal.y > .69 ? world_p.xz : vec2(normal.x>normal.z ? world_p.z : world_p.x,-world_p.y);
	float near = 1.-smoothstep(25.,103.,length(world_p-CAMERA_POSITION_WORLD));
	float sky = smoothstep(.26,.86,world_n.y);
	float damp = wet * sky;
	float snow = float(season==2) * sky;
	float rough = .83;
	float spec = .14;
	vec3 cream = vec3(.984,.893,.724);
	vec3 steel = vec3(.114,.167,.192);
	vec3 base = COLOR.rgb;
	vec3 glow = vec3(0.);
	if (kind < 10.) {
		float render = lumin(detail_tex(surfaces,vec2(0.,1.),wall*.32));
		vec3 plaster = base * (1.0 + clamp(render-.79,-.225,.165)*(.39+.61*near));
		vec3 shade = plaster;
		if (kind == .0 || kind == 6. || kind == 9.) {
			vec3 brick = detail_tex(fronts,vec2(.0,1.),wall*vec2(.47,.65));
			shade = mix(plaster,brick*mix(vec3(1.),base,.33)*1.11,kind==.0 ? .78 : .64);
		}
		if (kind == 5.) {
			float grain = .91+.052*sin(wall.x*21.+render*8.)+.055*sin(wall.y*12.);
			float join = smoothstep(.89,.96,fract(wall.y*5.54));
			shade *= mix(.9,grain*(1.-.40*join),near);
		}
		base = shade;
		if (kind < 8.) {
			// UV covers whole storeys and whole window bays. The individual
			// window, pattern of open shutters and lit rooms survive up to the skyline.
			vec2 cell = fract(UV);
			float style = mod(kind,4.);
			vec2 block = floor(UV)+vec2(UV2.y,0.);
			float seed = spot(block);
			float occupied = smoothstep(.426,.497,seed);
			float aa = clamp(.39*max(fwidth(UV.x),fwidth(UV.y)),.001,.055);
			float span = style==2. ? .692 : (style==3. ? .61 : .502);
			float height = style==2. ? .592 : .544;
			vec2 win = (cell-vec2(.5,.473))/vec2(span,height);
			vec2 p = abs(win);
			float edge = max(p.x,p.y);
			if (style==.0) {
				// The brick bank has segmental lintels; the old customs house
				// keeps a full semicircular arch.
				float roundness = kind==4. ? .429 : .232;
				edge = max(p.x,max(win.y,length(vec2(win.x,min(.0,win.y+.5-roundness)*.5/roundness))));
			}
			if (style==3.) {
				vec2 corner = max(vec2(.0),p-.392);
				edge = max(max(p.x,p.y),length(corner)+.392);
				vec3 belt = mix(shade,vec3(.126,.474,.479),kind==3. ? .82 : .51);
				if (kind==7.) belt = mix(shade,vec3(.134,.376,.615),.63);
				base = mix(base,belt,band(cell.y-.841,.048,aa));
				base = mix(base,cream,band(cell.y-.906,.021,aa));
			}
			if (style==1.) {
				float slat = band(p.x-.719,.142,aa)*band(win.y,.52,aa);
				vec3 shutters = kind==1. ? vec3(.189,.34,.427) : vec3(.39,.151,.099);
				if (spot(vec2(UV2.y,.14))>.647) shutters = vec3(.11,.405,.339);
				shutters *= 1.-.22*near*band(fract(win.y*14.)-.5,.102,aa);
				base = mix(base,shutters,slat);
				base = mix(base,steel,slat*band(p.y-.361,.031,aa));
				base = mix(base,vec3(.32,.188,.136),band(cell.y-.942,.027,aa));
			}
			if (style==2.) {
				base *= 1.-.24*band(cell.x-.5,.465,aa)*band(cell.y-.853,.017,aa);
				base = mix(base,cream*.72,band(cell.y-.85,.019,aa));
				base = mix(base,shade*1.14,smoothstep(.426,.442,abs(cell.x-.5)));
				base *= 1.-.24*band(abs(cell.x-.5)-.428,.009,aa);
			}
			float sill = band(win.y-.593,.045,aa)*band(win.x,.659,aa);
			float shadow = band(win.y-.683,.049,aa)*band(win.x,.603,aa);
			vec3 trim = style==2. ? vec3(.745,.643,.496) : cream;
			if (style==3.) trim=vec3(.96,.958,.88);
			base *= 1.-shadow*.271;
			base *= .79+.21*smoothstep(.0,.1,cell.y);
			float reveal = 1.-smoothstep(.557-aa,.557+aa,edge);
			vec3 inside = trim*(.91+.1*smoothstep(-.5,.5,win.y));
			if (style==.0) {
				float radial = atan(win.y+.15,win.x+.00001)*5.;
				inside *= 1.-.19*near*band(sin(radial),.102,aa);
			}
			base = mix(base,inside,max(sill,reveal));
			base = mix(base,steel,1.-smoothstep(.504-aa,.504+aa,edge));
			vec2 glass_uv = clamp(win*.972+.5,vec2(.021),vec2(.979));
			if (seed > .53) glass_uv.x = 1.-glass_uv.x;
			vec3 glass = detail_tex(fronts,vec2(.0),glass_uv);

			vec3 sky_tint = mix(vec3(.91,.991,1.10),vec3(1.19,1.,.91),seed);
			float bar = .0;
			if (style==2. || style==3.) {
				float haze = .18+.34*(1.-glass_uv.y);
				glass = mix(glass,vec3(.67,.82,.87)*haze,style==2. ? .81 : .62);
				float mullion = band(fract(glass_uv.x*(style==2. ? 4. : 2.))-.5,.048,aa);
				bar = max(mullion,band(glass_uv.y-.318,.021,aa));
			}
			glass *= sky_tint;
			glass *= .79+.21*smoothstep(-.5,-.32,win.y);
			float pane = 1.-smoothstep(.47-aa,.47+aa,edge);
			base = mix(base,mix(glass,steel,bar),pane);
			float dark = 1.-smoothstep(.33,.82,lumin(glass));
			vec3 amber = mix(vec3(1.,.47,.15),vec3(1.,.80,.506),spot(block+vec2(11.,7.)));
			if (seed>.934) amber=vec3(.54,.802,1.);
			glow = pane * ((.052+.827*occupied)*dark*amber*night+glass*.124)*(1.-.93*bar);
			rough = mix(rough,.32,pane);
			spec = mix(spec,.29,pane);
		}
	} else if (kind < 11.5) {
		vec2 q = UV;
		float shade = .95;
		if (kind==10.) {
			shade *= 1.0-.33*band(fract(q.x)-.5,.043,.014);
			shade *= .956+.085*spot(vec2(floor(q.x),19.));
			shade += .166*band(fract(q.x)-.419,.031,.007);
		} else {
			q.x += floor(q.y)*.5;
			shade *= .87+.126*cos(fract(q.x)*6.28318);
			shade *= .75+.25*smoothstep(.0,.162,fract(q.y));
			shade *= .912+.173*spot(floor(q));
		}
		base *= mix(.89,shade,near);
		rough = .58;
	} else if (kind==12.) {
		float grid = max(band(fract(UV.x)-.5,.029,.011),band(fract(UV.y)-.5,.033,.011));
		base = mix(base,steel,grid);
		glow = (1.-grid)*vec3(.81,.58,.305)*.397*night;
		rough = .33;
	} else if (kind==13.) {
		float grain = lumin(detail_tex(surfaces,vec2(.0,1.),wall*vec2(.49,2.53)));
		base *= 1.+(grain-.83)*.83+sin(wall.y*73.+grain*12.)*.061;
	} else if (kind==14.) {
		base = mix(base*.627,mix(base,vec3(1.),.18),1.-clamp(UV.y,0.,1.));
		glow = base*night*.158;
		rough = .43;
	} else if (kind==16.) {
		vec2 p = vec2(UV.x-.5,.5-UV.y);
		float r = length(p);
		float a = atan(p.x+.000001,p.y);
		base = mix(steel,vec3(1.,.629,.216),band(r-.447,.031,.004));
		base += vec3(.39,.225,.074)*band(r-.477,.006,.002);
		float marks = band(sin(6.*a),.188,.047)*band(r-.357,.036,.003);
		float hands = max(hand(p,hour/12.,.235,.032),hand(p,hour,.34,.018));
		float dial = (1.-max(marks,hands))*(1.-smoothstep(.398,.404,r));
		base = mix(base,cream,dial);
		base = mix(base,vec3(.80,.22,.061),1.-smoothstep(.023,.029,r));
		glow = dial*vec3(1.,.61,.208)*night;
	} else if (kind==17.) {
		// Enamel route poster. A different horizon on each station panel.
		vec2 p=vec2(UV.x,1.-UV.y);
		float style=round(UV2.y);
		float aa=clamp(.45*length(fwidth(p)),.0003,.072);
		vec3 sky_color=mix(vec3(.48,.746,.708),vec3(.096,.264,.405),p.y);
		float disc=length((p-vec2(.67,.591))*vec2(1.42,1.));
		base=mix(sky_color,vec3(1.,.802,.34),1.-smoothstep(.175-aa,.175+aa,disc));
		float hill=.414-.414*abs(p.x-.489)+.111*sin(9.3*p.x);
		base=mix(base,vec3(.158,.41,.421),1.-smoothstep(hill-aa,hill+aa,p.y));
		if (style==.0 || style==3.) {
			float sea=.284+.013*cos(26.*p.x);
			base=mix(base,vec3(.06,.418,.525),1.-smoothstep(sea-aa,sea+aa,p.y));
			float x=p.x-.347;
			float sail=step(.295,p.y)*step(p.y+2.07*abs(x),.728);
			base=mix(base,cream,sail*step(.013,abs(x)));
			base=mix(base,COLOR.rgb,band(p.y-.27,.044,aa)*step(abs(x),.215+.47*(p.y-.27)));
			if (p.y<.198) base+=vec3(.425,.325,.126)*step(.742,sin(96.*p.y))*band(p.x-.695,.192+sin(148.*p.y)*.124,aa);
		} else if (style==1.) {
			float range=.733-1.34*abs(p.x-.267);
			base=mix(base,cream,1.-smoothstep(range-aa,range+aa,p.y));
			base=mix(base,COLOR.rgb,1.-smoothstep(range-.165-aa,range-.165+aa,p.y));
			float spur=.515-.93*abs(p.x-.582);
			base=mix(base,vec3(.091,.323,.328),1.-smoothstep(spur-aa,spur+aa,p.y));
		} else {
			float roof=.422+.127*fract(5.*p.x);
			base=mix(base,COLOR.rgb,1.-smoothstep(roof-aa,roof+aa,p.y));
			if (p.y<.372 && fract(p.y*12.)>.52 && fract(p.x*15.)>.41) base=cream;
			if (p.y>.436 && p.y<.726 && (abs(p.x-.234)<.025 || abs(p.x-.335)<.025)) base=steel;
		}
		float edge=max(abs(p.x-.5),abs(p.y-.5));
		base=mix(base,cream,band(edge-.473,.006,aa));
		glow=base*night*.32;
	}
	ALBEDO = mix(base*(1.-.18*damp),vec3(.882,.928,.944),.92*snow);
	EMISSION = glow;
	ROUGHNESS = mix(rough,.305,damp*(1.-snow));
	SPECULAR = spec+.18*damp;
}
