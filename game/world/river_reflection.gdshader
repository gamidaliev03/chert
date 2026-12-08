shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 lamp_tint : source_color = vec4(1.0, 0.65, 0.35, 1.0);
uniform float light_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float scattered = sin(UV.y * 106.0 + TIME * 1.7) * sin(UV.y * 25.0 - TIME * 0.68);
	float glint = smoothstep(-0.19, 0.72, scattered);
	float center = sin(UV.y * 29.0 + TIME * 0.92) * 0.13;
	float burst = 1.0 - smoothstep(0.03, 0.39 + glint * 0.18, abs(p.x - center));
	float taper = smoothstep(0.0, 0.13, UV.y) * (1.0 - smoothstep(0.38, 1.0, UV.y));
	ALBEDO = lamp_tint.rgb;
	ALPHA = burst * glint * taper * light_amount * 0.49;
}
