shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float sway=1.;
uniform float time=0.;
void vertex() {
	float hang=1.-UV.y;
	float u=VERTEX.x;
	float v=VERTEX.y;
	float wave=sin(u*5.33+v*.82+time*2.27);
	VERTEX.z+=sway*hang*hang*(.076+.127*wave+.029*sin(u*18.+time*3.46));
	VERTEX.y+=sway*.039*hang*sin(u*5.33-time*1.92);
	NORMAL.x+=.127*wave*hang;
}

void fragment() {
	float pleat=sin(UV.x*16.+UV.y)*.048+sin(UV.x*29.)*.048;
	float border=1.-smoothstep(.016,.03,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	float stripe=step(.5,UV2.x)*step(.41,fract(UV.y*6.));
	float trim=smoothstep(.042,.047,UV.y)-smoothstep(.076,.081,UV.y);
	ALBEDO=mix(COLOR.rgb,vec3(.97,.94,.81),.47*stripe)*(.98+pleat-border*.15-trim*.17);
	ROUGHNESS=.95;
	EMISSION=COLOR.rgb*.041;
}

