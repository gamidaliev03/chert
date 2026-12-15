extends "res://sim/council/act.gd"

# A cart moves on two overhead rails, the load moves on a loose cable. The
# ground ring is the predicted landing point, not the position of the cart.
const BAYS := 5
const STEP := 2.721
const LOAD_HEIGHT := 3.98
const SEAT_HEIGHT := 1.42
const CABLE := 2.26
const GRAVITY := 12.6
const DANGER := .097
var rail := Vector2(.19,1.21)
var cart := Vector2.ZERO
var lag := Vector2.ZERO
var sway := Vector2.ZERO
var loose := Vector2.ZERO
var drift := Vector2.ZERO
var falling := false
var down := .0
var gap := .0
var bins := {}
var spot := -1
var supply := 0
var perfect := 0
var anchor := Vector3.ZERO
var wind := Vector2.ZERO
var thumb := .0
var next := 0
var keyed := false
var grace := .0
var misses := 0


func start(_checkpoint: Dictionary) -> void:
	goal = BAYS
	label = "КРЫШИ"
	tool = "drop"
	other = "brake"
	icon = "home"
	help = "Веди груз за тенью. Отпусти над домом или навесом. Тормоз гасит качку."
	line = "Мята домам, золото заму"
	hero = Vector3(-5.802,.0,3.872)
	official = Vector3(5.82,.03,3.85)
	_project()


static func roof(slot: int) -> Vector3:
	return Vector3(float(slot%BAYS-2)*STEP,SEAT_HEIGHT,-1.8 if slot<BAYS else 1.77)


func current_roof(default_to_city := true) -> int:
	var closest := INF
	var choice := -1
	for j in BAYS*2:
		if bins.has(j) or default_to_city and j>=BAYS:
			continue
		var d := roof(j).distance_to(cursor)
		if d<closest:
			closest = d
			choice = j
	return choice


func _project() -> void:
	var height := LOAD_HEIGHT+minf(.25,lag.length_squared()/(2.*CABLE))
	var p := loose if falling else rail+lag
	cursor = Vector3(p.x,height if not falling else down,p.y)
	anchor = Vector3(rail.x,LOAD_HEIGHT+CABLE,rail.y)
	var remaining := sqrt(2.*maxf(.0,height-SEAT_HEIGHT)/GRAVITY)
	var land := p+(cart+sway)*remaining*.67 if not falling else p+drift*(remaining-gap)
	target = Vector3(land.x,SEAT_HEIGHT+.052,land.y)
	var best := -1
	var dist := INF
	for j in BAYS*2:
		if bins.has(j):
			continue
		var d := (target-roof(j)).length()
		if d<dist:
			dist = d
			best = j
	spot = best if dist<(.76 if hard else (1.24 if easy else .956)) else -1
	next = current_roof(not keyed)
	if next>=0:
		var v := roof(next)-cursor
		aim = Vector2(v.x,v.z).limit_length(1.)


func step(dt: float) -> void:
	if not started:
		return
	grace = maxf(.0,grace-dt)
	if stick.length()>.17:
		keyed = true
	var steering := stick
	var steady := secondary
	if (not keyed or easy and neutral>.94) and primary and not falling and next>=0:
		var goal_p := roof(next)
		var bias := Vector2(goal_p.x,goal_p.z)-rail
		if bias.length()<.56:
			steady = true
		steering = (bias*1.254).limit_length(1.)
	if not falling:
		var prior := cart
		cart = cart.move_toward(steering*(2.14 if steady else 4.92),dt*(13.33 if steady else 8.7))
		rail = (rail+cart*dt).clamp(Vector2(-6.17,-2.61),Vector2(6.17,2.55))
		wind = Vector2(cos(clock*1.851),sin(clock*2.066))*(1.64 if hard else 1.11)
		sway += dt*(wind-lag*(16.41 if steady else 8.31))
		sway -= (cart-prior)*.57
		sway *= exp(-dt*(8.94 if steady else (3.4 if easy else 1.86)))
		lag = (lag+sway*dt).limit_length(1.23)
		if steady:
			lag = lag.lerp(Vector2.ZERO,1.-exp(-dt*4.96))
		_project()
		var relax := easy or not keyed or misses>=2
		# The trolley starts over Smetanin's awnings. A first long press is
		# guidance to the homes and cannot divert the first roof by accident.
		var allowed := spot>=0 and (keyed or spot<BAYS)
		if relax and allowed:
			thumb += dt
		else:
			thumb = .0
		if primary_cd<=.0 and grace<=.0 and ((tap and (keyed or allowed)) or primary and allowed and (thumb>.27 or not relax)):
			falling = true
			loose = rail+lag
			drift = (cart+sway)*.67
			down = cursor.y
			gap = .0
			action = .45
			thumb = .0
			emit("cast",cursor)
	else:
		cart = cart.move_toward(Vector2.ZERO,12.*dt)
		gap += dt
		loose += drift*dt
		down -= GRAVITY*(gap-dt*.5)*dt
		cursor = Vector3(loose.x,down,loose.y)
		if down<=SEAT_HEIGHT:
			_land()
	if age>9. and age<=9.+dt:
		say("crane","hero")
	if spot>=0:
		var display := "Для жителей" if spot<BAYS else "Навес Сметанина"
		line = display if not falling else "Принимают груз"
		icon = "home" if spot<BAYS else "throne"
	else:
		icon = "drop"
		line = "Веди за тенью"


func _land() -> void:
	var ok := -1
	var error := INF
	for i in BAYS*2:
		if bins.has(i):
			continue
		var where := roof(i)
		var distance := loose.distance_to(Vector2(where.x,where.z))
		if distance<error:
			error = distance
			ok = i
	falling = false
	lag *= .38
	sway *= .12
	grace = .634
	if error>(.76 if hard else (1.24 if easy else .956)):
		errors += 1
		misses += 1
		upset = .62
		emit("miss",cursor,"Перехватили!")
		if errors>=(9 if easy else 5):
			lose("Крыша поехала")
		return
	misses = 0
	bins[ok] = clock
	supply += 1
	if ok<BAYS:
		good += 1
	else:
		greedy += 1
	var clean := error<.437
	perfect += int(clean)
	score += (240 if clean else 141)
	emit("home" if ok<BAYS else "private",roof(ok),"+240" if clean else "+141")
	if supply==BAYS:
		keep = greedy>good
		win(1+int(errors<=2)+int(perfect>=3 and errors==0))


func ready() -> bool:
	return not falling and spot>=0 and grace<=.0


func snapshot() -> Dictionary:
	var data := super.snapshot()
	data.merge({"spot":spot,"slots":bins.keys(),"falling":falling,"precision":perfect,
		"rail":[rail.x,rail.y],"sway":[lag.x,lag.y],"supply":supply})
	return data
