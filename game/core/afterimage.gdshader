shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

uniform float strength : hint_range(0.0,1.0) = 0.65;
uniform float moment = 0.;
varying float elevation;

void vertex() {
	elevation = (MODEL_MATRIX * vec4(VERTEX,1.)).y;
}

void fragment() {
	float edge = pow(1. - clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),1.54);
	float band = .5+.5*cos(elevation*44.-moment*5.);
	ALBEDO = mix(vec3(.023,.64,.67),vec3(.71,1.,.87),edge+.12*band);
	ALPHA = strength*(.24+.67*edge+.073*band);
}
