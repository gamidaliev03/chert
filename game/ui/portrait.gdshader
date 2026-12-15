shader_type canvas_item;
void fragment() {
	// AtlasTexture coordinates may refer to any of the sixteen squares.
	vec2 local = fract(UV * 4.0);
	float d = length(local - vec2(0.5));
	vec4 portrait = texture(TEXTURE, UV);
	vec3 tone = mix(portrait.rgb,vec3(1.0,.77,.38),smoothstep(.433,.446,d));
	COLOR = vec4(tone,1.0-smoothstep(.46,.478,d));
}
