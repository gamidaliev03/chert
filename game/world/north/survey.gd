extends RefCounted

## Shared coordinates for the pedestrian route, the town mesh and resident paths.
## North is -Z, the centre and the bridge's low end are to the south.
const River := preload("res://world/riverback.gd")
const BRIDGE_X := -45.
const HALF_SPAN := 2.52
const TOP := -100.
const TOE := -14.
const DECK_LIFT := .086
const PLAZA := Rect2(-116.,-100.,42.,11.)
const CROSSING := Rect2(1.75,-134.48,51.25,4.96)
const CROWN := 28.23
const QUAY := Rect2(-130.,-65.5,79.,6.5)
const PARADE := [
	Vector2(-130.,5.84),Vector2(-115.,6.53),Vector2(-97.,7.25),
	Vector2(-82.,6.95),Vector2(-73.,5.86),Vector2(-59.,3.67),Vector2(-51.,2.73)
]
const SITES := {
	"brod_lemonade": ["Лимонадная", Vector2(-134.,-107.3)],
	"brod_overlook": ["Смотровая Заречья", Vector2(-100.,-92.4)],
	"brod_zarechye": ["Часовая площадь", Vector2(-86.,-107.3)],
	"brod_fountain": ["Три карася", Vector2(-83.25,-97.2)],
	"brod_sunbridge": ["Солнечный мост", Vector2(-45.,-99.)]
}

static func earth(regions,x:float,z:float) -> float:
	return maxf(River.sample(x,z),regions.height_at(x,z))


static func walk_height(regions,x:float,z:float) -> float:
	if z>=TOP and z<=TOE and absf(x-BRIDGE_X)<=HALF_SPAN+.001:
		return bridge(regions,x,z)
	if x>=CROSSING.position.x and x<=CROSSING.end.x and absf(z+132.)<=2.481:
		return viaduct(regions,x,z)
	var ground := earth(regions,x,z)+DECK_LIFT
	if x> -53. and x<=-48. and z>=-89. and z<=-85.:
		var exit := lerpf(walk_height(regions,-53.,z),earth(regions,-48.,z)+DECK_LIFT,(x+53.)*.2)
		return maxf(ground,exit)
	if x>=QUAY.position.x and x<=QUAY.end.x:
		# A level stone embankment absorbs the irregularity in the river grid.
		# The two ramps and the slipway join it without a kerb.
		if z>=QUAY.position.y and z<=QUAY.end.y:
			return maxf(ground,parade(x,z))
		if x>=-129. and x<=-125. and z>=-89. and z<QUAY.position.y:
			var upper := earth(regions,x,-89.)+DECK_LIFT
			var t := (-z-65.5)/23.5
			return maxf(ground,lerpf(parade(x,-65.5),upper,t)+.82*t*(1.-t))
		if x>=-57. and x<=-53. and z>=TOP and z<QUAY.position.y:
			var upper := earth(regions,x,TOP)+DECK_LIFT
			var t := clampf((-z-65.5)/32.,.0,1.)
			var crossfall := (x+57.)*.144*smoothstep(.0,.16,t)*(1.-smoothstep(.79,1.,t))
			return maxf(ground,lerpf(parade(x,-65.5),upper,t)+1.46*t*(1.-t)+crossfall)
		if x>=-97. and x<=-93. and z>QUAY.end.y and z<=-44.:
			var t := minf(1.,(z+59.)/12.7)
			return maxf(ground,lerpf(parade(x,-59.),.112,t)+1.49*t*(1.-t))
	if z>=PLAZA.position.y and z<=PLAZA.end.y and x>=PLAZA.position.x and x<=PLAZA.end.x:
		# Widen the terrace towards the panorama, then feather it back into
		# the hill at each end. There is no step at the head of the square.
		var weight := smoothstep(-116.,-108.,x)*(1.-smoothstep(-86.,-74.,x))
		var ledge := earth(regions,x,TOP)+DECK_LIFT-(z-TOP)*.026
		ground = lerpf(ground,maxf(ground,ledge),weight)
	return ground


static func parade(x:float,z:float) -> float:
	return River.Grades._line(PARADE,x)-.018*(z+65.5)


# The bridge stands on a slope. Sampling only the plinth centre leaves
# the two downhill corners in midair. Bury the entire brick footprint.
static func pier_bottom(regions,x:float,z:float) -> float:
	var base:=earth(regions,x,z)-.4
	for u in [-.47,.0,.47]:
		for v in [-.59,.0,.59]:
			base=minf(base,earth(regions,x+u,z+v)-.14)
	return base


static func bridge(regions,x:float,z:float) -> float:
	var s := -z
	# Carry the rise past the water on piers, leaving the old path underneath.
	# Introduce crossfall only as the deck meets the crown of the hill.
	var grade := .80+(s-20.)*.271
	if s<20.:
		var toe := earth(regions,x,TOE)+DECK_LIFT
		return lerpf(toe,.80,(s-14.)/6.)
	var side := (BRIDGE_X-x)*.205*smoothstep(78.,91.,s)
	if s>91.:
		var end := earth(regions,x,TOP)+DECK_LIFT
		return lerpf(20.041+side,end,(s-91.)/9.)
	return grade+side


static func viaduct(regions,x:float,z:float) -> float:
	# Above the commuter line, leave the full height for the pantograph
	# and for the view from both sides of a passing train.
	var top := CROWN+.067*(1.-absf(z+132.)/2.48)
	if x<17.:
		var start := earth(regions,CROSSING.position.x,z)+DECK_LIFT
		return lerpf(start,top,(x-CROSSING.position.x)/(17.-CROSSING.position.x))
	if x>40.:
		var end := earth(regions,CROSSING.end.x,z)+DECK_LIFT
		return lerpf(top,end,(x-40.)/(CROSSING.end.x-40.))
	return top
