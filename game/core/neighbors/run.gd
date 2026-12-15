extends RefCounted

const Plan := preload("res://core/neighbors/plan.gd")
const Household := preload("res://core/neighbors/household.gd")
const Hours := preload("res://core/neighbors/hours.gd")
const Favor := preload("res://core/neighbors/favor.gd")
const Carry := preload("res://core/neighbors/carry.gd")
const STEP := 1./105.
const ACTION_RADIUS := 1.668
const HOLD := .618
const ICON := {
	"knock":"hand","empty":"moon","pick":"note","enter":"door","up":"up",
	"down":"down","exit":"exit","jar":"jar","post":"letter","disc":"disc",
	"leak":"drop","cat":"paw","feed":"paw","mail":"letter","deliver":"jar",
	"tv":"tv","return":"tv","repay":"cash","peace":"heart","credit":"cash",
	"angry":"bang","practice":"star","done":"heart","busy":"hand",
	"pocket":"cash","cancel":"cross","leave":"door","rest":"moon"
}
const LABEL := {
	"knock":"Стучать","empty":"Позвать","pick":"Отмычка","enter":"Войти",
	"up":"Выше","down":"Ниже","exit":"На улицу","jar":"Взять банку",
	"cat":"Взять миску","leak":"Ловить капли","disc":"В такт","post":"Взять письма",
	"feed":"Позвать Рыжего","mail":"По ящикам","deliver":"Передать","tv":"Поднять",
	"return":"Вернуть","angry":"Шуметь","cancel":"Отложить","leave":"В подъезд",
	"practice":"Ещё раз","done":"Помог","rest":"Никого","busy":"Руки заняты"
}

var home: Household
var floors := 1
var level := 0
var place: Dictionary = {}
var state := "walk"
var feet := Vector2(.0,3.31)
var velocity := Vector2.ZERO
var position := Vector3(.0,.0,3.31)
var facing := Vector2.UP
var animation := "idle"
var elapsed := .0
var age := .0
var gait := .0
var shared_minutes := 0
var darkness := .0
var noise := .0
var peak_noise := .0
var saw: Array[String] = []
var case_flat := -1
var tv_ever := false
var tv_marked := false
var caught := false
var wave := .0
var return_in := INF
var returned := -1
var disturbance := 0
var flat := -1
var current := -1
var target := -1
var swing := PackedFloat32Array()
var asked := PackedByteArray()
var opened := PackedByteArray()
var warned := {}
var helped := {}
var favors: Array[Dictionary] = []
var opened_rooms := {}
var events: Array[Dictionary] = []
var hold := .0
var knock_num := 0
var callers := {}
var passed := 0
var saved := 0
var points := 0
var clean_hits := 0
var combo := 0
var failures := 0
var done := false
var earned_exit := false
var rising := false
var from_level := 0
var to_level := 0
var flight := .0
var cargo: Carry
var favor: Favor
var pick := false
var busy_hands := false
var route: Array[Vector2] = []
var auto_action := {}
var _alternate := {}
var _noise_clock := .0
var _stage := 0
var _thunder := false
var _hold_lock := false
var _approach := .0
var _rest := .0
var _last_foot := 0
var _start_pos := Vector2.ZERO
var _goal_pos := Vector2.ZERO
var _fix := .0
var _buffer := .0
var _last_compass := Vector2.ZERO
var _return_home := false
var _final := {}


func _init(house: Household) -> void:
	home = house
	place = home.catalog
	floors = int(place.floors)
	pick = bool(place.get("pick",false))
	busy_hands = bool(place.get("busy_hands",false))
	swing.resize(floors*2)
	opened.resize(floors*2)
	asked.resize(floors*2)
	darkness = Hours.night(home.minutes)
	event("visit")


func event(kind: String, fields: Dictionary = {}) -> void:
	fields.kind = kind
	events.append(fields)


func drain() -> Array[Dictionary]:
	var copy := events
	events = []
	return copy


func voice(line: String, index: int) -> void:
	if index>=0 and not home.data(index).woman and line in ["quiet","who","again","thanks"]:
		line += "_m"
	event("voice",{"line":line,"flat":index})


