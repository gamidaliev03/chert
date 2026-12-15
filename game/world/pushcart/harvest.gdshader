shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform int kind : hint_range(0,3) = 0;
varying vec3 rind;

void vertex() {
	vec3 p = normalize(VERTEX);
	rind=p;
	if (kind == 0) {
		VERTEX *= vec3(1.007, .974, 1.006);
	} else if (kind == 1) {
		VERTEX *= (1.0 + .028 * sin(7.0*p.y+5.0*p.z)*cos(9.0*p.x+3.0*p.z))*vec3(1.01,.96,1.014);
	} else if (kind == 2) {
		float lobe=sin(atan(p.z,p.x+.0001)*5.0)*p.y;
		VERTEX.xz *= 1.03 + .144*p.y+.042*lobe;
		VERTEX.y *= 1.02-.23*pow(abs(p.y),14.0);
	}
}

void fragment() {
	vec3 p=normalize(rind);
	float az=atan(p.z,p.x+.0001);
	float fleck=sin(79.0*p.y+37.0*p.z)*sin(81.0*p.z-63.0*p.x);
	float speck=sin(314.0*p.x+117.0*p.z)*sin(168.0*p.y-242.0*p.z);
	vec3 paint=vec3(.35,.62,.12);
	if(kind==0){
		float stripes=sin(az*9.0+.6*sin(p.y*11.0+p.x*4.0)+.31*fleck+.2*sin(37.0*p.y));
		paint=mix(vec3(.048,.20,.047),vec3(.43,.76,.10),smoothstep(-.18,.35,stripes)*.79+.11);
		paint=mix(paint,vec3(.78,.89,.18),smoothstep(.76,.98,dot(p,normalize(vec3(.27,-.82,.42))))*.48);
		ROUGHNESS=.31;
	}else if(kind==1){
		float leaves=abs(sin(az*3.5+p.y*3.89+sin(p.x*3.4)*.7));
		float vein=1.0-smoothstep(.019,.11,leaves);
		float fine=1.0-smoothstep(.038,.11,abs(sin(17.0*p.y+3.4*leaves)));
		paint=mix(vec3(.16,.50,.083),vec3(.87,.97,.36),.64*leaves*leaves+.56*vein+.20*fine);
		ROUGHNESS=.49;
	}else if(kind==2){
		float blush=sin(az*16.+sin(p.y*6.0)*.72)*.061;
		paint=mix(vec3(.71,.018,.009),vec3(1.,.21,.028),smoothstep(-.8,.68,p.z+.41*p.x+blush));
		paint=mix(paint,vec3(1.,.67,.18),smoothstep(.62,.96,p.y+blush*.5));
		ROUGHNESS=.265;
	}else{
		paint=mix(vec3(.95,.115,.004),vec3(1.,.49,.018),clamp(.52+.4*p.z+.17*p.x,0.,1.));
		ROUGHNESS=.45+.11*speck;
	}
	paint*=1.+.048*fleck+.052*speck;
	float rim=pow(1.0-max(0.,dot(NORMAL,VIEW)),2.0);
	ALBEDO=paint;
	SPECULAR=.42;
	EMISSION=paint*(.086+.16*rim);
}
