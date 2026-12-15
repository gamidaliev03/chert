shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*size, INV_VIEW_MATRIX[1]*size, INV_VIEW_MATRIX[2]*size, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 coord = UV * 2.0 - 1.0;
	float radius = length(coord);
	float falloff = 1.0-smoothstep(0.04, 0.94, radius);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * falloff;
}
