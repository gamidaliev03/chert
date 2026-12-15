shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

varying float opacity;

void vertex() {
	// The local plane has no thickness. Its Y scale carries the fade
	// for this patch while all wheels and decks share the same material.
	opacity = length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	vec2 p = 2.0 * UV - 1.0;
	float falloff = max(0.0, 1.0 - dot(p, p));
	ALBEDO = vec3(0.059, 0.043, 0.064);
	ALPHA = opacity * falloff * falloff;
}
