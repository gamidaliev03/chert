extends RefCounted

# Physical lengths in the imported rig. The shins and feet sit just off the
# centreline. Correct the rest angles so an extended leg reaches the pavement.
const THIGH := 0.393183
const SHIN := 0.431376
const THIGH_OFFSET := 0.030525
const SHIN_OFFSET := -0.041739
const ANKLE := 0.0955

var phase := .25
var motion := 0.0
var run := 0.0
var sit := 0.0
var duck := 0.0
var air := 0.0
var vertical := 0.0
var bank := 0.0
var drive := 0.0
var landing := 0.0
var skid := 0.0
var skid_input := 0.0
var grounded := true
var cadence := 1.0
var contact := .54
var reach := 0.0
var up := .918
var back := 0.0
var roll := 0.0
var arm := 0.0
var lift := 0.0
var tempo := 1.0
var stride_scale := 1.0
var grade := .0
var angle := [Vector3.ZERO, Vector3.ZERO]
var step: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _impact_speed := 0.0
var _landing_time := 1.0
var _turn_target := 0.0
var _drive_target := 0.0
var _lead := 0


func locomotion(v: float, on_ground: bool, turn: float, accel: float) -> void:
	if grounded and not on_ground:
		_lead = 0 if phase < .23 or phase > .73 else 1
	elif on_ground and not grounded:
		_impact_speed = clampf(-vertical / 5.2, 0.0, 1.3)
		_landing_time = 0.0
	grounded = on_ground
	vertical = v
	_turn_target = clampf(turn, -1.0, 1.0)
	_drive_target = clampf(accel, -1.0, 1.0)


func advance(speed: float, seated: bool, crouched: bool, dt: float, travel := Vector3.FORWARD) -> void:
	var ease := 1.0 - exp(-14.0 * dt) if dt > 0 else 1.0
	var fast := 1.0 - exp(-23.0 * dt) if dt > 0 else 1.0
	sit = lerpf(sit, float(seated), ease)
	duck = lerpf(duck, float(crouched and not seated), fast)
	air = lerpf(air, float(not grounded and not seated), fast)
	skid = skid_input * (1.0 - air) * (1.0 - sit)
	bank = lerpf(bank, _turn_target, ease)
	drive = lerpf(drive, _drive_target, ease)
	_landing_time += dt
	landing = _impact_speed * smoothstep(0, .057, _landing_time) * (1.0 - smoothstep(.065, .26, _landing_time))
	speed = maxf(0.0, speed) / maxf(.75, stride_scale)
	speed = lerpf(speed, minf(1.93, speed), duck)
	var moving := smoothstep(.015, .68, speed)
	if motion < .029 and moving > .07:
		# Begin in mid-stance, avoiding a half-stride pop when resuming.
		phase = .25 if phase < .5 else .75
	motion = lerpf(motion, moving * (1.0 - sit), ease)
	run = lerpf(run, smoothstep(1.67, 4.42, speed) * (1.0 - duck), ease)
	# Stride frequency in full cycles per second. Running has a short aerial
	# interval, so a long stride never requires an impossibly long leg.
	# Side steps are shorter and quicker. Otherwise the inside shoe crosses
	# the other ankle halfway through a shuffle or a reversing turn.
	var sideways := absf(travel.x)
	var reversing := maxf(.0, travel.z)
	cadence = (1.01 + .28 * run + .095 * maxf(0.0, speed - 1.1)
		+ duck * .30 + .53 * sideways + .19 * reversing + .71 * absf(grade)) * tempo
	cadence *= minf(1.0, .17 + speed * .745)
	contact = lerpf(.54, .286, run) + .042 * duck
	# Shorten stance rather than sliding the planted foot at top speed.
	var span_limit := lerpf(.838 - .166 * reversing - .49 * absf(grade), .328, sideways)
	contact = minf(contact, span_limit * cadence / maxf(.01, speed))
	var span := speed / maxf(.001, cadence) * contact
	reach = lerpf(reach, span * .5 * motion, fast)
	if not seated:
		phase = fposmod(phase + dt * cadence * moving * (1.0 - .82 * air) * (1.0 - skid), 1.0)
	var cycle := phase * TAU
	# The centre of mass passes over a planted leg when walking. Running
	# instead compresses it under load, then lifts the body during flight.
	var middle := absf(wrapf(phase - .5 * contact, -.25, .25))
	var edge := sqrt(.810 ** 2 - reach ** 2)
	var apex := lerpf(minf(.798, edge + .069), edge - .044, run)
	var height := lerpf(apex, edge, smoothstep(0, minf(.25, .5 * contact), middle))
	var flight := maxf(.0, .5 - contact)
	if flight > .001 and middle > .5 * contact:
		var t := (middle - .5 * contact) / (.5 * flight)
		height += (.034 + run * .079) * smoothstep(.0, .21, flight) * (2.0 * t - t * t)
	var distance := lerpf(.822, height, motion)
	back = .127 * duck + .045 * landing + .017 * drive * motion
	up = ANKLE + distance - .415 * duck - .136 * landing - .052 * absf(drive) * motion
	up = lerpf(lerpf(up, .898, air), .504, sit)
	up = lerpf(up, .174, smoothstep(.0, .93, skid))
	back = lerpf(back, .142, skid)
	roll = -sin(cycle + .16) * motion * (.040 + .025 * run) * (1.0 - skid)
	arm = cos(cycle + .09 + run * .31) * motion * (1. - .59 * sideways - 1.66 * reversing)
	lift = (1.0 - air) * motion * (lerpf(.129, .309, run) + .09 * maxf(.0, grade))
	for index in 2:
		_leg(index, 1. - .74 * sideways - 1.56 * reversing)


