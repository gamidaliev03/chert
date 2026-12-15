extends RefCounted

## Coordinates are shared by art, the camera and actors. A landing is
## bounded by the two apartment thresholds. The two flights wrap around
## the central post and meet on the sunlit half-landing.
const STORY := 3.36
const DOOR := 2.81
const WIDTH := 1.77
const Z := 2.24
const HALL := 2.36
const INSIDE := 3.24
const DEEP := 4.65
const NEAR := .512
const LANE := 1.343
const START := .168
const TREAD := .269
const STEPS := 10
const RISE := STORY/(STEPS*2.)
const END := START-TREAD*STEPS
const FLIGHT := .62-END
const BEND := 3.69
const LENGTH := FLIGHT*2.+BEND
const MAIL := Vector2(.0,.315)
const EXIT := Vector2(.0,4.64)
const DOORWAY := Vector2(DOOR,Z)
const GUEST := Vector2(5.28,.677)
const LEDGE := Vector2(6.42,.052)
const TV := Vector2(7.944,2.089)
const MAT := Vector2(6.508,3.57)
const DROP := Vector2(6.04,1.55)
const DISK := Vector2(6.34,.94)


static func side(flat: int) -> int:
	return -1 if flat%2==0 else 1


static func mirror(p: Vector2,hand: int) -> Vector2:
	return Vector2(p.x*hand,p.y)


static func world(p: Vector2,level: int,up := .0) -> Vector3:
	return Vector3(p.x,level*STORY+up,p.y)


static func valid(p: Vector2,left: bool,right: bool,guest: bool,bulky := false) -> bool:
	var x := absf(p.x)
	var z := p.y
	if z>DEEP or z<-.037:
		return false
	var trim := .104 if bulky else .0
	if x<=HALL-trim:
		if z<NEAR+trim or z>DEEP-trim:
			return false
		# The corner pipes and the framed doorpost have solid feet.
		return not (x>2.053-trim and (z<1.12+trim or z>4.009-trim))
	if not (right if p.x>0. else left):
		return false
	if x<INSIDE+trim:
		return absf(z-Z)<.443-trim
	if x>8.19-trim or z<.157+trim or z>DEEP-trim:
		return false
	# Refrigerator, kitchenette, television cabinet and a low settee.
	if x>7.35-trim and z<3.03+trim:
		return false
	if x>5.10-trim and z<.521+trim:
		return false
	if x>7.147-trim and z>3.219-trim:
		return false
	if x<5.718+trim and z>3.777-trim:
		return false
	if x<4.56+trim and z<1.81+trim:
		return false
	if guest and Vector2(x,z).distance_squared_to(GUEST)<pow(.744+trim,2):
		return false
	return true


static func walk(p: Vector2,d: Vector2,left: bool,right: bool,guest: bool,bulky := false) -> Vector2:
	var q := p+d
	if valid(q,left,right,guest,bulky):
		return q
	# Centre the capsule on the threshold when walking straight at the
	# jamb. This also lets an analogue stick or held key leave the room.
	var near_door := (p.x>0. and right) or (p.x<.0 and left)
	if near_door and absf(d.x)>absf(d.y)*1.65 and absf(p.y-Z)<1.3 and absf(p.x)>2.03:
		var toward := move_toward(p.y,Z,absf(d.x)*1.25)
		if valid(Vector2(p.x,toward),left,right,guest,bulky):
			p.y = toward
	q = Vector2(p.x+d.x,p.y)
	if valid(q,left,right,guest,bulky):
		p.x = q.x
	q = Vector2(p.x,p.y+d.y)
	if valid(q,left,right,guest,bulky):
		p.y = q.y
	return p


static func stair(p: float, lower: int) -> Vector3:
	var s := clampf(p,.0,1.)*LENGTH
	var y := lower*STORY
	var up := s<FLIGHT
	if up or s>FLIGHT+BEND:
		var z := .62-(s if up else LENGTH-s)
		# The walking surface follows the tops of the treads. The rig
		# places its two soles separately as it transfers weight.
		var rise := clampf((START-z)/TREAD+.46,.0,float(STEPS))*RISE
		return Vector3(-LANE if up else LANE,
			y+(rise if up else STORY-rise),z)
	var angle := (s-FLIGHT)/BEND*PI
	return Vector3(-LANE*cos(angle),y+STORY*.5,END-.947*sin(angle))


static func box_center(p: Vector2) -> Vector2:
	return Vector2(clip_side(p.x),clampf(p.y,.78,4.05))


static func clip_side(x: float) -> float:
	return clampf(x,-7.37,7.37)