func tell(words: String, icon := "star", warning := false) -> void:
	event("tip",{"text":words,"icon":icon,"warning":warning})


func _phase(next: String) -> void:
	state = next
	age = .0
	_stage = 0
	hold = .0
	_alternate.clear()
	velocity = Vector2.ZERO


func _here(flat_index: int) -> bool:
	return flat_index>=0 and flat_index/2==level


func valid() -> bool:
	if state=="steps":
		return position.is_finite() and position.y>=-.001 and position.y<=(floors-1)*Plan.STORY+.001
	return Plan.valid(feet,_free(-1),_free(1),true)


func _free(hand: int) -> bool:
	return swing[level*2+int(hand==1)]>.977


func room() -> int:
	if absf(feet.x)<=Plan.DOOR:
		return -1
	return level*2+int(feet.x>.0)


func flat_at(hand: int) -> int:
	return level*2+int(hand>0)


func door(index: int) -> Vector2:
	return Plan.mirror(Plan.DOORWAY,Plan.side(index))


func heavy() -> bool:
	return cargo!=null and cargo.kind=="tv"


func carrying() -> String:
	return cargo.kind if cargo else ""


func now() -> int:
	return home.minutes+shared_minutes


func _intent(type: String, dest: Vector2, index := -1, text := "") -> Dictionary:
	return {"kind":type,"at":dest,"flat":index,"icon":ICON.get(type,"hand"),
		"text":text if not text.is_empty() else LABEL.get(type,""),
		"d":feet.distance_to(dest)}


func _door_action(index: int) -> Dictionary:
	var face := home.data(index)
	var which := "knock"
	if cargo and cargo.kind=="jar" and index==cargo.goal:
		which = "deliver"
	elif swing[index]>.977:
		which = "enter"
	elif face.away:
		var eligible := pick and not busy_hands and case_flat in [-1,index]
		which = "pick" if eligible and not home.receiver(index).is_empty() else "empty"
	return _intent(which,door(index),index)


func spots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if state!="walk":
		return list
	var inside := room()
	if inside>=0:
		var hand := Plan.side(inside)
		var face := home.data(inside)
		if cargo:
			if heavy() and cargo.origin==inside:
				list.append(_intent("return",Plan.mirror(Plan.TV,hand),inside))
			elif cargo.kind=="cat":
				list.append(_intent("feed",Plan.mirror(Plan.MAT,hand),inside))
		elif inside==case_flat and face.away and not home.receiver(inside).is_empty():
			list.append(_intent("tv",Plan.mirror(Plan.TV,hand),inside))
		elif not face.away:
			var task: String = face.task
			if busy_hands and task in ["jar","post","cat"]:
				task = "busy"
			list.append(_intent(task,Plan.mirror(Plan.LEDGE,hand),inside,
				"Ещё раз" if helped.has(inside) else ""))
		list.append(_intent("leave",door(inside),inside))
		return list
	if not cargo:
		for i in [level*2,level*2+1]:
			list.append(_door_action(i))
	elif cargo.kind=="post":
		list.append(_intent("mail",Plan.MAIL,cargo.origin))
	elif cargo.kind=="jar" and _here(cargo.goal):
		list.append(_door_action(cargo.goal))
	elif cargo.kind=="cat":
		list.append(_intent("feed",cargo.cat,cargo.origin))
		list.append(_intent("enter",door(cargo.origin),cargo.origin))
	elif heavy() and _here(cargo.origin):
		list.append(_intent("enter",door(cargo.origin),cargo.origin))
	var free_steps := not cargo or cargo.kind in ["jar","tv"]
	if free_steps and level+1<floors and (not cargo or heavy() or level<cargo.goal/2):
		list.append(_intent("up",Vector2(-Plan.LANE,.476)))
	if free_steps and level>0 and (not cargo or heavy() or level>cargo.goal/2):
		list.append(_intent("down",Vector2(Plan.LANE,.476)))
	if level==0:
		list.append(_intent("exit",Plan.EXIT))
	return list


