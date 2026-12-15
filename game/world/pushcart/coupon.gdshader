shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	float ray=pow(max(0.,cos(local.x*7.+local.y*5.-TIME*5.)),16.);
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	ALBEDO=COLOR.rgb;
	METALLIC=.23;
	ROUGHNESS=.31;
	SPECULAR=.51;
	EMISSION=COLOR.rgb*(.40+edge*.52)+vec3(.38,.30,.19)*ray;
}
