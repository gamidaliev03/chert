extends "res://sim/council/act.gd"

# The player is the boss. The same people who have kept the bills roll
# their paper boats up to the dais, ask for the microphone, then reclaim the
# city's three keys. Regulars without a grievance attend, never cast a vote.
const Journal := preload("res://sim/council/journal.gd")
const START := -3.73
const STAMP := 1.39
const SEAT := 2.66
const REACH := 3.55
const REAR := -2.31
const PERMIT := 1.145
const FACES := [1,3,0,2,3,0]
const QUEUE := [1,0,2,1,2,0]
const RIOT := ["Где деньги?","Прямая линия","Трон пошёл!","Ключ от города"]
const ARCS := [Vector2(-2.76,-1.22),Vector2(2.1,1.41),Vector2(.0,-1.68)]
const N := [6,5,3]
var wave := 0
var item := 0
var elapsed := .0
var pause := .0
var breath := .0
var success := 0
var missed := 0
var streak := 0
var best := 0
var body := Vector2(.0,SEAT)
var pace := Vector2.ZERO
var pelvis := .0
var jump := .0
var facing := .0
var rolling := .0
var foot := .0
var caller := ""
var unit: Dictionary = {}
var credit := 0
var lane := 1
var boat := Vector3.ZERO
var side := .0
var column := 0
var lens := .0
var intensity := .0
var answer := .0
var signal_angle := .0
var caution := .0
var key_position := Vector3.ZERO
var key_direction := Vector2.ZERO
var sail := .0
var podium := ""
var permission := .0
var votes: Array[String] = []
var stage_title := ""
var verdict := ""
var perfect := 0
var client := -1
var dwell := .0
var _scored := false
var _queue_seed := 0
var _baseline := {}
var _played := {}
var _spoke := -120.
var _wing := .0
var _lock := .0
var _crossed := false
var _hearing := .0
var _tick := .0
var _displaced := .0


func start(checkpoint: Dictionary) -> void:
	official = Vector3(5.57,.0,-4.13)
	_queue_seed = posmod(int(plan.grievances)+int(plan.prior.photos)+int(plan.prior.roof),3)
	rounds = clampi(int(checkpoint.get("rounds",0)),0,2)
	score = int(checkpoint.get("score",0))
	best = int(checkpoint.get("best",0))
	perfect = int(checkpoint.get("perfect",0))
	good = int(checkpoint.get("good",0))
	errors = int(checkpoint.get("errors",0))
	votes.assign(checkpoint.get("votes",[]))
	_new_wave(rounds)


func restart_point() -> Dictionary:
	return _baseline.duplicate(true)


func _new_wave(which: int) -> void:
	wave = which
	item = 0
	pause = .0
	elapsed = .0
	missed = 0
	success = 0
	streak = 0
	pace = Vector2.ZERO
	pelvis = .0
	jump = .0
	facing = .0
	body = Vector2(.0,SEAT) if wave==0 else Vector2.ZERO
	primary_cd = .0
	secondary_cd = .0
	action = .0
	caution = .0
	airborne_reset()
	_baseline = {"rounds":rounds,"score":score,"best":best,"perfect":perfect,"good":good,
		"errors":errors,"votes":votes.duplicate()}
	stage_title = RIOT[wave]
	emit("wave",Vector3.ZERO,stage_title,float(wave))
	match wave:
		0:
			label = "ПИСЬМА"
			tool = "stamp"
			other = "boost"
			help = "Подведи трон к лодочке. Поставь печать, когда она у ног."
			say("debt","sanya")
		1:
			label = "ГОЛОСА"
			tool = "mic"
			other = "brake"
			help = "Поверни трон к тому, кто говорит. Держи микрофон, пока кольцо не замкнётся."
			say("turn","valentina")
		2:
			label = "КЛЮЧИ"
			tool = "jump"
			other = "boost"
			help = "Окажись под летящим ключом и подпрыгни. Перескочи красную ленту."
			say("throne","smetanin")
		3:
			label = "РЕШЕНИЕ"
			tool = "key"
			other = "boost"
			help = "Отдай ключ слева или сохрани кресло справа. Держи кнопку в круге."
			say("key","valentina")
	_spoke = clock+.19
	if wave<3:
		goal = N[wave]
		_request()
	else:
		goal = 1
		body = Vector2(.0,1.84)
		caller = "valentina"
		ttl = .0
		limit = .0
		podium = ""
		_permission(.0)
	_locate()


func airborne_reset() -> void:
	sail = 1.16
	_lock = .0
	_wing = .0
	_crossed = false
	_displaced = .0
	_tick = .0


func _request() -> void:
	_hearing = .0
	_scored = false
	answer = .0
	dwell = .0
	breath = .0
	intensity = .0
	var seat := (0 if wave==0 else (6 if wave==1 else 11))+item
	client = seat%plan.public.size()
	unit = plan.public[client]
	caller = unit.id
	credit = unit.amount
	if unit.claim and not votes.has(caller):
		votes.append(caller)
	var accel := .893 if hard else (1.413 if easy else 1.)
	match wave:
		0:
			lane = posmod(int(QUEUE[item])+_queue_seed,3)
			limit = (2.293-.096*item)*accel
			_track_letter(.0)
		1:
			column = posmod(int(FACES[item])+_queue_seed,4)
			signal_angle = float(column)*PI*.5
			limit = (2.478-.084*item)*accel
			_track_mic(.0)
		2:
			limit = (5.412-.346*item)*accel
			sail = -4.133
			_crossed = false
			_target_key()
	ttl = limit
	emit("caller",target,unit.sign,1.,caller)