func primary() -> Dictionary:
	if state=="favor" and favor:
		return _intent(favor.kind,feet,flat,
			"Бросить" if favor.kind=="post" else ("Подвинуть" if favor.kind=="leak" else "В такт"))
	if state!="walk":
		return {}
	var best: Dictionary = {}
	var rank := INF
	for place_: Dictionary in spots():
		var distance: float = place_.d
		var bias := .0
		match str(place_.kind):
			"exit":
				if distance>1.021 or feet.y<3.858:
					continue
			"up","down":
				if distance>1.386 or feet.y>1.554:
					continue
				bias = -.12
			"leave","enter":
				if distance>1.68:
					continue
				bias = .16
			"mail":
				if distance>2.54:
					continue
			"deliver":
				if distance>1.85:
					continue
				bias = -.16
			"feed":
				if not cargo.following:
					distance = minf(distance,1.27)
				elif distance>2.3:
					continue
			_:
				if distance>ACTION_RADIUS:
					continue
		if distance+bias<rank:
			best = place_
			rank = distance+bias
	return best


func secondary() -> Dictionary:
	if state=="favor":
		return _intent("cancel",feet)
	if state!="walk":
		return {}
	if cargo:
		if cargo.kind in ["jar","post"] and home.can_charge(cargo.origin):
			var amount := 450 if cargo.kind=="jar" else 520
			return _intent("pocket",feet,cargo.origin,"Забрать +%d ₽  •  долг %d ₽"%[int(amount*.63),amount])
		if not heavy():
			return _intent("cancel",feet,cargo.origin)
		return {}
	var index := room()
	if index<0:
		var p := primary()
		if p.is_empty() or int(p.flat)<0:
			return {}
		index = int(p.flat)
		if swing[index]<.92:
			return _intent("angry",door(index),index)
	if home.data(index).away:
		return {}
	var due := home.debt(index)
	if due>0:
		return _intent("repay",feet,index,"Вернуть %d ₽"%mini(due,home.available()) if home.available()>0 else "Долг %d ₽"%due)
	if home.noise(index)>0:
		return _intent("peace",feet,index,"Конфеты  −%d ₽"%Household.PEACE)
	if home.can_borrow(index):
		return _intent("credit",feet,index,"В долг  +%d ₽"%Household.CREDIT)
	if room()<0:
		return _intent("angry",door(index),index)
	return {}


func press() -> void:
	if done:
		return
	if state=="steps":
		if age>.351 and flight<.897:
			rising = not rising
			var saved_level := from_level
			from_level = to_level
			to_level = saved_level
			flight = 1.-flight
			age = .0
		return
	if state=="favor" and favor:
		favor.press()
		_serial_events()
		return
	if state!="walk" or not auto_action.is_empty():
		return
	var action := primary()
	if action.is_empty():
		if cargo and cargo.kind=="cat":
			cargo.call_cat()
			event("bowl")
		else:
			event("point")
		return
	_fire(action)


func release() -> void:
	hold = .0
	_alternate = {}
	_hold_lock = false


func _hold(dt: float, held: bool) -> void:
	if not held:
		release()
		return
	if _hold_lock:
		return
	if hold<=.0:
		_alternate = secondary()
		if _alternate.is_empty():
			_hold_lock = true
			return
		event("arming")
	hold = minf(1.,hold+dt/HOLD)
	if hold>=1.:
		var next := secondary()
		if next.get("kind","")==_alternate.get("kind","") and next.get("flat",-2)==_alternate.get("flat",-1):
			_fire(_alternate)
		hold = .0
		_hold_lock = true
		_alternate = {}


