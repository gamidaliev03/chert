shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled;
uniform float night = 0.;
uniform float wet = 0.;
varying vec3 origin;

void vertex() {
	origin = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 p=UV/UV2.y;
	float r=length(p);
	float glow=pow(max(0.,1.-r*r),2.4);
	vec3 light=COLOR.rgb;
	float gloss=.0;
	if (wet>.001) {
		vec2 view=normalize(origin.xz-CAMERA_POSITION_WORLD.xz+vec2(.0001,.0001));
		float ray=abs(dot(p,vec2(view.y,-view.x)));
		float rings=sin(19.8*dot(view,p)*UV2.y);
		gloss=wet*(1.-smoothstep(.0,.148+.059*rings,ray));
	}
	ALBEDO=light;
	ALPHA=night*glow*(.207+gloss*.311);
}