func _short_line() -> void:
	if clock-_spoke<2.72 or _played.has(caller):
		return
	var clip := str(unit.get("voice",""))
	if clip!="" and not _played.has("!"+clip):
		say(clip,caller)
		_spoke = clock
		_played[caller] = true
		_played["!"+clip] = true


func heard(voice: String) -> void:
	_played["!"+voice] = true


func _award(clear: bool) -> void:
	if _scored:
		return
	_scored = true
	streak += 1
	best = maxi(streak,best)
	success += 1
	good += 1
	perfect += int(clear)
	var bonus := 120+25*mini(5,streak)+70*int(clear)
	score += bonus
	emit(["stamp","mic","key"][wave],target,"+%d"%bonus,1.,caller)


func _next() -> void:
	if not _scored:
		errors += 1
		missed += 1
		streak = 0
		upset = .63
		emit("miss",hero,"Не принято")
	if missed>=(3 if wave<2 else 2) and not easy:
		lose("Площадь голосует против")
		return
	item += 1
	if item>=goal:
		var need: int = [4,3,2][wave]
		if easy:
			need = maxi(1,need-1)
		if success<need:
			lose("Мало голосов")
			return
		rounds = wave+1
		pause = 1.46
		emit("passed",hero,"Волна %d из 3"%rounds)
		return
	_request()


func _step_boost(dt: float) -> void:
	_lock = maxf(.0,_lock-dt)
	if secondary and secondary_cd<=.0:
		_lock = .264
		secondary_cd = .956
		emit("boost",hero)


func _travel(dt: float, desired: Vector2, height: float) -> void:
	var speed := 9.47 if _lock>.0 else (5.93 if wave==0 else 4.61)
	if _displaced>.0:
		speed *= .48
	pace = pace.move_toward(desired*speed,dt*(52.74 if _lock>.0 else 23.82))
	body += pace*dt
	body.x = clampf(body.x,-4.61,4.61)
	body.y = clampf(body.y,-2.74,2.86) if wave!=0 else height
	foot += dt*pace.length()*2.09
	rolling = lerpf(rolling,clampf(pace.x*.035,-.23,.23),1.-exp(-dt*8.31))


func _locate() -> void:
	hero = Vector3(body.x,pelvis,body.y)
	cursor = hero+Vector3(.0,1.,.0)
	aim = Vector2(target.x-body.x,target.z-body.y).limit_length(1.)


func _track_letter(dt: float) -> void:
	side = REACH*float(lane-1)
	var amount := clampf(_hearing/(limit*.848),.0,1.)
	var z := lerpf(START,STAMP,amount)
	if _scored:
		breath = minf(1.,breath+dt*3.8)
		z -= 5.11*breath
	var lateral := sin(amount*PI)*sin(_hearing*4.)*.374 if not easy else .0
	boat = Vector3(side+lateral,.093+sin(breath*PI)*1.63,z)
	target = Vector3(side,.04,STAMP)
	caution = amount
	line = "Ставь печать!" if amount>.82 and not _scored else "Перехвати"
	icon = "stamp"


func _desk(dt: float) -> void:
	_track_letter(dt)
	_step_boost(dt)
	var steering := stick.x
	if easy and primary and neutral>.34:
		steering = clampf((side-body.x)*1.37,-1.,1.)
	_travel(dt,Vector2(steering,.0),SEAT)
	if primary_cd<=.0 and (tap or primary and _hearing>limit*.693) and not _scored:
		action = .33
		primary_cd = .678
		emit("cast",hero)
	var reach := 1.275 if easy else .971
	if not _scored and absf(body.x-side)<reach and action>.028 and action<.31 and _hearing>limit*.737:
		_award(absf(body.x-side)<.363 and _hearing<limit*.862)


func _track_mic(_dt: float) -> void:
	var f := _hearing/limit
	lens = signal_angle+.297*sin(f*TAU*1.35)*(1. if hard else .71)
	target = Vector3(sin(lens)*3.11,1.53,-cos(lens)*3.11)
	intensity = 1.-smoothstep(.273,.914,absf(angle_difference(facing,lens)))
	icon = "mic"
	line = "Слушаем!" if intensity>.34 else "Повернись"


