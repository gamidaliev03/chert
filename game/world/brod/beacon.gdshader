shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
uniform float night = 0.;
varying float pulse;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 to_eye = normalize(CAMERA_POSITION_WORLD.xz-center.xz);
	float angle = TIME*.63;
	float gain = abs(dot(to_eye,vec2(cos(angle),sin(angle))));
	pulse = .14+pow(gain,20.)*.86;
	vec3 view = (VIEW_MATRIX*vec4(center,1.)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(view + vec3(VERTEX.xy,1.43),1.);
}

void fragment() {
	vec2 p = UV*2.-1.;
	float halo = pow(max(.0,1.-length(p)),3.);
	float band = (1.-smoothstep(.0,.8,abs(p.x)))*(1.-smoothstep(.0,.053,abs(p.y)));
	ALBEDO=vec3(1.,.67,.28);
	ALPHA=(halo+.35*band)*pulse*night;
}
