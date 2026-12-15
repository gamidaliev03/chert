shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float breeze = TIME*3.63+p.z*.625+p.x*.68;
	float w = .276*sin(breeze)+.109*cos(1.473*breeze+VERTEX.x*1.2);
	VERTEX.z += w*UV.y;
	VERTEX.x += .16*w*UV.y;
	VERTEX.y += abs(w)*.34*UV.y;
}
void fragment() {
	ALBEDO = COLOR.rgb*(.97+UV.y*.073);
	EMISSION = COLOR.rgb*.23;
	ROUGHNESS = .91;
	BACKLIGHT = vec3(.19,.128,.09);
}