func _fire(action: Dictionary) -> void:
	var index := int(action.flat)
	var hand := Plan.side(index)
	match str(action.kind):
		"knock","empty","angry","deliver","pick":
			# Align with the handle in open space. Door geometry never
			# intersects a player approaching from a corner.
			if feet.distance_to(door(index))>1.866 or room()>=0:
				return
			flat = index
			_thunder = action.kind=="angry"
			if _thunder and opened[index]:
				opened[index] = 0
				_start_pos = feet
				event("hinge",{"flat":index})
			_start_pos = feet
			_goal_pos = Vector2(2.073*hand,Plan.Z)
			_approach = maxf(.512 if _thunder else .124,feet.distance_to(_goal_pos)/3.82)
			_phase("pick_ready" if action.kind=="pick" else "knock")
			animation = "walk"
		"up","down":
			_stairs(action.kind=="up")
		"exit":
			earned_exit = heavy()
			done = true
			event("exit")
		"enter","leave":
			if swing[index]>.977:
				route.clear()
				route.append(Vector2(hand*(3.67 if action.kind=="leave" else 1.973),Plan.Z))
				route.append(Vector2(hand*(1.566 if action.kind=="leave" else 3.842),Plan.Z))
				_rest = .0
		"tv":
			if index==case_flat and home.data(index).away and not busy_hands and not cargo:
				flat = index
				_start_pos = feet
				_goal_pos = Vector2(7.11*hand,Plan.TV.y)
				_phase("lift")
				animation = "lift"
				event("lift")
		"return":
			if heavy() and cargo.origin==index:
				cargo = null
				animation = "idle"
				event("restored")
				tell("Вернул телевизор","tv")
		"feed":
			if cargo and cargo.kind=="cat":
				cargo.call_cat()
				event("bowl")
		"jar","cat","post","disc","leak","mail":
			flat = index
			_start_pos = feet
			_goal_pos = Vector2(.0,2.143) if action.kind=="mail" else Vector2(6.29*hand,1.419)
			if action.kind=="leak":
				_goal_pos = Plan.mirror(Plan.DROP,hand)
			_approach = maxf(.154,feet.distance_to(_goal_pos)/3.81)
			_phase("receive")
			animation = "walk"
			_return_home = action.kind=="mail"
		"pocket":
			var amount := home.take(index,false,_witnesses(index))
			if amount>0:
				cargo = null
				points = maxi(0,points-240)
				tell("Забрал %d ₽ • хозяин запомнил"%amount,"cash",true)
				voice("thief" if home.data(index).woman else "rattle",index)
				_sound(.445)
				event("alarm")
		"cancel":
			if favor:
				favor = null
			cargo = null
			animation = "idle"
			_phase("walk")
			event("cancel")
		"peace","repay","credit":
			var change := 0
			if action.kind=="repay":
				change = -home.repay(index)
			elif action.kind=="credit":
				change = home.take(index,true,_witnesses(index))
			else:
				change = -home.settle(index)
			if change==0:
				tell("Не хватает денег","cash",true)
				event("miss")
			else:
				tell(("%+d ₽"%change)+("  •  в долг" if change>0 else "  •  спасибо"),"cash")
				voice(("credit" if change>0 else "clear") if home.data(index).woman else "thanks",index)
				event("cash")
		"busy":
			tell("Сначала освободи руки","hand")


func _witnesses(owner: int) -> Array:
	var result := []
	for i in [level*2,level*2+1]:
		if i!=owner and swing[i]>.783 and not home.data(i).away:
			result.append(home.data(i).id)
	return result


func _sound(amount: float) -> void:
	noise = clampf(noise+amount,.0,1.)
	peak_noise = maxf(peak_noise,noise)


func _stairs(up: bool) -> void:
	if state!="walk" or room()>=0:
		return
	if (up and level>=floors-1) or (not up and level<=0):
		return
	if cargo and (cargo.kind not in ["tv","jar"] or (not heavy() and level==cargo.goal/2)):
		return
	rising = up
	from_level = level
	to_level = level+(1 if rising else -1)
	_start_pos = feet
	_goal_pos = Vector2(-Plan.LANE if up else Plan.LANE,.62)
	_approach = maxf(.095,_start_pos.distance_to(_goal_pos)/3.77)
	flight = .0
	route.clear()
	auto_action = {}
	_phase("approach")
	animation = "walk"


