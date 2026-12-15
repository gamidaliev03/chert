shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;
uniform sampler2D fabrics : source_color,filter_linear_mipmap,repeat_enable;
uniform float pulse = 0.;
uniform float festival = 0.;
uniform float spin = 0.;
varying vec3 local;
varying vec2 plane;
varying vec3 up;
void vertex() {
	local=VERTEX;
	up=MODEL_NORMAL_MATRIX*NORMAL;
	vec3 n=abs(NORMAL);
	plane=n.y>.54?VERTEX.xz:vec2(n.z>n.x?VERTEX.x:VERTEX.z,VERTEX.y);
}
void fragment() {
	float id=floor(UV2.x+.5);
	vec3 col=COLOR.rgb;
	vec3 emit=vec3(0.);
	float metal=.0;
	float rough=.67;
	float edge=1.-max(0.,dot(VIEW,NORMAL));
	edge*=edge;
	float shine=smoothstep(.29,.53,reflect(-VIEW,NORMAL).y);
	float value=.0;
	if(id==38. || id==36. || id==37. || id==39. || id==47.) {
		vec2 texcoord=plane*vec2(.31,.36);
		if(id==38.) texcoord*=vec2(.52,3.12);
		if(id==47.) texcoord*=3.52;
		vec2 uv=(vec2(0.,1.)+fract(texcoord)*.96+.02)*.5;
		value=dot(textureGrad(fabrics,uv,dFdx(texcoord)*.48,dFdy(texcoord)*.48).rgb,vec3(.32,.55,.13));
		col*=1.+clamp((value-.78)*.73,-.19,.148);
	}
	if(id==38.) {
		col*=.984+sin(plane.y*142.+value*32.+sin(plane.x*6.)*2.)*.064;
		rough=.46;
	} else if(id==39.) {
		col=COLOR.rgb*(1.+.22*edge+.155*(value-.78)+.025*sin(plane.x*511.+plane.y*454.));
	} else if(id==47.) {
		col=COLOR.rgb*(1.+.09*edge+.28*(value-.78)+.024*sin(plane.x*487.+plane.y*537.));
		vec2 felt=abs(local.xz);
		col*=1.-.21*smoothstep(.88,1.,max(felt.x/1.35,felt.y/.675));
		rough=.899;
	} else if(id==41.) {
		metal=.37;
		rough=.27;
		emit=col*vec3(.82,.86,1.)*(.116+.211*edge+.204*shine);
	} else if(id==40. || id==48.) {
		float emit_gain=id==48.?.61+.32*pulse:.87;
		emit=col*emit_gain;
		col*=.39;
		rough=.42;
	} else if(id==49.) {
		float rings=.5+.5*sin(length(local.xz)*1128.);
		col*=.68+rings*.53;
		float silver=pow(abs(dot(normalize(local.xz+vec2(.00001)),vec2(cos(spin),sin(spin)))),13.);
		emit=vec3(.27,.32,.46)*(.063+.31*rings)*silver;
		metal=.21;
		rough=.293;
	} else if(id==50.) {
		rough=.31;
		col+=vec3(.1,.13,.16)*edge;
		emit=vec3(.25,.36,.42)*(.22*shine+.23*edge);
	} else if(id==51.) {
		float beat=sin(.89*floor(local.x*2.)+.72*floor(local.z*2.)+festival*1.58);
		rough=.33;
		emit=col*(.27+.32*beat+.21*pulse);
		col*=.59;
	} else if(id==52.) {
		emit=col*.65;
		col*=.54;
	} else if(id==53.) {
		float blink=.5+.5*sin(festival*2.7+local.x*4.+local.y*2.);
		col*=.57+.38*blink;
		emit=col*(.39+.49*blink);
		metal=.28;
		rough=.22;
	}
	ALBEDO=col;
	EMISSION=emit;
	SPECULAR=.34;
	METALLIC=metal;
	ROUGHNESS=rough;
}

