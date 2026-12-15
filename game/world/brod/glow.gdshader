shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled;

uniform float night : hint_range(.0,1.) = 1.;
varying float fade;

void vertex() {
	float size=length(MODEL_MATRIX[0].xyz);
	vec3 center=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	fade=smoothstep(.23,.86,-center.z)*(1.-smoothstep(28.,68.,-center.z));
	POSITION=PROJECTION_MATRIX*vec4(center+vec3(VERTEX.xy*size,.10*size),1.);
}
void fragment() {
	vec2 xy=UV*2.-1.;
	float radius=length(xy);
	float soft=pow(max(0.,1.-radius),3.);
	float core=.25*(1.-smoothstep(.0,.31,radius));
	ALBEDO=vec3(1.,.49,.16);
	ALPHA=night*fade*(soft*.46+core);
}
