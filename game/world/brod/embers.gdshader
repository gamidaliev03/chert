shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float rain : hint_range(0.,1.) = 0.;

void vertex() {
	// The tongues and rising sparks stay upright alongside the solid coals.
	vec3 u = vec3(0.,1.,0.);
	vec3 right = normalize(cross(u,INV_VIEW_MATRIX[2].xyz));
	vec3 front = cross(right,u);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.),vec4(u,0.),vec4(front,0.),MODEL_MATRIX[3]);
}

float tongue(vec2 p, float phase, float scale) {
	float h = pow(max(0.,p.y),1.6);
	float wave = sin(phase-p.y*8.)*.64+sin(p.y*14.+phase*1.336)*.36;
	p.x += h * (wave*.143-.036);
	p.x += sin(p.y*15.1+phase*1.62)*.041;
	float peak = .813+.107*sin(phase*1.392)+.082*sin(phase*1.944);
	float width = scale * max(.0,peak-p.y) * (.413+.057*wave);
	return (1.-smoothstep(width*.64,width+.039,abs(p.x)))*(1.-smoothstep(peak-.074,peak,p.y));
}

void fragment() {
	vec2 p = vec2(UV.x-.5,(1.-UV.y)*1.667);
	float f = TIME*4.9;
	p.y *= 1.+rain*.39;
	float a = tongue(p,f,.849);
	float b = tongue((p-vec2(-.125,.0))*vec2(1.,1.42),f*.774+1.46,.522);
	float c = tongue((p-vec2(.156,.0))*vec2(1.,1.754),f*1.333,.692);
	float flame = max(max(a,b),c);
	float centre = tongue(p*vec2(1.332,1.471),f*1.24,.742);
	float sparks = .0;
	for (int i = 0;i<7;i++) {
		float k = float(i);
		float r = fract(TIME*(.716+.052*k)+k*.347);
		float x = sin(k*11.867+r*5.8)*.104+.147*r;
		float d = length((p-vec2(x,r*1.51))*vec2(1.,.57));
		sparks += (1.-smoothstep(.001,.012,d))*(1.-r*.694);
	}
	vec3 tint = mix(vec3(1.,.063,.008),vec3(1.,.441,.056),flame);
	tint = mix(tint,vec3(1.,.94,.346),clamp(centre+sparks,.0,1.));
	ALBEDO = tint;
	EMISSION = tint*.38;
	ALPHA = clamp(flame+sparks,.0,.97)*smoothstep(.0,.06,p.y);
}
