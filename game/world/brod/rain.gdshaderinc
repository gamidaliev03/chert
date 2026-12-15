// One tiny ring per wet cell. Positions stay fixed in world coordinates,
// including during turns. Only close wet surfaces do the extra math.
uniform float brod_drizzle = 0.;

float rain_sheen(vec2 p, float distance_to_eye) {
	vec2 tile=p*2.31;
	vec2 id=floor(tile);
	vec3 f=fract(id.xyx*vec3(.1031,.103,.0973));
	f+=dot(f,f.yzx+33.33);
	vec2 seed=fract((f.xx+f.yz)*f.zy);
	vec2 d=fract(tile)-.5-(seed-.5)*.36;
	float phase=fract(TIME*(.58+seed.y*.77)+seed.x)*1.42;
	float radius=.033+phase*.263;
	float ring=1.-smoothstep(.0,.022+distance_to_eye*.00155,abs(radius-length(d)));
	float fade=1.-smoothstep(7.,19.,distance_to_eye);
	return ring*max(.0,1.-phase)*fade*smoothstep(.0,.58,brod_drizzle)*(.19+.41*seed.y);
}
