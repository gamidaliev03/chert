extends "res://sim/council/act.gd"

# The roundhouse is driven by a big physical lever. A turn carries inertia,
# so a quick dispatcher can preset the next route before the doors open.
const SERVICES := ["cross","home","throne","bus"]
const HOODS := ["Больница","Дворы","Парад мэра","Маршрут"]
const FIRST := [3,0,1,3,1,0]
const SECOND := [1,3,0,1,0,3]
const THIRD := [0,1,3,0,3,1]
var sequence := []
var turn := .0
var turn_speed := .0
var wish := .0
var at := 0
var pulse := .0
var locked := false
var convoy: Array[Dictionary] = []
var service := {}
var denied := {}
var certain := 0
var index := 0
var size := 6
var stamp := ""
var chosen := 0
var planned := false
var opening := .0
var focus := 0


func start(_checkpoint: Dictionary) -> void:
	goal = size
	label = "МАРШРУТЫ"
	tool = "push"
	other = "brake"
	icon = "bus"
	line = "Вези к своим"
	help = "Поверни мост к такому же знаку и дай ход. Выезд с короной ведёт на твой парад."
	hero = Vector3(-3.981,.006,2.448)
	official = Vector3(3.96,.0,2.62)
	var prior := int(plan.term)
	sequence = [FIRST,SECOND,THIRD][prior%3].duplicate()
	if int(plan.prior.roof)<4 and prior==0:
		sequence = SECOND.duplicate()
	elif int(plan.prior.late)>0 and prior==0:
		sequence = THIRD.duplicate()
	limit = 3.68 if hard else (6.8 if easy else 4.75)
	_recycle()


static func direction(i: int) -> Vector2:
	return Vector2.UP.rotated(float(i)*PI*.5)


static func lane(i: int, far := 1.) -> Vector3:
	var dir := direction(i)
	return Vector3(dir.x,.0,dir.y)*far


func _recycle() -> void:
	at = int(sequence[mini(index,size-1)])
	ttl = limit
	stamp = SERVICES[at]
	locked = false
	planned = false
	opening = .0
	target = lane(at,3.61)
	aim = direction(at)
	_update()


func _update() -> void:
	focus = posmod(roundi(turn*2./PI),4)
	cursor = Vector3(sin(turn),.14,-cos(turn))*2.03
	if not started or ready():
		line = HOODS[focus] if focus==at or focus==2 else "Не тот маршрут"
	else:
		line = HOODS[at]
	icon = stamp


func _depart(valid: bool) -> void:
	chosen = focus
	var public_job := chosen==at and valid
	var celebration := chosen==2 and valid
	var appendage := {"from":stamp,"lane":chosen,"time":clock,"help":public_job,"parade":celebration,"order":index}
	convoy.append(appendage)
	if public_job:
		good += 1
		service[stamp] = int(service.get(stamp,0))+1
	elif celebration:
		greedy += 1
		denied[stamp] = int(denied.get(stamp,0))+1
	if public_job or celebration:
		score += 140+roundi(130.*ttl/limit)
		certain += int(ttl>limit*.62)
		emit("private" if celebration else "home",cursor,"Парад!" if celebration else "В рейс!")
		if public_job and stamp=="bus" and service.bus==1:
			say("stop","valentina")
	else:
		errors += 1
		upset = .57
		emit("miss",cursor,"Не по пути")
	locked = true
	action = .55
	primary_cd = .94
	pulse = 1.26


func step(dt: float) -> void:
	if not started:
		return
	if stick.length()>.18:
		wish = float(posmod(roundi(atan2(stick.x,-stick.y)*2./PI),4))*PI*.5
		planned = true
	elif primary and not planned and (easy or retries>0):
		wish = float(at)*PI*.5
	var delta := angle_difference(turn,wish)
	turn_speed += (delta*88.-turn_speed*(27. if secondary else 16.83))*dt
	turn_speed = clampf(turn_speed,-5.41,5.41)
	turn = wrapf(turn+dt*turn_speed,-PI,PI)
	_update()
	if locked:
		pulse = maxf(.0,pulse-dt)
		if pulse<=.0:
			index += 1
			if index>=size:
				keep = greedy>good
				if good+greedy >= (3 if easy else 4):
					win(1+int(errors<=1)+int(errors==0 and certain>=4))
				else:
					lose("В Броде пробка")
				return
			_recycle()
		return
	opening = minf(1.,opening+1.89*dt)
	ttl = maxf(.0,ttl-dt)
	if ttl<=.0:
		_depart(false)
	elif primary and ready() and (tap or planned or easy or retries>0):
		_depart(true)


func ready() -> bool:
	return started and opening>=.97 and not locked and primary_cd<=.0 and absf(angle_difference(turn,focus*PI*.5))<.163 and absf(turn_speed)<1.7


func result() -> Dictionary:
	var result_data := super.result()
	result_data.service = service.duplicate()
	result_data.denied = denied.duplicate()
	return result_data


func progress() -> float:
	return float(convoy.size())/float(size)


func snapshot() -> Dictionary:
	var data := super.snapshot()
	data.merge({"turn":turn,"vehicle":stamp,"towards":at,"facing":focus,"delivered":convoy.size(),
		"served":service.duplicate(),"denied":denied.duplicate(),"sequence":sequence.duplicate()})
	return data
