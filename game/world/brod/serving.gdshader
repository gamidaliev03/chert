shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Stylised reflections of the radiator, window panes and the brass pendant.
// Their highlights travel with the dolly, even on the compatibility renderer.
uniform int finish = 0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 tint = COLOR.rgb;
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float sheen = pow(1.-max(.0,dot(VIEW,NORMAL)),3.);
	float sky = smoothstep(-.16,.21,ray.y);
	float sill = 1.-smoothstep(.026,.096,abs(ray.y+.05));
	float glint = 1.-smoothstep(.02,.23,abs(ray.x*.96+ray.z*.32+.21));
	float key = pow(max(.0,dot(ray,normalize(vec3(-.66,.73,-.26)))),12.);
	vec3 room = mix(vec3(.19,.107,.061),vec3(.48,.57,.63),sky);
	room += vec3(.92,.83,.55)*key + vec3(.45,.43,.38)*glint + vec3(.64,.36,.15)*sill;
	ALBEDO = tint;
	ROUGHNESS = .49;
	SPECULAR = .27;
	if (finish == 0) {
		ALBEDO *= .79+.19*sky;
		ROUGHNESS = .23;
		SPECULAR = .41;
		EMISSION = room*(.08+.16*sheen);
	} else if (finish == 1) {
		// Oxidised silver and the filigree on the glass holder.
		ALBEDO = tint*.68;
		ROUGHNESS = .221;
		METALLIC = .66;
		SPECULAR = .58;
		EMISSION = tint*room*(.54+.39*sheen);
	} else if (finish == 2) {
		float rim = smoothstep(.034,.041,distance(local.xz,vec2(.248,.245)));
		float stripe = pow(abs(ray.x),13.);
		float window = 1.-smoothstep(.047,.098,abs(ray.x+.48));
		float bottom = smoothstep(.077,.109,local.y);
		ALBEDO = tint*vec3(.75,.68,.43);
		ROUGHNESS = .14;
		EMISSION = vec3(.246,.052,.001)*(.65+.73*rim)*(.52+bottom);
		EMISSION += vec3(.84,.9,.87)*(stripe*.65+smoothstep(.24,.82,sheen)*.42+rim*window*.43);
	} else if (finish == 3) {
		float basin = distance(local.xz,vec2(-.062,-.102));
		float occlusion = 1.-smoothstep(.158,.213,basin);
		ALBEDO *= .74 + .137*occlusion;
		SPECULAR = .19;
		ROUGHNESS = .439;
	} else {
		ROUGHNESS = .46;
		SPECULAR = .24;
	}
}
