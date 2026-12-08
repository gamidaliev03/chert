shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float radius = dot(point, point);
	float fade = (1.0 - smoothstep(0.0, 0.94, radius)) * 0.51;
	ALBEDO = vec3(1.0, 0.72, 0.46);
	ALPHA = fade * intensity;
}
