shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float night = 0.0;
uniform float wet = 0.0;
uniform int season = 0;
varying float up;
varying vec2 world_xz;
varying vec2 wall_uv;

void vertex() {
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_xz = world.xz;
	vec3 face=abs(MODEL_NORMAL_MATRIX * NORMAL);
	wall_uv = face.y > .58 ? world.xz : vec2(face.x>face.z ? world.z : world.x,-world.y);
}

void fragment() {
	float id = floor(UV2.x + 0.5);
	vec2 grid = vec2(4.,8.);
	vec2 cell = vec2(mod(id, 4.0), floor(id * 0.25));
	vec2 uv = (cell + clamp(fract(UV),vec2(.025),vec2(.975))) / grid;
	// Derivatives from unwrapped coordinates prevent white atlas seams at repeat boundaries.
	vec2 dx = clamp(dFdx(UV),vec2(-.033),vec2(.033)) / grid;
	vec2 dy = clamp(dFdy(UV),vec2(-.033),vec2(.033)) / grid;
	vec3 ink = textureGrad(paint,uv,dx,dy).rgb;
	vec3 albedo = ink * COLOR.rgb;
	float road = float(id == 25.);
	float marking = float(id == 26.);
	float paving = float(id == 11. || id == 15.);
	float roof = float(id == 4. || id == 12.);
	// Cool ash asphalt and limestone walks share a base under the warm street light.
	// Keep the painted markings, storefronts and window atlas in their own colors.
	float stone = max(road, paving);
	float value = dot(albedo, vec3(.27, .58, .15));
	vec3 mineral_tone = mix(vec3(.88, .94, 1.0), vec3(.65, .74, .83), road);
	albedo = mix(albedo, mix(albedo, vec3(value), .82) * mineral_tone, stone);
	if (id >= 32.) {
		ink=vec3(1.);
		if (id==42.) {
			if (length(vec2(UV.x-.5,max(.0,.5-UV.y*2.19))) > .51) { discard; }
			ink=detail_tex(fronts,vec2(.0),UV);
		} else if (id==33.) {
			ink=detail_tex(fronts,vec2(0.),UV);
		} else if (id==34.) {
			ink=detail_tex(fronts,vec2(1.,0.),UV);
		} else if (id==35.) {
			ink=detail_tex(fronts,vec2(1.),UV);
		} else if (id==36.) {
			ink=detail_tex(fronts,vec2(0.,1.),wall_uv*.68);
		} else if (id==37.) {
			ink=vec3(.97+(lumin(detail_tex(surfaces,vec2(0.,1.),wall_uv*.33))-.80)*1.23);
		} else if (id==38.) {
			float grain=lumin(detail_tex(surfaces,vec2(0.,1.),wall_uv*vec2(.38,2.56)));
			ink=vec3(.98+(grain-.80)*.85+sin(wall_uv.y*83.+grain*13.)*.068);
		} else if (id==45.) {
			float grit=lumin(detail_tex(surfaces,vec2(.0),world_xz*.537));
			ink=vec3(.962+clamp((grit-.36)*1.23,-.31,.40));
		} else if (id==46.) {
			// Dark velvet. Preserve its painted colour without the picnic weave.
			float nap=lumin(detail_tex(surfaces,vec2(0.,1.),wall_uv*vec2(.84,.23)));
			ink=vec3(.93+clamp((nap-.83)*.57,-.19,.13));
		} else if (id==39.) {
			vec2 thread=fract(wall_uv*8.);
			ink=vec3(1.);
			vec2 line=smoothstep(vec2(.34),vec2(.40),thread);
			ink=mix(COLOR.rgb,vec3(.98,.91,.79),(2.-line.x-line.y)*.36);
		}
		albedo= id==39. ? ink : COLOR.rgb*ink;
		if (id==43. && season==1) {
			albedo*=vec3(1.53,.85,.53);
		} else if (id==44. && season==2) {
			albedo=vec3(.73,.79,.87);
		}
	} else if (id==0. || id==2.) {
		float grit=lumin(detail_tex(surfaces,vec2(0.,1.),wall_uv*.31));
		albedo=mix(albedo,COLOR.rgb*(.97+(grit-.80)*.97),.62);
	} else if (id==1.) {
		vec3 brick=detail_tex(fronts,vec2(0.,1.),wall_uv*.58);
		albedo=mix(albedo,brick,.72);
	} else if (road>.5) {
		float grit=lumin(detail_tex(surfaces,vec2(0.),world_xz*.56));
		albedo = vec3(.282,.314,.376)*(.98+clamp((grit-.36)*1.5,-.33,.40));
	} else if (paving>.5) {
		vec3 slab=detail_tex(surfaces,vec2(1.,0.),world_xz*.379);
		albedo = slab*vec3(1.05,1.,1.)*mix(COLOR.rgb,vec3(1.),.75);
	}
	float upward = smoothstep(.43,.88,up);
	float patches = .48 + .21 * sin(world_xz.x*1.13+world_xz.y*.54) + .19 * sin(world_xz.y*1.64-world_xz.x*.37);
	float dampness = wet * upward * (.46 + .54*patches);
	albedo *= 1.0 - dampness * (.15 + road*.25);
	float snow = 0.;
	if (season == 2 && up>.35) {
		float edge = smoothstep(.68,.98,abs(UV2.y));
		snow = upward * (road * (.018 + edge*(.58+.25*patches)) + marking*.04
			+ paving*(.32+.41*patches) + roof*(.87+.11*patches)
			+ (1.-max(max(road,marking),max(paving,roof))) * (.62+.23*patches));
		if (id==45.) { snow*=.34; }
		albedo=mix(albedo,vec3(.79,.84,.86),clamp(snow,0.,1.));
	}
	ALBEDO = albedo;
	ROUGHNESS = mix(.92,.43,dampness*(1.-snow));
	SPECULAR = .15+dampness*.25;
	float glass = smoothstep(-.025,.035,ink.b-ink.r) * (1.0 - smoothstep(.51,.74,ink.r));
	float glow = UV2.y >= 1.5 ? 1.0 : glass;
	float film = smoothstep(.45,.66,patches) * dampness;
	float grazing = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 gleam = vec3(.024,.035,.052) * film * grazing;
	EMISSION = road == 0. ? vec3(.99,.57,.20) * clamp(UV2.y,0.,1.) * glow * night * 1.3 : gleam;
	if (id >= 32.) {
		EMISSION=vec3(0.);
		if (id==33. || id==34. || id==42.) {
			EMISSION=decorative_window(ink,night,UV2.y)+ink*.09;
			ROUGHNESS=.32;
			SPECULAR=.31;
		} else if (id==40.) {
			EMISSION=COLOR.rgb*(night*1.5 + .31);
		} else if (id==44.) {
			EMISSION=COLOR.rgb*.17;
		} else if (id==46.) {
			EMISSION=COLOR.rgb*(.05+.34*grazing);
			ROUGHNESS=.79;
		} else if (id==41.) {
			ROUGHNESS=.31;
			SPECULAR=.40;
		}
	}
}
