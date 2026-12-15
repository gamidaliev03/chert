shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float fall = 0.0;
uniform float snow = 0.0;
uniform bool horizon = false;
uniform bool riverside = false;
uniform bool avenue = false;
varying flat float aspect;
varying flat float variation;
varying flat float remote;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	if (riverside) {
		VERTEX *= 1.-step(.5,INSTANCE_CUSTOM.r);
	}
	if (horizon) {
		VERTEX *= smoothstep(56.,84.,distance(center,CAMERA_POSITION_WORLD));
	}
	if (avenue) {
		// Same scale and centre as the detailed wood and leaves.
		float shift=clamp(length(MODEL_MATRIX[1].xyz)*49.,28.,41.);
		VERTEX *= step(shift-.1,distance(center,CAMERA_POSITION_WORLD));
	}
	vec2 direction = normalize(CAMERA_POSITION_WORLD.xz - center.xz + vec2(.00001));
	vec3 eye = vec3(direction.x,.0,direction.y);
	float local = atan(dot(eye,normalize(MODEL_MATRIX[0].xyz)),dot(eye,normalize(MODEL_MATRIX[2].xyz)));
	aspect=mod(floor(local/(PI*.5)+.5),4.);
	variation=sin(dot(center.xz,vec2(9.183,2.467)));
	remote=smoothstep(68.,345.,distance(center,CAMERA_POSITION_WORLD));
	vec3 right=vec3(direction.y,.0,-direction.x);
	mat4 facing=mat4(vec4(right*length(MODEL_MATRIX[0].xyz),.0),
		vec4(.0,length(MODEL_MATRIX[1].xyz),.0,.0),
		vec4(eye,.0),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX=VIEW_MATRIX*facing;
}

void fragment() {
	vec4 c=texture(atlas,vec2((aspect+UV.x)*.25,UV.y));
	vec3 crown=mix(c.rgb,c.rgb*vec3(.74,.89,.8),remote);
	float leaf=smoothstep(-.03,.06,c.g-c.r);
	float shade=(.92+.13*variation)*(.85+.22*(1.-UV.y));
	vec3 green=mix(crown,vec3(.14+.047*variation,.24+.053*variation,.155),remote*.354)*shade;
	vec3 amber=green*vec3(1.67,1.01,.54)+vec3(.045,.011,.0);
	ALBEDO=mix(green,amber,fall*leaf*.79);
	ALBEDO=mix(ALBEDO,ALBEDO*.53+vec3(.31,.35,.37),snow*leaf*.63);
	if (horizon) {
		ALBEDO *= vec3(.83) + COLOR.rgb * .24;
	}
	ALPHA=c.a;
	ALPHA_SCISSOR_THRESHOLD=mix(.289,.19,remote);
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.0,1.,.0));
	ROUGHNESS=1.;
}
