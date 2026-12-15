shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/brod/samples.gdshaderinc"
#include "res://world/brod/rain.gdshaderinc"

uniform vec4 paint : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float weathering : hint_range(0.0, 1.0) = 0.5;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float snow = 0.0;
uniform float night = 0.0;
uniform int surface_id = 2;
varying vec3 world;
varying vec3 wall;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	wall = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 p = wall.y > .52 ? world.xz : vec2(wall.x > wall.z ? world.z : world.x, -world.y);
	vec3 color=paint.rgb;
	float broad = speckle(p*.38+vec2(8.6,4.2));
	float grain = .5;
	float gloss = .12;
	float road = 0.;
	float paved = 0.;
	float upright = smoothstep(.52,.82,wall.y);
	int id=surface_id;
	if (id==12) {
		id=int(floor(UV2.x+.5));
		color=COLOR.rgb;
	}
	if (id == 0 || id == 8 || id == 11) {
		vec3 tar = detail_tex(surfaces,vec2(0.),p*.56);
		grain=lumin(tar);
		float fine=clamp((grain-.36)*2.,-.33,.40);
		color *= 1. + fine*.74 + (broad-.5)*.15;
		if (id == 11) {
			color = mix(vec3(.25,.26,.27), color, smoothstep(.03,.37,grain+.25*broad));
		}
		// A pair of slightly darker tyre paths along Sadovaya, never on other roads.
		if (surface_id==0) {
			float center=abs(abs(abs(p.x-9.2)-2.35)-.79);
			float treads=1.-smoothstep(.12,.48,center);
			color*=1.-treads*(.045+.12*broad);
		}
		road=1.;
	} else if (id==1) {
		vec3 tile=detail_tex(surfaces,vec2(1.,0.),p*.379);
		grain=lumin(tile);
		color *= (.96 + (grain-.64)*1.39 + (broad-.5)*.17);
		color *= mix(vec3(1.),tile/max(.12,grain),.42);
		paved=1.;
	} else if (id==13) {
		vec3 stone=detail_tex(surfaces,vec2(.0),p*.737);
		grain=lumin(stone);
		float grain_scale=1.-smoothstep(.018,.073,length(fwidth(p)));
		float pebbles=speckle(p*23.1+vec2(5.32,1.74));
		color*=1.+clamp((grain-.365)*1.5,-.39,.5)+(broad-.5)*.321+(pebbles-.5)*.297*grain_scale;
		gloss=.047;
	} else if (id==3) {
		vec3 brick=detail_tex(fronts,vec2(0.,1.),p*vec2(.68,.78));
		grain=lumin(brick);
		color=mix(color,brick*vec3(1.06,1.03,1.0),.76);
	} else if (id==4 || id==10) {
		vec2 wood=vec2(p.x*1.72,p.y*.24);
		grain=lumin(detail_tex(surfaces,vec2(0.,1.),wood));
		float rings=sin(p.x*93.+3.0*sin(p.y*.83+p.x*4.)+(grain-.79)*9.);
		float crisp=1.-smoothstep(.008,.046,length(fwidth(p)));
		color*=1.+(grain-.8)*.71+(.092*rings)*crisp+(broad-.5)*.16;
		if (id==10) {
			vec2 board=vec2(p.x*5.3,p.y*.63+spot(vec2(floor(p.x*5.3),.0)));
			vec2 line=min(fract(board),1.-fract(board));
			float edge=smoothstep(.0,.012+fwidth(board.x)*.45,line.x);
			edge*=smoothstep(.0,.003+fwidth(board.y)*.46,line.y);
			edge=mix(1.,edge,1.-smoothstep(.08,.68,length(fwidth(board))));
			float tone=spot(floor(board))-.5;
			color*=1.+.28*tone-(1.-edge)*.40;
			gloss=.27;
		}
	} else if (id==5) {
		grain=lumin(detail_tex(surfaces,vec2(0.,1.),p*.48));
		color*=.95+(grain-.77)*.38;
		gloss=.39;
	} else if (id==6 || id==9) {
		vec2 q = p*vec2(5.4,5.4);
		vec2 thread = fract(q);
		vec2 fade = 1.-smoothstep(vec2(.08),vec2(.32),fwidth(q));
		if (id==6) {
			float check=dot(vec2(1.)-smoothstep(vec2(.265),vec2(.315),thread),fade)*.34;
			color=mix(color, vec3(.93,.85,.70),check);
		} else {
			vec2 m=abs(fract(q*.55)-.5);
			float carpet=sin((m.x+m.y)*18.84);
			color*=.94+.11*carpet*fade.x;
		}
		grain=lumin(detail_tex(surfaces,vec2(0.),p*1.78));
		color*=1.+(grain-.35)*.68;
	} else {
		vec3 plaster = detail_tex(surfaces,vec2(0.,1.),p*.293);
		grain=lumin(plaster);
		float low=(1.-smoothstep(-.06,.65,world.y))*(1.-upright);
		color*=1.+weathering*((grain-.803)*1.39+(broad-.5)*.25-low*.25);
	}
	float wet=rain*upright;
	float film=smoothstep(.42,.66,broad+.23*(grain-.5))*wet*max(road,paved);
	float frost=snow*upright*(.62+broad*.31)*mix(1.,.2,road);
	color=mix(color,vec3(.81,.85,.90),frost);
	color*=1.-wet*.22-film*.18;
	// Low-cost wet reflection. Lamp streaks respond to camera angle, weather and
	// pavement roughness. They remain in the ground shader (no screen copy).
	if (film>.005) {
		vec3 ray = normalize(world-CAMERA_POSITION_WORLD);
		vec3 reflected=reflect(ray,vec3(0.,1.,0.));
		float horizon=pow(1.-clamp(-ray.y,0.,1.),2.);
		vec2 point=world.xz+reflected.xz*min(25.,4.66/max(.006,reflected.y));
		float streak=.025+.12*horizon;
		float lamp=1.-smoothstep(.05,.96,abs(point.x-5.05)+abs(fract(point.y/32.)-.50)*8.);
		float window_light = smoothstep(.65,1.,speckle(vec2(point.y*1.5,point.x*.18)));
		EMISSION=film*(mix(vec3(.15,.23,.34),vec3(.07,.10,.18),night)*(.3+.7*horizon)
			+night*vec3(1.,.58,.24)*(lamp*.85+streak*window_light));
		float eye_distance=length(VERTEX);
		vec2 azimuth=world.xz+reflected.xz*min(44.,4.44/max(.01,reflected.y));
		// Warm streaks lengthen when viewed along the road. A fine broken
		// reflection under each curb light stays visible even from the car.
		float edge=abs(abs(azimuth.x)-4.45);
		float beam=1.-smoothstep(.0,2.55,edge);
		float d=abs(fract((azimuth.y+3.0)/22.)-.5);
		float pool=(1.-smoothstep(.0,.29,d))*beam*beam;
		EMISSION+=night*film*pool*vec3(.6,.35,.112)*(.35+.73*grain);
		EMISSION+=film*horizon*vec3(.018,.041,.087);
		if (brod_drizzle>.015 && eye_distance<19.) {
			EMISSION+=vec3(.37,.56,.76)*rain_sheen(world.xz,eye_distance)*film;
		}
	}
	ALBEDO = max(vec3(.005),color);
	ROUGHNESS=clamp(1.-gloss+(.5-grain)*.21-wet*.17-film*.48,.12,1.);
	SPECULAR=.23+.45*film;
}