func _on_steps(dt: float, fast: bool) -> void:
	var speed := (cargo.speed(fast) if cargo else (5.38 if fast else 4.361))
	var prev := position
	flight = minf(1.,flight+dt*speed/Plan.LENGTH)
	var path := flight if rising else 1.-flight
	position = Plan.stair(path,mini(from_level,to_level))
	var direction := Plan.stair(minf(1.,path+.017),0)-Plan.stair(maxf(.0,path-.017),0)
	facing = Vector2(direction.x,direction.z).normalized()*(1 if rising else -1)
	velocity = facing*speed
	feet = Vector2(position.x,position.z)
	level = to_level if flight>=.5 else from_level
	animation = "stairs"
	_stride(prev.distance_to(position),fast)
	if flight>=1.:
		velocity = Vector2.ZERO
		position = Plan.world(feet,level)
		_approach = .67
		current = -1
		_phase("walk")
		event("level",{"level":level})


func _stride(distance: float,fast: bool) -> void:
	gait += distance/(.52 if heavy() else .649)
	if int(gait)>_last_foot:
		_last_foot = int(gait)
		event("foot",{"heavy":heavy(),"stairs":state=="steps"})
		_sound((.087 if fast else .047) if heavy() else (.039 if fast else .0071))



func _approach_point() -> bool:
	var t := clampf(age/maxf(.001,_approach),.0,1.)
	var old := feet
	feet = _start_pos.lerp(_goal_pos,smoothstep(.0,1.,t))
	if old.distance_squared_to(feet)>.0000001:
		facing = old.direction_to(feet)
		_stride(old.distance_to(feet),false)
	return t>=1.


func _tap_door() -> void:
	if not _approach_point():
		return
	var t := age-_approach
	var face := home.data(flat)
	facing = Vector2.RIGHT*Plan.side(flat)
	if state=="pick_ready":
		_begin_favor("pick")
		return
	animation = "knock"
	var arriving := cargo and cargo.kind=="jar" and cargo.goal==flat
	if _stage==0:
		_stage = 1
		knock_num += 1
		if not face.get("away",false) and not arriving:
			callers.get_or_add(str(face.id),str(face.name))
		if _thunder:
			disturbance += 1
		asked[flat] = 1
		if not arriving:
			home.knock(flat,_thunder,_witnesses(flat))
		event("bang" if _thunder else "tap",{"flat":flat})
		_sound(.477 if _thunder else .113)
	if _stage==1 and t>.211:
		_stage = 2
		event("bang" if _thunder else "tap",{"flat":flat})
	if _stage==2 and t>.458:
		_stage = 3
		if _thunder:
			event("bang",{"flat":flat})
			_sound(.157)
		if face.away:
			event("quiet")
		else:
			var reply := "quiet" if _thunder or home.noise(flat)>0 or face.asleep else ("again" if home.visits(flat)>1 else "who")
			if not arriving:
				voice(reply,flat)
	if _stage==3 and t>(.925 if face.asleep else .74):
		_stage = 4
		if not face.away:
			_open(flat)
		elif not arriving:
			if home.receiver(flat).is_empty():
				tell("Пустая тумба","tv")
			elif busy_hands:
				tell("Руки заняты","hand")
			elif case_flat>=0:
				tell("Одна мелодия за визит","note")
			else:
				tell("Никого • нужна Отмычка","note")
	if _stage==4 and t>(1.634 if face.asleep else 1.378):
		_stage = 5
		if arriving:
			var sender := cargo.origin
			if not face.away:
				voice("thanks" if face.woman else "lift",flat)
			_complete(sender,not face.away)
		elif not face.away:
			if home.debt(flat)>0:
				if not face.woman:
					voice("money",flat)
				tell("Долг %d ₽"%home.debt(flat),"cash",true)
			elif home.noise(flat)>0:
				tell("Соседи недовольны","bang",true)
			else:
				voice(face.task,flat)
		animation = "idle"
		_phase("walk")


func _open(index: int) -> void:
	opened[index] = 1
	current = index
	opened_rooms[index] = true
	event("hinge",{"flat":index})


