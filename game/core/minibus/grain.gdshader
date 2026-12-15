shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Signed local coordinates keep the weave stitched to moving clothes, and
// derivatives fade out threads finer than a screen pixel on small phones.
varying vec3 object_space;
varying vec3 local_normal;
void vertex() {
	object_space = VERTEX;
	local_normal = NORMAL;
}
void fragment() {
	vec3 n = abs(local_normal);
	vec2 p = n.y > .62 ? object_space.xz : vec2(n.x > .67 ? object_space.z : object_space.x, object_space.y);
	vec3 paint = COLOR.rgb;
	float id = floor(UV2.x + .5);
	vec2 density = fwidth(p);
	float cloth = float(id == 39.);
	float metal = float(id == 41.);
	float lit = float(id == 40.);
	float wood = float(id == 38.);
	float focus = 1. - smoothstep(.0021, .0068, max(density.x, density.y));
	float warp = sin(684. * p.x) * cos(722. * p.y);
	float stitch = sin(183. * (p.x + p.y)) * cos(168. * (p.y - p.x));
	float grain = sin(119. * p.y + 2.3 * sin(14. * p.x + p.y * 43.));
	float sheen = pow(1. - clamp(dot(NORMAL, VIEW), .0, 1.), 3.);
	float bright = .978 + cloth * (.062 * warp * focus + .023 * stitch) + wood * .073 * grain;
	ALBEDO = paint * bright;
	ROUGHNESS = .78 + cloth * .14 - metal * .29;
	SPECULAR = .12 + metal * .18;
	EMISSION = paint * (lit * .325 + sheen * cloth * .096) + vec3(.021,.037,.05) * sheen * metal;
}
