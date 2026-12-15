shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

float line(float d,float width) {
	float aa=max(.002,fwidth(d)*.76);
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}
void fragment() {
	vec2 p=(UV-.5)*2.;
	vec2 v=abs(p);
	float border=max(v.x,v.y);
	vec3 red=vec3(.62,.19,.122);
	vec3 sand=vec3(.97,.74,.40);
	vec3 blue=vec3(.067,.26,.32);
	vec3 linen=vec3(.93,.83,.66);
	vec3 cloth=mix(red,blue,line(border-.857,.076));
	cloth=mix(cloth,sand,line(border-.77,.013)+line(border-.94,.014));
	float bead=length(vec2(fract((v.x>v.y?p.y:p.x)*10.)-.5,(border-.857)*10.));
	cloth=mix(cloth,linen,line(bead-.235,.083));
	vec2 medallion=v*vec2(1.69,1.);
	float dia=medallion.x+medallion.y;
	vec2 tile=abs(fract(p*vec2(4.,2.5)+.5)-.5);
	float tooth=tile.x+tile.y;
	float inside=1.-smoothstep(.667,.725,border);
	cloth=mix(cloth,sand,line(tooth-.30,.064)*inside);
	cloth=mix(cloth,blue,(1.-smoothstep(.57,.606,dia))*inside);
	cloth=mix(cloth,linen,line(dia-.49,.017)+line(dia-.61,.019));
	float eight=min(dia,length(medallion)*1.21);
	cloth=mix(cloth,sand,line(eight-.254,.072));
	cloth=mix(cloth,red,1.-smoothstep(.15,.18,dia));
	float thread=.047*sin(p.x*387.)+.04*sin(p.y*239.);
	ALBEDO=cloth*(.99+thread*(1.-smoothstep(.003,.015,length(fwidth(p)))));
	ROUGHNESS=1.;
}