func _receive() -> void:
	if not _approach_point():
		return
	facing = Vector2.UP
	animation = "receive"
	if age<_approach+.372:
		return
	var kind := "post" if _return_home else str(home.data(flat).task)
	if kind in ["leak","disc"] or _return_home:
		if _return_home:
			cargo = null
		_begin_favor(kind)
		return
	var to := -1
	if kind=="jar":
		to = flat^1
		if floors>1 and ((flat/2)%2==1 or (flat>2 and flat/2+1<floors)):
			var next := level+1 if level<floors-1 else level-1
			to = next*2+int(Plan.side(flat)<0)
	cargo = Carry.new(kind,flat,to)
	target = to
	event("take",{"item":kind})
	animation = "carry"
	_phase("walk")


func _begin_favor(kind: String) -> void:
	_phase("favor")
	favor = Favor.new(kind,int(home.data(flat).seed),Plan.side(flat))
	animation = "play"
	event("favor",{"mode":kind,"flat":flat})


func _serial_events() -> void:
	for ev: Dictionary in favor.events:
		events.append(ev)
		if ev.kind=="hit":
			points += 35
			clean_hits += 1
			combo += 1
			_sound(.035 if favor.kind!="disc" else .059)
		if ev.kind=="miss":
			failures += 1
			combo = 0
			_sound(.182 if favor.kind=="pick" else .064)
	favor.events.clear()


func _advance_favor(dt: float,axis: float) -> void:
	favor.tick(dt,axis)
	if favor.kind=="leak":
		feet = Vector2(Plan.DROP.x*favor.hand+favor.basin,Plan.DROP.y)
		velocity.x = favor.vx
		facing = Vector2.UP
	elif favor.kind=="disc":
		feet = Vector2(Plan.DISK.x*favor.hand,1.419)
		facing = Vector2.UP
	_serial_events()
	if favor.done:
		if favor.kind=="pick":
			if home.data(flat).away:
				case_flat = flat
				_open(flat)
				if home.data(flat).return_in>0:
					return_in = maxf(elapsed+.5,(shared_minutes+float(home.data(flat).return_in))*4.)
				event("tuned")
			else:
				tell("Хозяин вернулся","hand",true)
		else:
			_complete(flat)
		animation = "idle"
		favor = null
		_phase("walk")


func _complete(index: int,quiet := false) -> void:
	var tip := home.resolve(index)
	if not quiet and _here(index):
		voice("thanks",index)
	if not helped.has(index):
		var face := home.data(index)
		favors.append({"id":home.location(index),"flat":index+1,"kind":face.task,
			"owner":face.id,"name":face.name,"amount":tip})
		passed += 1
		points += 285+mini(combo,9)*24
	helped[index] = true
	if cargo and cargo.kind=="cat":
		saved += 1
	cargo = null
	target = -1
	if tip>0:
		tell("+%d ₽"%tip,"cash")
	else:
		tell("Уже помог сегодня","heart")
	event("clear",{"flat":index,"amount":tip})


func _lift() -> void:
	var old := feet
	feet = _start_pos.lerp(_goal_pos,smoothstep(.0,.38,age))
	_stride(old.distance_to(feet),false)
	facing = Vector2.RIGHT*Plan.side(flat)
	if age>.645 and not cargo:
		if not home.data(flat).away:
			_phase("walk")
			return
		cargo = Carry.new("tv",flat,0,home.receiver(flat))
		tv_ever = true
		event("weight")
		_sound(.216)
	if age>1.113:
		facing = Vector2.LEFT*Plan.side(flat)
		animation = "carry"
		_phase("walk")


