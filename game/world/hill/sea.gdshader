shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 sun_dir = vec3(.4,.68,-.63);
uniform float sunset = .0;
varying vec3 place;

float scatter(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 a = floor(p);
	vec2 f = smoothstep(vec2(.0),vec2(1.),fract(p));
	return mix(mix(scatter(a),scatter(a+vec2(1.,0.)),f.x),
		mix(scatter(a+vec2(0.,1.)),scatter(a+vec2(1.)),f.x),f.y);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD-place);
	float height = max(.0,view.y);
	vec2 uv = place.xz;
	float angle = sin(uv.x*.665+uv.y*1.162);
	float fan = noise(uv*.046+TIME*.112);
	float curl = noise(uv*vec2(.5,1.24)+vec2(.162*TIME,.801*TIME)+angle*.51);
	float flicker = noise(uv*vec2(1.59,2.67)-vec2(TIME*.711,TIME*.577)+vec2(curl,fan)*.73);
	vec3 shallow = mix(vec3(.066,.594,.663),vec3(.19,.41,.543),sunset);
	vec3 far = mix(vec3(.168,.489,.75),vec3(.61,.513,.526),sunset);
	vec3 water = mix(far,shallow,smoothstep(.011,.316,height));
	water *= .826+.12*fan+.146*curl+.087*flicker;
	vec2 ray = normalize(sun_dir.xz);
	float align = max(.0,dot(ray,-normalize(view.xz)));
	float streak = pow(align,23.+112.*curl);
	vec3 shine = mix(vec3(.75,.95,1.),vec3(1.,.689,.241),sunset);
	water += streak*shine*(.117+.764*sunset)*(.33+.93*flicker);
	float sparkle = smoothstep(.616,.908,curl*flicker+.22*fan);
	float aa = 1.-smoothstep(.68,4.74,length(fwidth(uv)));
	water += sparkle*mix(vec3(.864,.934,1.),vec3(1.,.925,.786),sunset)*aa*(.44+1.37*streak);
	float upwind = smoothstep(.924,.996,curl+.051*angle);
	water += (.067+.21*aa)*upwind;
	ALBEDO = water;
}

