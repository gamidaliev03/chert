shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float wear : hint_range(0.0,1.0) = 0.;
varying vec3 pos;
uniform float signal_level = -1.;
uniform float station = 0.;
uniform float dial = 0.;
uniform float scan_seconds = 0.;

float mask_oval(vec2 at,vec2 axes) {
	return 1.-smoothstep(.92,1.,dot(at/axes,at/axes));
}

vec3 program(vec2 p) {
	float t=scan_seconds;
	float scan=mod(p.y*59.,1.);
	float line=mix(.88,1.,smoothstep(.13,.42,scan));
	vec2 seed=floor((p+vec2(1.))*vec2(126.,83.))+floor(t*19.);
	vec3 g=fract(seed.xyx*vec3(.103,.109,.087));
	g+=dot(g,g.zyx+31.32);
	float snow=fract((g.x+g.z)*g.y);
	p.x+=sin(p.y*6.2+17.*t)*.34*(1.-signal_level);
	vec3 c=vec3(.04,.33,.46);
	if (station<.5) {
		// The municipal aquarium. A school of moving, striped roach.
		c+=vec3(.037,.23,.24)*(.48+.45*p.y);
		for (int k=0;k<4;k++){
			float s=float(k);
			float dir=mod(s,2.)<.5 ? -1.:1.;
			vec2 a=vec2(dir*p.x+1.57-mod(t*(.44+s*.134)+s*1.61,3.14),p.y-.19*sin(s+t*2.)-.18*sin(p.x*2.6)-.41*(s-1.5));
			a*=1.+s*.063;
			float tail=step(-.46,a.x)*step(a.x,-.23)*step(abs(a.y+.067*sin(9.*t)),abs(a.x+.23)*.78);
			vec3 body=mix(vec3(1.,.46,.082),vec3(.998,.88,.42),smoothstep(-.12,.12,a.y));
			body*=1.-step(.69,sin(a.x*45.+a.y*4.))*.28;
			c=mix(c,body,max(mask_oval(a,vec2(.33,.116)),tail));
			c=mix(c,vec3(.025,.052,.091),mask_oval(a-vec2(.196,.038),vec2(.026,.036)));
		}
	} else if(station<1.5) {
		// Scoreboard at the factory pitch.
		c=mix(vec3(.074,.514,.20),vec3(.052,.402,.24),step(.53,fract(p.x*2.67)));
		float ring=1.-smoothstep(.014,.032,abs(length(p*vec2(1.3,1.))-.55));
		c=mix(c,vec3(.84,1.,.82),max(ring,1.-smoothstep(.005,.019,abs(p.x))));
		vec2 a=(p-vec2(.61*sin(t*1.78),-.41+.82*abs(cos(t*2.84))))*vec2(1.35,1.);
		vec2 r=mat2(vec2(cos(t*6.),sin(t*6.)),vec2(-sin(t*6.),cos(t*6.)))*a;
		float patch=step(.35,cos(31.*r.x)*cos(35.*r.y));
		c=mix(c,mix(vec3(.96,.85,.69),vec3(.05,.116,.22),patch),mask_oval(a,vec2(.237)));
	} else {
		// Evening broadcast from the ferry terminal.
		c=mix(vec3(.98,.35,.16),vec3(.38,.19,.48),smoothstep(.0,1.,p.y));
		c=mix(c,vec3(1.,.84,.26),mask_oval((p-vec2(.16,.12))*vec2(1.37,1.),vec2(.42)));
		float wave=.023*sin(p.x*13.+t*4.);
		if (p.y<-.17+wave){
			c=vec3(.05,.27,.37)+.07*sin(p.y*71.+t*2.);
			c=mix(c,vec3(.95,.60,.21),step(abs(p.x-.16),.14+.13*sin(48.*p.y+t))*step(.4,cos(p.y*51.)));
		}
		vec2 b=p-vec2(.55*sin(t*.68),-.37+wave);
		float hull=step(-.1,b.y)*step(b.y,.0)*step(abs(b.x),.32+b.y*.66);
		c=mix(c,vec3(.065,.076,.16),hull);
		c=mix(c,vec3(1.,.914,.74),step(abs(b.x+.051),.153)*step(abs(b.y-.081),.083));
	}
	vec3 static_color=vec3(.071,.128,.181)+vec3(.34,.48,.54)*(.19+.66*snow);
	return line*mix(static_color,c,signal_level)*(.93+.07*snow);
}
void vertex() {
	pos = VERTEX;
}
void fragment() {
	vec3 color = COLOR.rgb;
	float tile = floor(UV2.x+.5);
	float grain = sin(pos.y*315.0+sin(pos.x*17.+pos.z*13.)*2.+pos.x*9.);
	float scratch = sin(pos.x*247.+pos.y*41.+sin(pos.z*111.)*3.);
	ROUGHNESS = .78;
	if (tile==38.) {
		color *= 1.+.103*grain+.057*scratch;
	} else if (tile==41.) {
		ROUGHNESS = .4;
		METALLIC = .25;
	} else if (tile==47.) {
		vec2 p = (pos.xy-vec2(-.067,.276))/vec2(.249,.18);
		float edge = smoothstep(.57,1.4,dot(p,p));
		float light = dot(p,vec2(.42,-.71));
		float gloss = smoothstep(-.74,-.26,light)*(1.-smoothstep(-.27,-.22,light));
		vec3 glass = mix(vec3(.016,.041,.057),vec3(.079,.174,.202),.52+p.y*.45);
		glass += vec3(.131,.167,.161)*gloss*(1.-edge);
		color = mix(glass,vec3(.007,.015,.023),edge*.75);
		float crack = abs(p.x - .425 - p.y*.43 - .058*abs(sin(p.y*16.)));
		float chip = (1.-smoothstep(.002,.014,crack))*step(p.y,-.15);
		color += .39*chip*smoothstep(.18,.47,wear);
		EMISSION = color*.48;
		if(signal_level>=.0){
			vec3 show=program(p);
			color=mix(vec3(.0),show,.16);
			EMISSION=show*(1.-edge*.62)*.89;
		}
		ROUGHNESS = .32;
		METALLIC = .28;
	} else if (tile==40.) {
		EMISSION = color*.67;
	}
	if (wear>.02) {
		float wear_mask = smoothstep(.7,1.,grain*scratch);
		color = mix(color,color*.44,wear_mask*wear);
	}
	if(signal_level>=.0 && pos.z>.231 && pos.x>.23 && pos.y<.30 && pos.y>.217) {
		vec2 cell=pos.xy-vec2(.267,.253);
		vec2 hand=vec2(-cos(dial*2.7+.2),sin(dial*2.7+.2));
		float needle=step(.0,dot(cell,hand))*(1.-smoothstep(.002,.006,abs(dot(cell,vec2(hand.y,-hand.x)))));
		EMISSION+=vec3(1.,.603,.18)*needle;
	}
	ALBEDO = color;
}