func _patrol(dt: float) -> void:
	if case_flat<0:
		return
	var face := home.data(case_flat)
	if not face.real and face.away and noise>.773 and return_in>elapsed+4.7:
		return_in = elapsed+4.7
	var countdown := return_in-elapsed
	if countdown<5. and countdown>0. and not tv_marked:
		tv_marked = true
		event("steps")
		tell("Шаги за дверью","ear",true)
	if elapsed>=return_in and face.away and not face.real:
		face.away = false
		returned = case_flat
		if _here(case_flat) and state!="steps" and room() in [-1,case_flat]:
			_mark(case_flat)
			event("surprise",{"flat":case_flat})
			voice("thief" if face.woman else "rattle",case_flat)
	if returned==case_flat and _here(case_flat) and state!="steps" and (room()==case_flat or (heavy() and room()<0)):
		_mark(case_flat)
	if not heavy() or state not in ["walk","approach"]:
		return
	var adjacent := room()<0
	var alert := .845-.312*darkness
	for i in [level*2,level*2+1]:
		if i==case_flat or home.data(i).away:
			continue
		var door_open := swing[i]>.754
		if not door_open and noise>alert and not warned.has(i):
			warned[i] = elapsed+.512
			event("steps")
		if warned.has(i) and elapsed>=warned[i] and not opened[i]:
			_open(i)
			voice("quiet",i)
		if adjacent and door_open and feet.distance_to(door(i))<3.76:
			_mark(i)


func _mark(index: int) -> void:
	var id: String = home.data(index).id
	if id in saw:
		return
	saw.append(id)
	caught = true
	event("alarm")
	tell("Заметили • %s"%home.data(index).name,"eye",true)


func _living() -> void:
	for i in home.door_set.size():
		var face := home.data(i)
		if face.real or not face.special.is_empty() or i==case_flat:
			continue
		var next := Hours.status(home.seed_id,i,now())
		if opened[i]==0 and flat!=i:
			face.away = next.away
		face.asleep = next.asleep
		face.return_in = next.return_in


func _walk(dt: float,axes: Vector2,fast: bool) -> void:
	var motion := axes
	if motion.length_squared()>.025:
		route.clear()
		auto_action = {}
		_rest = .0
		_last_compass = motion
	elif not route.is_empty():
		var next := route[0]
		if feet.distance_to(next)<.073:
			route.pop_front()
			if route.is_empty() and not auto_action.is_empty():
				var desired := auto_action
				auto_action = {}
				_fire(desired)
				return
			if not route.is_empty():
				next = route[0]
		motion = feet.direction_to(next)*minf(1.,feet.distance_to(next)*5.)
	var speed := cargo.speed(fast) if cargo else (5.11 if fast else 3.19)
	if cargo and cargo.stumble>.0:
		speed *= .367
	var response := 10.3 if heavy() else 27.
	velocity = velocity.move_toward(motion*speed,dt*response)
	var previous := feet
	var gate_left := _free(-1)
	var gate_right := _free(1)
	feet = Plan.walk(feet,velocity*dt,gate_left,gate_right,true,heavy())
	var d := previous.distance_to(feet)
	if d>.00001:
		facing = previous.direction_to(feet)
		_stride(d,fast)
		animation = "walk"
		_rest = .0
	else:
		velocity = velocity.move_toward(Vector2.ZERO,dt*35.)
		_rest += dt
		animation = "carry" if cargo else "idle"
		if _rest>.32 and not route.is_empty():
			route.clear()
			auto_action = {}
	if motion.y>=-.39:
		_fix = .0
	if velocity.y<-.764 and feet.y<.593 and _fix<=.0 and absf(absf(feet.x)-Plan.LANE)<.665:
		_stairs(feet.x<.0)


func _one(dt: float,motion: Vector2,fast: bool,alt: bool) -> void:
	elapsed += dt
	age += dt
	var step_minutes := mini(45,floori(elapsed/4.))
	if shared_minutes!=step_minutes:
		shared_minutes = step_minutes
		_living()
		darkness = Hours.night(now())
	noise = maxf(.0,noise-dt*(.112 if velocity.length_squared()<.021 else .073))
	_hold(dt,alt)
	for i in swing.size():
		swing[i] = move_toward(swing[i],float(opened[i]),dt*2.08)
	match state:
		"walk":
			_walk(dt,motion,fast)
		"approach":
			if _approach_point():
				_phase("steps")
				_fix = 1.
				event("stairs")
		"steps":
			_on_steps(dt,fast)
		"knock","pick_ready":
			_tap_door()
		"receive":
			_receive()
		"favor":
			_advance_favor(dt,motion.x)
		"lift":
			_lift()
	if state!="steps":
		position = Plan.world(feet,level)
	if cargo:
		var changed := cargo.tick(dt,feet,velocity,fast,state=="steps")
		if not changed.is_empty():
			event(changed)
			if changed=="stumble":
				_sound(.437)
				failures += 1
		if cargo.arrived:
			_complete(cargo.origin)
	_patrol(dt)