func _leg(index: int, toe_scale: float) -> void:
	var side := -1.0 if index == 0 else 1.0
	var p := fposmod(phase + float(index) * .5, 1.0)
	var u := clampf((p - contact) / maxf(.001, 1.0 - contact), 0.0, 1.0)
	var forward := lerpf(reach, -reach, minf(1.0, p / contact))
	var clearance := .0
	var heel_down := .123 * (1.0 - run * .69)
	var heel_up := -.21 - run * .14
	var stance := minf(1.0, p / contact)
	var toe := motion * (heel_down * (1.0 - smoothstep(.0, .19, stance))
		+ heel_up * smoothstep(.75, 1.0, stance))
	if p > contact:
		var swing := smoothstep(0.0, 1.0, u)
		forward = lerpf(-reach, reach, swing)
		clearance = lift * sin(u * PI) * (.97 + .22 * cos(u * PI))
		toe = motion * (lerpf(heel_up, heel_down, smoothstep(.08, .92, u))
			- lerpf(.19, .38, run) * sin(PI * minf(1.0, u * 1.65)))
	toe *= toe_scale
	var roll_clearance := (.17 if toe < 0 else .088) * absf(sin(toe)) - .08 * (1.0 - cos(toe))
	clearance = maxf(clearance, roll_clearance)
	step[index] = Vector3(forward, clearance, toe)
	forward += back * (1.0 - sit)
	if sit > .0:
		# Move the feet under the knees as the hips descend. Blending a
		# second time in joint angles would pull both heels under the floor.
		forward = lerpf(forward, .35, sit)
		clearance = lerpf(clearance, .0, sit) + .026 * sin(sit * PI)
		toe *= 1. - sit
	if skid > .0:
		# Sink on two bent knees before extending the leading leg. The
		# trailing foot stays near the hip to push off on recovery.
		var open := smoothstep(.32, 1.0, skid)
		var plant := smoothstep(.0, .48, skid)
		var target := lerpf(.33, .80, open) if index == 1 else lerpf(.22, .162, open)
		forward = lerpf(forward, target, plant)
		toe = lerpf(toe, .67 * open if index == 1 else .037, plant)
		clearance = lerpf(clearance, .087 * sin(toe) - .08 * (1.0 - cos(toe)), plant)
	var down := maxf(.026 if skid > .001 else .25,
		up - ANKLE - clearance + side * roll * .095 - grade * forward)
	toe += atan(grade)
	var distance := clampf(Vector2(forward, down).length(), .15, THIGH + SHIN - .0001)
	var hip := atan2(forward, down) + acos(clampf((THIGH ** 2 + distance ** 2 - SHIN ** 2)
		/ (2.0 * THIGH * distance), -1.0, 1.0)) - THIGH_OFFSET
	var knee := acos(clampf((THIGH ** 2 + SHIN ** 2 - distance ** 2)
		/ (2.0 * THIGH * SHIN), -1.0, 1.0)) - PI + THIGH_OFFSET - SHIN_OFFSET
	if air > 0.0:
		var rise := smoothstep(-4.4, 2.6, vertical)
		var lead := index == _lead
		hip = lerpf(hip, lerpf(.47, 1.16, rise) if lead else lerpf(.09, -.28, rise), air)
		knee = lerpf(knee, lerpf(-.70, -1.39, rise) if lead else lerpf(-.5, -1.02, rise), air)
		toe = lerpf(toe, -.15 if lead else -.67, air)
	angle[index] = Vector3(hip, knee, -hip - knee + toe)