func _broadcast(dt: float) -> void:
	_track_mic(dt)
	var directed := stick.length()>.13
	var requested := atan2(stick.x,-stick.y) if directed else facing
	if secondary or (easy and primary and neutral>.28):
		if secondary_cd<=.0 or easy:
			requested = lens
			_wing = minf(.78,_wing+dt)
			if _wing>=.78 and not easy:
				secondary_cd = 1.36
				_wing = .0
	else:
		_wing = .0
	facing = rotate_toward(facing,requested,dt*(4.32 if hard else 5.61))
	if not _scored:
		var ratio := intensity if primary and _hearing>.26 else .0
		answer = clampf(answer+dt*(1.91*ratio-(1.-ratio)*.44),.0,1.)
		dwell += dt*intensity
		if answer>=.999:
			_award(_hearing<limit*.62)
			action = .41
			breath = .0
	else:
		breath = minf(1.,breath+dt*2.3)


func _target_key() -> void:
	var phase := elapsed*(.89+float(item)*.135)
	var point: Vector2 = ARCS[mini(item,2)]
	point += Vector2(cos(phase)*.976,sin(phase*1.7)*.536)*(1. if not easy else .57)
	key_position = Vector3(point.x,3.251+sin(clock*5.33)*.064,point.y)
	target = key_position
	key_direction = point-body
	icon = "key"
	line = "Подпрыгни!" if key_direction.length()<1.41 else "Лови ключ"


func _reach(dt: float) -> void:
	_target_key()
	_step_boost(dt)
	_displaced = maxf(.0,_displaced-dt)
	var steering := stick
	if easy and primary and neutral>.34:
		steering = (key_direction*1.41).limit_length(1.)
	_travel(dt,steering,.0)
	if steering.length()>.11:
		facing = rotate_toward(facing,atan2(steering.x,-steering.y),dt*6.)
	var rise := key_direction.length()<1.17 or absf(body.y-sail)<1.16
	if (tap or primary and rise) and primary_cd<=.0 and pelvis<=.0 and _displaced<=.0 and not _scored:
		primary_cd = .81
		jump = 5.4
		action = .48
		emit("jump",hero)
	if jump>.0 or pelvis>.0:
		jump -= 13.066*dt
		pelvis = maxf(.0,pelvis+jump*dt)
		if pelvis<=.0:
			jump = .0
			emit("land",hero)
	sail += dt*(1.56+.279*item)
	if not _crossed and absf(sail-body.y)<.21:
		_crossed = true
		if pelvis<.3 and not _scored:
			_displaced = .58
			pace = Vector2(.0,3.76)
			upset = .37
			emit("spill",hero,"Лента!")
	if not _scored and key_direction.length()<(1.231 if easy else .926) and pelvis>.564:
		_award(key_direction.length()<.545 and _hearing<3.69)
		breath = .0
	if _scored:
		breath = minf(1.,breath+dt*2.39)
		key_position = target.lerp(hero+Vector3.UP*1.95,breath)


func _permission(dt: float) -> void:
	_step_boost(dt)
	var steering := stick
	_travel(dt,steering,.0)
	if steering.length()>.18:
		facing = rotate_toward(facing,atan2(steering.x,-steering.y),dt*6.75)
	var right := body.x>.0
	target = Vector3(REACH if right else -REACH,.14,REAR)
	var gap := body.distance_to(Vector2(target.x,target.z))
	podium = ("throne" if right else "city") if gap<1.527 else ""
	icon = "key" if podium=="" else podium
	line = "Отдай ключ      Оставь себе"
	if podium!="":
		line = "Трон мой" if right else "Передать городу"
	permission = clampf(permission+dt*(1./PERMIT if podium!="" and primary else -1.83),.0,1.)
	if permission>=.999 and podium!="":
		keep = right
		verdict = Journal.ending(plan,keep)
		score += 1000
		emit("decision",target,Journal.FINALS[verdict][0])
		win(1+int(errors<=3)+int(errors==0 and perfect>=8 and retries==0))


func step(dt: float) -> void:
	if not started:
		return
	elapsed += dt
	if pause>.0:
		pause = maxf(.0,pause-dt)
		if pause<=.0:
			_new_wave(rounds)
		return
	if wave==3:
		_permission(dt)
	else:
		_hearing += dt
		ttl = maxf(.0,limit-_hearing)
		_short_line()
		match wave:
			0: _desk(dt)
			1: _broadcast(dt)
			2: _reach(dt)
		if ttl<=.0 or _scored and breath>=1. and wave>=1:
			_next()
	_locate()


func progress() -> float:
	if wave==3:
		return permission
	return clampf(float(item+int(_scored))/N[wave],.0,1.)


func ready() -> bool:
	if pause>.0:
		return false
	match wave:
		0: return not _scored and absf(body.x-side)<1.21 and caution>.782
		1: return not _scored and intensity>.33
		2: return not _scored and key_direction.length()<1.25 and primary_cd<=.0
	return podium!=""


func result() -> Dictionary:
	var data := super.result()
	data["best"] = best
	data["voted"] = votes.duplicate()
	data["verdict"] = verdict
	return data


func snapshot() -> Dictionary:
	var data := super.snapshot()
	data.merge({"wave":wave,"break":pause,"speaker":caller,"raw":unit.get("sign",""),"item":item,
		"petition":[boat.x,boat.y,boat.z],"sail":sail,"side":side,"mic":column,"dwell":answer,
		"called":votes.duplicate(),"facing":facing,"successes":success,"missed":missed,
		"answer":podium,"grant":permission,"name":verdict})
	return data