func tick(dt: float,motion: Vector2,fast := false,alt := false) -> void:
	var left := clampf(dt,.0,.208)
	motion = motion.limit_length()
	while left>.00001 and not done:
		var step := minf(left,STEP)
		_one(step,motion,fast,alt)
		left -= step


func route_to(spot: Dictionary) -> void:
	# Screen markers and touch take the same walk as the keyboard. Walk
	# through a doorway at its centre, never along a direct line through
	# furniture or a wall. A stick movement cancels the route at once.
	if state!="walk" or done or spot.is_empty():
		return
	var action := str(spot.kind)
	var index := int(spot.flat)
	var hand := Plan.side(index)
	var end: Vector2 = spot.at
	if float(spot.d)<1.27 and action not in ["tv","return","exit","up","down"]:
		_fire(spot)
		return
	route.clear()
	if room()>=0:
		if absf(feet.x)<5.722 and feet.y<1.998:
			route.append(Vector2(3.782*hand,Plan.Z))
		if action in ["leave","feed"]:
			route.append(Vector2(5.92*hand,Plan.Z))
		elif absf(feet.x)<5.606:
			route.append(Vector2(5.868*hand,Plan.Z))
		match action:
			"tv","return": end = Vector2(7.117*hand,Plan.TV.y)
			"leak": end = Plan.mirror(Plan.DROP,hand)
			"leave": end = Vector2(3.681*hand,Plan.Z)
			"feed": end = Vector2(6.327*hand,2.736)
			_: end = Vector2(6.29*hand,1.42)
	else:
		match action:
			"enter","deliver","empty","angry","pick","knock":
				end = Vector2(1.981*hand,Plan.Z)
			"exit": end = Vector2(.0,4.221)
			"up","down": end.y = .814
			"mail": end = Vector2(.0,2.143)
			"feed":
				if cargo and cargo.following:
					end = Vector2(1.93*hand,Plan.Z)
					spot = _intent("enter",door(index),index)
	route.append(end)
	auto_action = spot
	_rest = .0


func result() -> Dictionary:
	if not _final.is_empty():
		return _final.duplicate(true)
	var loot := {}
	var tv_event := {}
	var brought := earned_exit and done and heavy() and level==0
	if brought:
		loot = cargo.receiver.duplicate()
	if case_flat>=0 and (caught or brought):
		var face := home.data(case_flat)
		var tv := home.receiver(case_flat)
		var seen := saw.duplicate()
		seen.erase(face.id)
		tv_event = {"owner":face.id,"owner_name":face.name,"address":place.address,
			"seen":seen,"id":home.location(case_flat),"model":int(tv.get("model",0)),
			"condition":int(loot.get("condition",tv.get("condition",100))),"caught":caught}
	if brought:
		home.record_tv(case_flat)
	var won := passed>0 or (brought and not caught)
	var out := {"id":place.id,"home_id":place.get("home_id",""),"settlement":place.settlement,
		"address":place.address,"outcome":"won" if won else ("lost" if caught else "left"),
		"won":won,"seconds":elapsed,"minutes":shared_minutes,"score":points,
		"stars":mini(3,passed+int(brought and not caught)),"floors":floors,
		"knocks":knock_num,"callers":callers.duplicate(),"completed":passed,"favors":favors.duplicate(true),"loot":loot,"caught":caught,"tv_event":tv_event,
		"noise":snappedf(peak_noise,.01),"disturbance":disturbance}
	out.merge(home.result(tv_event,favors))
	_final = out.duplicate(true)
	return out

