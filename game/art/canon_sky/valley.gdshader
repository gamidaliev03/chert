shader_type sky;

uniform sampler2D ranges_and_bay : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D evening_valley : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 zenith : source_color = vec4(0.46, 0.55, 0.63, 1.0);
uniform vec4 horizon : source_color = vec4(0.78, 0.73, 0.68, 1.0);
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.0;
uniform float winter : hint_range(0.0, 1.0) = 0.0;
uniform float autumn : hint_range(0.0, 1.0) = 0.0;

float stellar_seed(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float cloud_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.), vec2(1.), fract(point));
	float left = mix(stellar_seed(cell), stellar_seed(cell + vec2(0., 1.)), blend.y);
	float right = mix(stellar_seed(cell + vec2(1., 0.)), stellar_seed(cell + vec2(1.)), blend.y);
	return mix(left, right, blend.x);
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float angle = atan(direction.x, abs(direction.z) < .00001 ? .00001 : -direction.z);
	float elev = asin(clamp(direction.y, -1., 1.));
	// Reflect both ends of the broad plate across natural headlands, with no wrap seam.
	float u = abs(fract(angle / TAU + .53) * 2. - 1.);
	// Keep the foothills close to the astronomical horizon at normal eye height.
	float v = .69 - elev / .51;
	vec3 mountains = texture(ranges_and_bay, clamp(vec2(u, v), vec2(.001), vec2(.999))).rgb;
	float land = smoothstep(.44, .78, v);
	float lum = dot(mountains, vec3(.30,.59,.11));
	mountains = mix(mountains, vec3(lum*1.21,lum*.86,lum*.61), autumn*land*.42);
	mountains = mix(mountains, vec3(.50,.57,.59) * (.52+lum), winter*land*.52);
	vec3 air = mix(horizon.rgb, zenith.rgb, sqrt(max(direction.y, 0.)));
	vec3 painting = mountains * mix(vec3(.14,.21,.33), vec3(.98,1.,1.), daylight);
	// The west-facing sunset adds warm clouds, while other directions keep their ridges.
	float west = pow(max(0.,-direction.x), 3.);
	vec3 glow = texture(evening_valley, vec2(u,clamp(v,0.,1.))).rgb;
	painting = mix(painting, glow, .64*dusk*west*(1.-land));
	painting = mix(painting, vec3(dot(painting,vec3(.28,.56,.16)))*vec3(.74,.88,1.01), .63*cloud_cover);
	float high = smoothstep(.04,.26,v);
	float veil = (1.0 - smoothstep(.01,.20,elev)) * (.36 + .23*cloud_cover);
	painting = mix(painting, horizon.rgb, veil);
	vec3 sky_color = mix(air, painting, high);
	if (cloud_cover > 0.0) {
		vec2 deck = direction.xz * vec2(2.8, 4.3) / (max(.03, direction.y) + .24);
		float field = .68 * cloud_noise(deck) + .23 * cloud_noise(deck * 2.4 + 8.)
			+ .09 * cloud_noise(deck * 5.1 - 17.);
		float shade = smoothstep(.26, .72, field);
		float opacity = smoothstep(.63 - .46 * cloud_cover, .79 - .36 * cloud_cover, field);
		opacity *= cloud_cover * (1.0 - land) * smoothstep(.012, .095, elev);
		vec3 cloud_color = mix(vec3(.080, .105, .146), vec3(.28, .32, .37), daylight);
		cloud_color *= mix(1.15, .50, shade);
		cloud_color += vec3(.17, .094, .080) * dusk * (.21 + .46 * west) * (1.0 - shade);
		sky_color = mix(sky_color, cloud_color, opacity);
	}
	vec2 stars_uv = vec2(angle,elev) * 128.;
	vec2 cell = floor(stars_uv);
	float radius = .23 + .13*stellar_seed(cell+3.);
	float star = (1.-smoothstep(radius*.30,radius,length(fract(stars_uv)-.5))) * step(.985,stellar_seed(cell));
	float clear_night = (1.-daylight)*(1.-cloud_cover)*smoothstep(.27,.60,elev);
	sky_color += star*clear_night*vec3(.63,.69,.75);
	COLOR = sky_color;
}
