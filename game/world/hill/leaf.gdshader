shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D needles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	if (UV2.x<8.) {
		vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float wind=sin(TIME*1.56+world.x*.262+world.z*.58);
		float breeze=sin(TIME*3.17-world.z*1.23+world.x*.781);
		VERTEX.xz+=(.056*wind+.032*breeze)*vec2(.89,.528)*(1.-UV.y);
	}
}
void fragment() {
	float id = floor(UV2.x+.5);
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.88;
	SPECULAR=.15;
	if (id<8.) {
		vec2 card=vec2(UV.x*.494+.003+mod(id,2.)*.5,UV.y);
		vec4 sample_ink=texture(leaves,card);
		if (id>3.5) { sample_ink=texture(needles,card); }
		if (sample_ink.a<.331) { discard; }
		vec3 fiber=sample_ink.rgb;
		float value=clamp(dot(fiber,vec3(.19,.72,.09))*1.98,.08,1.05);
		vec3 green=COLOR.rgb*vec3(.932,1.052,.926)*(.698+.378*value);
		float lum=smoothstep(.399,.686,value);
		bool blossom=id>1.5 && id<3.5;
		ALBEDO=blossom ? mix(green*vec3(.72,.79,.42),COLOR.rgb,lum) : green;
		ALBEDO*=1.-.224*UV.y;
		EMISSION=ALBEDO*(blossom ? .115 : .049);
		BACKLIGHT=ALBEDO*.147;
	} else if (id==38.) {
		ALBEDO=texture(bark,UV*vec2(.317,1.316)).rgb*COLOR.rgb*1.84;
	} else if (id==44.) {
		ROUGHNESS=.346;
		SPECULAR=.48;
		EMISSION=ALBEDO*.087;
	}
}

