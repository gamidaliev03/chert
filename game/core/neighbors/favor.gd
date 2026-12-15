extends RefCounted

## Close-ups stay in the furnished 3D room. The player moves the basin,
## throws the actual envelope or plays the next illuminated note. A miss
## widens the next window. There are no instant failure screens.
const Plan := preload("res://core/neighbors/plan.gd")
const GOAL := {"leak":5,"post":3,"disc":7,"pick":4}
const ACCENT := [Color("#ff9a53"),Color("#54e4cf"),Color("#ffd853")]
const RHYTHM := [0,1,2,1,2,0,1,0,2,0,1,2]
const LETTERS := [1,2,0]
const PIPES := [1,0,2,1,2,0,1,0,2,0,2,1]
const SPACING := .962
const DROP_FROM := 2.682
const DROP_END := 1.022
const FACE := 1.311
const STEP := .365
const THROW := .452
const BASIN_SPEED := 3.47
const PAUSE := .48

var kind := ""
var events: Array[Dictionary] = []
var elapsed := .0
var done := false
var count := 0
var needed := 0
var misses := 0
var lane := 0
var seed_id := 0
var hand := 1
var dt_next := .0
var period := 1.
var lane_error := .0
var cursor := .0
var lock := .0
var flight := .0
var flying := false
var successful := false
var marker := Vector3.ZERO
var basin := .0
var vx := .0
var drip := .0
var tap_age := 1.
var streak := 0
var pulse := .0
var good := false
var target := .0
var played := false
var settle := .0


func _init(type: String, seed_value: int, direction: int) -> void:
	kind = type
	needed = GOAL[type]
	hand = direction
	seed_id = seed_value%12
	period = .864 if kind=="disc" else 1.096
	dt_next = 1.15
	_next()


func _next() -> void:
	var i := (seed_id+count+misses)%12
	match kind:
		"disc","pick":
			lane = RHYTHM[i]
			played = false
		"post":
			lane = LETTERS[(count+seed_id)%3]
		"leak":
			lane = PIPES[i]
			drip = -.618-minf(.342,misses*.053)
			marker = Vector3(Plan.DROP.x*hand+(lane-1)*SPACING,DROP_FROM,.745)


func window() -> float:
	return (.212 if kind=="disc" else .247)+minf(.103,.023*misses)


func _mark(hit: bool) -> void:
	tap_age = .0
	good = hit
	if hit:
		count += 1
		streak += 1
	else:
		misses += 1
		streak = 0
	events.append({"kind":"hit" if hit else "miss","lane":lane,"total":count,"mode":kind})
	if count>=needed:
		settle = PAUSE


func playable() -> bool:
	if done or settle>0. or lock>0. or flying:
		return false
	match kind:
		"disc","pick":
			return not played and absf(elapsed-dt_next)<=window()
		"post":
			return absf(cursor-lane)<.39+minf(.231,misses*.082)
		"leak":
			return absf(basin-(lane-1)*SPACING)<.453+minf(.184,misses*.052)
	return false


func press() -> void:
	if done or settle>0. or lock>0.:
		return
	match kind:
		"disc","pick":
			if played:
				return
			var hit := playable()
			played = true
			lock = .286
			_mark(hit)
		"post":
			if flying:
				return
			flying = true
			flight = 0.
			lane_error = cursor-lane
			successful = absf(lane_error)<.39+minf(.231,misses*.082)
			target = lane if successful else cursor
			events.append({"kind":"throw"})
		"leak":
			# One tap nudges the basin towards the illuminated valve.
			# This is also usable by a one-handed touchscreen player.
			vx = clampf(((lane-1)*SPACING-basin)*6.,-BASIN_SPEED,BASIN_SPEED)
			lock = .296


func tick(dt: float, steering: float) -> void:
	if done:
		return
	elapsed += dt
	tap_age += dt
	lock = maxf(.0,lock-dt)
	if settle>0.:
		settle -= dt
		if settle<=0.:
			done = true
		return
	match kind:
		"disc","pick":
			pulse = (elapsed-dt_next)/period
			if not played and elapsed>dt_next+window():
				_mark(false)
				played = true
			if elapsed>dt_next+maxf(.324,window()+.016):
				dt_next += period
				_next()
		"post":
			if flying:
				flight = minf(1.,flight+dt/THROW)
				var end := Vector3(.0,FACE+(target-1.)*STEP,.315)
				marker = Vector3(.209,1.141,1.614).lerp(end,flight)
				marker.y += .232*sin(flight*PI)
				if flight>=1.:
					flying = false
					_mark(successful)
					_next()
					lock = .165
			else:
				cursor = 1.+sin(elapsed*(1.734-minf(.45,.075*misses)))
				marker = Vector3(.209,1.141,1.614)
		"leak":
			var desired := steering*BASIN_SPEED
			if lock>0. and absf(steering)<.15:
				desired = clampf(((lane-1)*SPACING-basin)*6.,-BASIN_SPEED,BASIN_SPEED)
			vx = move_toward(vx,desired,dt*27.)
			basin = clampf(basin+vx*dt,-1.121,1.121)
			var age := drip
			drip += dt/(.878+minf(.23,misses*.057))
			if age<0. and drip>=0.:
				events.append({"kind":"drip","lane":lane})
			marker.y = DROP_FROM-(DROP_FROM-DROP_END)*pow(maxf(.0,drip),2.)
			marker.z = lerpf(.745,1.028,clampf(drip,.0,1.))
			if drip>=1.:
				_mark(playable() or absf(basin-(lane-1)*SPACING)<.453+minf(.184,misses*.052))
				_next()


func report() -> Dictionary:
	return {"kind":kind,"count":count,"needed":needed,"misses":misses,"lane":lane,
		"cursor":snappedf(cursor,.001),"can_press":playable(),"target":dt_next,
		"age":elapsed,"drop":drip,"basin":basin,"flying":flying,"done":done}

