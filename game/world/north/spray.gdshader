shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform int season = 0;
uniform float night = 0.;
varying vec3 position_m;

void vertex() {
	position_m = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 p = position_m;
	float w = sin(p.x*18.+TIME*2.38)*cos(p.z*24.-TIME*2.51);
	float ripple = (w+.71*cos(p.x*8.+p.z*7.+3.*TIME))*.13;
	vec3 tint = mix(vec3(.039,.33,.42),vec3(.168,.61,.674),.5+ripple);
	float shine = smoothstep(.111,.202,ripple);
	if (UV2.x>.5) {
		if (season==2) { discard; }
		tint = vec3(.463,.847,.942);
		shine = .6+.32*sin(35.*p.y+21.*TIME);
	} else if (season==2) {
		tint = vec3(.621,.771,.889);
		shine = .13;
	}
	ALBEDO = tint;
	EMISSION = tint*(.17+night*.28)+vec3(.627,.893,.993)*shine*.495;
	ROUGHNESS = .19;
	SPECULAR = .81;
}
