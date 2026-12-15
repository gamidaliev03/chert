extends RefCounted

# A three-block slapstick chase. This file contains no scene nodes, files,
# saves, shaders or timers. Deliberate holds, brief taps and analog input all
# reach the same 120 Hz clock, including after a brief pause in a web tab.
const Person := preload("res://core/collectors/delegate.gd")
const Prop := preload("res://core/collectors/clutter.gd")
const STEP := 1./120.
const BREAK := 16.
const WINDOW := Vector2(55.67,-1.54)
const DIRECTOR := 6
const LIMIT := 16
const PAPER := [Vector2(4.76,2.81),Vector2(16.7,-2.4),Vector2(32.42,2.67)]
const DISTRICTS := ["У главного входа","Разгрузка","Выездной отдел"]
const CAST := [
	["hero","Артём","hero",LIMIT],
	["clerk","Валера «Скрепка»","neighbour",8],
	["runner","Стас «Штрихкод»","courier",7],
	["porter","Гена «Опись»","foreman",14],
	["clerk","Эдик «Вторая копия»","tenant",10],
	["runner","Руслан «Экспресс»","neighbour",8],
	["director","Семён Процентович","tenant",51],
]
const CHAIN := ["left","right","kick","dance"]
const LENGTH := [.33,.368,.55,.73]
const TOUCH := [.41,.41,.52,.48]
const REACH := [1.13,1.21,1.47,2.02]
const PUNCH := [1,2,3,5]
const NAMES := ["Готово","Пополам","Без сдачи","Круговая порука"]
var hero: Person
var boss: Person
var people: Array[Person] = []
var objects: Array[Prop] = []
var events: Array[Dictionary] = []
var state := "arrival"
var stage := 1
var age := .0
var clock := .0
var elapsed := .0
var area: Rect2
var active := true
var hard := false
var easy := false
var reason := ""
var case_p := Vector2.ZERO
var case_y := .0
var case_velocity := Vector2.ZERO
var case_vy := .0
var case_angle := .0
var grip := false
var reclaimed := 0
var drops := 0
var briefcase := false
var receipts: Array[bool] = [false,false,false]
var retries := 0
var hits := 0
var blocks := 0
var dashes := 0
var dodges := 0
var slips := 0
var score := 0
var combo := 0
var longest := 0
var focus := 0
var guard_time := .0
var combo_left := .0
var dash_cd := .0
var unlocked := .0
var crowd := .0
var _spare := .0
var _rush := .0
var _chain := 0
var _chain_left := .0
var _buffer := .0
var _dash := .0
var _take := .0
var _block := .0
var _last_palm := .0
var _ticket := false
var _phones := false
var _bumped := false
var _cart_seen := false
var _chase_period := .0
var _print_goal := Vector2.ZERO
var _repick := .0
var _stage_score := 0
var _down_stage := 0
var _safe_bonus := .0
var _freeze := .0
var _sway := .0


func _init(context: Dictionary = {}) -> void:
	hard = bool(context.get("hard",false))
	easy = bool(context.get("easy",false)) and not hard
	reason = str(context.get("reason","debt"))
	hero = _create(0,Vector2(-3.79,.74))
	_scene(1,true)


func _create(number: int, at: Vector2) -> Person:
	var spec: Array = CAST[number]
	var points := int(spec[3])
	if hard and number>0:
		points += 2 if number < DIRECTOR else 8
	if number==DIRECTOR and _down_stage>=2:
		points = 44
	var person := Person.new(number,spec[0],spec[1],at,points)
	people.append(person)
	return person


func _prop(kind: String, x: float, z: float, angle := .0) -> void:
	objects.append(Prop.new(kind,Vector2(x,z),angle,objects.size()))


func _scene(next: int, opening := false) -> void:
	stage = next
	area = Rect2(-6.6+BREAK*(stage-1),-3.14,13.82,6.45)
	people = [hero]
	objects.clear()
	_stage_score = score
	_last_palm = .54
	_chase_period = .0
	_bumped = false
	_phones = false
	_cart_seen = false
	_safe_bonus = .0
	hero.act("idle",1.,Vector2.RIGHT)
	hero.velocity = Vector2.ZERO
	hero.recoil = Vector2.ZERO
	hero.block = .0
	grip = false
	match stage:
		1:
			var clerk := _create(1,Vector2(.29,-.24))
			clerk.wait = .3
			var runner := _create(2,Vector2(5.62,-1.43))
			runner.wait = 3.05
			_prop("chair",-5.28,2.68,-.63)
			_prop("box",3.14,2.05,.17)
			_prop("mascot",2.7,-2.5,-.4)
		2:
			var heavy := _create(3,Vector2(15.4,.47))
			heavy.wait = .47
			var clerk := _create(4,Vector2(21.34,-2.22))
			clerk.wait = 1.52
			var runner := _create(5,Vector2(20.89,1.64))
			runner.wait = 3.4
			_prop("cart",17.62,-2.54)
			_prop("box",12.54,-2.45,.57)
			_prop("chair",15.5,2.56,1.75)
			_prop("box",20.86,.86,-.19)
		3:
			boss = _create(DIRECTOR,Vector2(34.77,-2.12))
			boss.wait = .41
			_prop("mascot",29.54,-2.08,-.16)
			_prop("box",36.52,.89,.19)
			_prop("chair",34.93,2.5,-.84)
			_prop("cart",31.35,2.6)
			objects[3].heading = -1.
			objects[3].return_in = 1.88
	if opening:
		_phase("arrival")
		_say("lekha" if reason=="lekha" else "open", -1 if reason=="lekha" else 1)
	elif stage==3:
		_phase("director")
		_say("boss",DIRECTOR)
	else:
		_phase("fight")
		_emit("next",hero.p)
		if stage==2:
			_say("team",4)


func _phase(to: String) -> void:
	state = to
	age = .0
	_emit("phase",hero.p)
	events.back()["state"] = to


func _emit(kind: String, at: Vector2, actor := 0, value := .0, vector := Vector2.ZERO) -> void:
	events.append({"kind":kind,"p":at,"actor":actor,"value":value,"dir":vector})


func _say(id: String, actor: int) -> void:
	_emit("voice",hero.p,actor)
	events.back()["line"] = id


func drain() -> Array[Dictionary]:
	var copy := events
	events = []
	return copy


func actor(number: int) -> Person:
	for person in people:
		if person.number==number:
			return person
	return null


func count() -> int:
	return int(receipts[0])+int(receipts[1])+int(receipts[2])


func nearest() -> Person:
	var best: Person
	var limit := INF
	for enemy in people:
		if enemy == hero or enemy.hp<=0 or enemy.wait>1.16:
			continue
		var gap := enemy.p.distance_to(hero.p)
		var key := gap - (.21 if enemy.alert>.0 else .0) + minf(enemy.wait,.5)
		if key<limit:
			best = enemy
			limit = key
	return best


func target() -> Vector2:
	match state:
		"fight":
			var foe := nearest()
			return foe.p if foe else hero.p
		"passage":
			return Vector2((float(stage)-.5)*BREAK+2.5,.0)
		"grab":
			return case_p
		"carry","printing":
			return WINDOW
	return hero.p


func press(button: String) -> void:
	if not active or state=="down":
		return
	if state in ["arrival","director"]:
		if button in ["act","attack","dash"] and age>.34:
			begin()
		return
	if state=="printing":
		if button in ["act","attack"] and age>1.84:
			complete()
		return
	match button:
		"attack": _buffer = .24
		"dash": _dash = .21
		"act": _take = .38
		"guard": _block = .18


func begin() -> void:
	if state not in ["arrival","director"]:
		return
	if stage==3:
		boss.p = boss.entry
		boss.y = .0
		boss.vy = .0
		boss.act("idle",1.,Vector2.LEFT)
		boss.velocity = Vector2.ZERO
	hero.act("idle",1.,Vector2.RIGHT)
	_phase("fight")
	_emit("next",hero.p)


func retry() -> void:
	if not active:
		return
	retries += 1
	_down_stage += 1
	score = _stage_score
	receipts[stage-1] = false
	drops = 0
	reclaimed = 0
	briefcase = false
	hero = Person.new(0,"hero","Артём",Vector2(BREAK*(stage-1)-3.79,.74),LIMIT)
	hero.safe = 1.1
	clear_input()
	combo = 0
	focus = 2
	_chain = 0
	_chain_left = .0
	combo_left = .0
	dash_cd = .0
	guard_time = .0
	_freeze = .0
	_sway = .0
	_scene(stage)
	if state == "director":
		begin()
	_emit("retry",hero.p)


func clear_input() -> void:
	_buffer = .0
	_dash = .0
	_take = .0
	_block = .0


func complete() -> void:
	if not active:
		return
	active = false
	_phase("complete")


func result(outcome: String) -> Dictionary:
	var won := outcome=="won"
	var silver := longest>=6 and blocks+dodges>=2
	var gold := silver and count()>=3 and retries==0 and blocks+dodges>=4
	var credit := total_score()
	return {"outcome":outcome,"won":won,"briefcase":briefcase,"receipts":count(),"stage":stage,
		"stars":(1+int(silver)+int(gold)) if won else 0,
		"combo":longest,"hits":hits,"blocks":blocks,"dashes":dashes,"dodges":dodges,"slips":slips,
		"retries":retries,"seconds":snappedf(elapsed,.01),"score":credit,
		"hard":hard,"easy":easy,"reason":reason}


func total_score() -> int:
	return roundi(maxi(0,score-100*retries)*(1.3 if hard else 1.))


func tick(delta: float, move: Vector2, attack: bool, guard: bool, interact: bool) -> void:
	if not active:
		return
	_spare += clampf(delta,.0,.25)
	while _spare+.0000001>=STEP and active:
		_spare -= STEP
		if _freeze>.0:
			_freeze = maxf(.0,_freeze-STEP)
			continue
		var dt := STEP*(.48 if _sway>.0 else 1.)
		_sway = maxf(.0,_sway-STEP)
		clock += dt
		age += dt
		if state=="down":
			hero.wind(dt)
			hero.ground(dt,Vector2.ZERO,area)
			continue
		if state in ["arrival","director","printing"]:
			_playlet(dt)
			continue
		elapsed += STEP
		_advance(dt,move.limit_length(1.),attack,guard,interact)


func _playlet(dt: float) -> void:
	hero.wind(dt)
	match state:
		"arrival":
			var cue := 3.31 if reason=="lekha" else 3.7
			if age>=cue and age-dt<cue:
				_say("hello",0)
				hero.act("ask",1.8,Vector2.RIGHT)
			if age>=cue+2.11:
				begin()
		"director":
			boss.wind(dt)
			var t := smoothstep(.65,2.68,age)
			boss.p = Vector2(35.48,-4.34).lerp(boss.entry,t)
			boss.y = .6*(1.-smoothstep(1.85,2.43,age))
			boss.speed = 1.19*sin(PI*t)
			boss.turn(Vector2(-.65,.96).lerp(Vector2.LEFT,smoothstep(2.62,4.62,age)))
			if age>=2.41 and age-dt<2.41:
				_emit("boss_arrives",boss.p,DIRECTOR)
				boss.act("announce",2.1,boss.face)
			if age>=4.88:
				begin()
		"printing":
			boss.wind(dt)
			hero.ground(dt,Vector2.ZERO,area)
			var distance := _print_goal-boss.p
			boss.turn(-distance if age>5.4 else WINDOW-boss.p)
			boss.ground(dt,distance.limit_length(1.)*minf(4.6,1.8+age),area)
			if age>=.72 and age-dt<.72:
				_emit("stamp",WINDOW,DIRECTOR)
			if age>=1.75 and age-dt<1.75:
				_emit("brief_thud",WINDOW,DIRECTOR)
			if age>=2.3 and age-dt<2.3:
				_say("turn",DIRECTOR)
				boss.act("announce",3.12)
			if age>=5.62 and age-dt<5.62:
				boss.act("plop",3.)
				_say("leave",-2)
				_emit("confetti",boss.p,DIRECTOR)
			if age>8.63:
				complete()


func _advance(dt: float, move: Vector2, hit: bool, guard: bool, interact: bool) -> void:
	for person in people:
		person.wind(dt)
	combo_left = maxf(.0,combo_left-dt)
	_chain_left = maxf(.0,_chain_left-dt)
	if combo_left<=.0:
		combo = 0
	if _chain_left<=.0:
		_chain = 0
	_last_palm = maxf(.0,_last_palm-dt)
	dash_cd = maxf(.0,dash_cd-dt)
	_repick = maxf(.0,_repick-dt)
	_safe_bonus = maxf(.0,_safe_bonus-dt)
	unlocked = maxf(.0,unlocked-dt)
	crowd = maxf(.0,crowd-dt)
	_rush = maxf(.0,_rush-dt)
	if state=="grab":
		_briefcase(dt)
	if state=="fight" and stage==1 and not _ticket and age>=3.74:
		_ticket = true
		_say("ticket",-2)
	_steer(dt,move,hit or _buffer>.0,guard or _block>.0,interact or _take>.0)
	if state=="printing":
		return
	_buffer = maxf(.0,_buffer-dt)
	_take = maxf(.0,_take-dt)
	_dash = maxf(.0,_dash-dt)
	_block = maxf(.0,_block-dt)
	for enemy in people:
		if enemy==hero:
			continue
		if enemy.hp>0 or enemy==boss and state in ["grab","carry"]:
			_agent(dt,enemy)
		else:
			enemy.ground(dt,Vector2.ZERO,area)
		if state=="down":
			return
	_spacing()
	for obj in objects:
		obj.roll(dt,area)
		_collision(obj)
		if state=="down":
			return
	_collect()
	for person in people:
		person.p = person.p.clamp(area.position,area.end)
	if state=="fight":
		var cleared := true
		for enemy in people:
			if enemy!=hero and enemy.hp>0:
				cleared = false
		if cleared:
			_clearance()
	elif state=="passage":
		if hero.p.x >= (float(stage)-.5)*BREAK+1.87:
			_down_stage = 0
			_scene(stage+1)


func _steer(dt: float, stick: Vector2, hit: bool, guard: bool, interact: bool) -> void:
	var foe := nearest()
	var objective := target()
	var aim := objective-hero.p
	var distance := aim.length()
	var moving := stick.length()>.14
	var doing := hero.move
	var carrying := state=="carry"
	var effort := hit or interact
	if doing=="dash":
		if hero.remain()>.0:
			hero.ground(dt,hero.dir*lerpf(12.,5.,hero.progress()),area,true)
			if hero.progress()>.26 and not hero.contact:
				hero.contact = true
				_emit("gust",hero.p,0,.0,hero.dir)
			_task(effort)
			return
		hero.velocity *= .18
		hero.act("idle")
	elif doing=="stumble":
		if hero.remain()>.0:
			hero.ground(dt,Vector2.ZERO,area)
			return
		hero.act("idle")
	elif doing in CHAIN:
		if hero.remain()>.0:
			var i := CHAIN.find(doing)
			var u := hero.progress()
			var advance := hero.dir*(1.46 if i<2 else 1.81)*sin(minf(u*2.,1.)*PI)
			hero.ground(dt,advance,area)
			if u>=float(TOUCH[i]) and not hero.contact:
				hero.contact = true
				_swing(i)
			# A direction change or a dodge can trim the recovery.
			if (_dash<=.0 and not guard) or u<.58:
				return
		hero.act("idle")
	if _dash>.0 and dash_cd<=.0:
		var direction := stick if moving else (aim if distance>2.3 else Vector2(-hero.face.y,hero.face.x))
		if direction.length_squared()<.01:
			direction = Vector2.RIGHT
		if not moving and not area.has_point(hero.p+direction.normalized()*2.23):
			direction = (area.get_center()-hero.p).normalized()
		hero.act("dash",.274,direction)
		hero.safe = maxf(hero.safe,.39)
		hero.block = .0
		hero.velocity = direction.normalized()*10.2
		dashes += 1
		dash_cd = .91
		_dash = .0
		_emit("dash",hero.p,0,1.,hero.dir)
		return
	if guard:
		if hero.move!="guard":
			hero.act("guard",1.)
		hero.block = minf(1.,hero.block+dt*11.5)
		guard_time += dt
	else:
		guard_time = .0
		hero.block = maxf(.0,hero.block-dt*12.)
		if hero.move=="guard":
			hero.act("idle")
	var speed := (2.42 if guard else (4.46 if carrying else 5.14))
	var desired := stick*speed
	if moving:
		_rush = .16
	if foe and state=="fight" and (hit or guard or distance<1.74 and not moving):
		hero.turn(aim)
	elif moving:
		hero.turn(stick)
	if state=="fight" and not guard and hit:
		if foe and distance<=foe.radius+.704 or moving and not foe:
			var ix := 3 if focus>=7 else _chain
			if ix==3:
				focus = 0
				_emit("spin",hero.p)
			hero.act(CHAIN[ix],LENGTH[ix],aim if foe else stick)
			hero.velocity *= .19
			_chain = 0 if ix>=2 else ix+1
			_chain_left = 1.21
			_buffer = .0
			_emit("wind",hero.p,0,float(ix),hero.dir)
			return
	if effort and not moving and not guard and _rush<=.0:
		# A held gesture walks into range and queues the next move. A player
		# steering the stick always owns the route and can hunt for receipts.
		if distance>.06:
			hero.turn(aim)
			desired = aim.normalized()*minf(speed,distance*8.8)
	if state=="passage" and not moving and age>=1.15 and _rush<=.0 and not guard:
		hero.turn(aim)
		desired = aim.normalized()*4.67
	hero.ground(dt,desired,area)
	_task(effort)


func _task(effort: bool) -> void:
	if state=="grab" and case_y<.77 and _repick<=.0 and hero.p.distance_to(case_p)<(.99 if effort else .67):
		_phase("carry")
		grip = true
		hero.turn(WINDOW-hero.p)
		hero.safe = maxf(hero.safe,1.21)
		_emit("pickup",hero.p)
		hero.lift(1.64)
		return
	if state=="carry" and hero.p.distance_to(WINDOW)<(.87 if effort else .61):
		_phase("printing")
		briefcase = true
		grip = false
		hero.recoil = Vector2.ZERO
		hero.velocity = Vector2.ZERO
		hero.act("submit",1.86,Vector2(.46,-1.))
		boss.recoil = Vector2.ZERO
		boss.velocity = Vector2.ZERO
		boss.act("idle")
		_print_goal = WINDOW + Vector2(-2.55,.16)
		score += 1200
		_say("copy",0)
		_emit("return",hero.p)


func _swing(index: int) -> void:
	var struck := 0
	for other in people:
		if other==hero or other.hp<=0 or other.wait>1.:
			continue
		var to := other.p-hero.p
		var facing := hero.dir.dot(to.normalized())
		if to.length()>float(REACH[index])+other.radius-.27 or (index<3 and facing<(.18 if index==2 else .42)):
			continue
		if other.move=="cover" and index<2:
			_emit("cover",other.p,other.number,.0,to.normalized())
			other.recoil += to.normalized()*.98
			other.grit = .3
			continue
		var power := int(PUNCH[index])
		var weight: float = [.93,1.43,4.72,7.1][index]
		if other==boss and other.move in ["barge","leap"] and index<2:
			power = 1
		_slap(other,power,to.normalized()*weight,index)
		struck += 1
		if struck>=2 and index<2:
			break
	if struck>0 and index==2:
		hero.lift(1.84)


func _slap(enemy: Person, power: int, push: Vector2, level: int) -> void:
	if enemy.hp<=0:
		return
	enemy.hp = maxi(0,enemy.hp-power)
	enemy.pain = .26
	enemy.recoil += push/enemy.mass
	hits += 1
	combo += 1
	combo_left = 1.72
	longest = maxi(longest,combo)
	focus = mini(7,focus+1)
	crowd = .97
	score += (10+5*level)*mini(combo,8)
	_emit("clap",enemy.p,enemy.number,float(level),push.normalized())
	_freeze = maxf(_freeze,.023+level*.012)
	if enemy.hp==0:
		enemy.act("plop",.76)
		enemy.velocity = Vector2.ZERO
		enemy.recoil = push.normalized()*(4.2 if enemy==boss else 6.7)
		enemy.lift(3.05)
		score += 200 if enemy!=boss else 600
		_emit("tumble",enemy.p,enemy.number,float(level),push.normalized())
		_sway = .26
		return
	if enemy==boss:
		if enemy.move in ["prepare","barge","leap","bang","fuss","alert"]:
			return
		if level>=3:
			enemy.act("stumble",.46)
		return
	var firm := enemy.role=="porter" and enemy.move in ["alert","shove"] and level<2
	if not firm and (level>=2 or enemy.move not in ["alert","shove"]):
		enemy.act("stumble",.13 if level<2 else .4)
		enemy.tired = maxf(enemy.tired,.19)
		if level>=2:
			enemy.lift(2.48)


func _collect() -> void:
	if receipts[stage-1]:
		return
	var bill: Vector2 = PAPER[stage-1]
	if hero.p.distance_to(bill)<.84:
		receipts[stage-1] = true
		hero.hp = mini(hero.max_hp,hero.hp+3)
		score += 270
		_emit("bill",bill,0,float(count()))


func _clearance() -> void:
	if stage<3:
		_phase("passage")
		hero.hp = mini(hero.max_hp,hero.hp+4)
		hero.act("idle",1.,Vector2.RIGHT)
		hero.velocity *= .18
		area.size.x += 4.5
		unlocked = 1.7
		score += 180
		_emit("clear",hero.p)
	else:
		if objects.size()==4:
			area.size.x = WINDOW.x+1.21-area.position.x
			_prop("box",40.13,.17,.14)
			_prop("cart",43.6,-2.92)
			_prop("chair",45.92,-1.38,.24)
			_prop("mascot",48.24,.61,-.39)
			_prop("cart",51.26,-2.28)
			_prop("box",53.38,-2.76,-.24)
			hero.hp = mini(hero.max_hp,hero.hp+4)
		_drop_case(boss.p,Vector2(-1.6,1.17),.94)
		boss.wait = 1.72
		_emit("confetti",boss.p,DIRECTOR)
		_say("case",DIRECTOR)


func _agent(dt: float, enemy: Person) -> void:
	var to := hero.p-enemy.p
	var distance := to.length()
	var towards := to.normalized()
	var big := enemy==boss
	var pace := (3.38 if enemy.role=="runner" else (2.37 if enemy.role=="porter" else 2.88))
	if hard:
		pace *= 1.16
	if enemy.wait>.0:
		if enemy.move!="plop":
			enemy.turn(towards)
		enemy.ground(dt,Vector2.ZERO,area)
		return
	if enemy.move=="plop":
		enemy.act("idle")
	if enemy.move=="stumble":
		if enemy.remain()>.0:
			enemy.ground(dt,Vector2.ZERO,area)
			return
		enemy.act("idle")
	if enemy.move in ["recover","cover"]:
		enemy.ground(dt,Vector2.ZERO,area)
		if enemy.remain()<=.0:
			enemy.act("idle")
		return
	if enemy.move=="alert":
		enemy.ground(dt,Vector2.ZERO,area)
		if enemy.progress()<.6:
			enemy.turn(towards)
			enemy.dir = enemy.face
		if enemy.remain()<=.0:
			enemy.act("shove",.52 if big else .45,enemy.dir)
		return
	if enemy.move=="shove":
		enemy.ground(dt,enemy.dir*(1.6 if enemy.progress()<.42 else .0),area)
		if not enemy.contact and enemy.progress()>=.38:
			enemy.contact = true
			var reach := (1.66 if big else 1.28)
			var valid := distance<reach and (distance<.38 or enemy.dir.dot(towards)>.27)
			if valid:
				_bump(enemy,towards,3 if big else (2 if enemy.role=="porter" else 1))
			else:
				_dodge(enemy)
		if enemy.remain()<=.0:
			enemy.act("recover",.42)
			enemy.tired = .82
		return
	if big and enemy.move in ["prepare","barge","fuss","leap","bang"]:
		_showman(dt,enemy,towards)
		return
	var can_order := _last_palm<=.0 and enemy.tired<=.0 and hero.safe<.33
	if big:
		if state=="grab":
			var chase := case_p-enemy.p
			if chase.length()<.72 and case_y<.5 and reclaimed==0 and drops==0:
				reclaimed += 1
				boss.hp = 7 if not hard else 9
				boss.act("announce",.49)
				boss.wait = .61
				_phase("fight")
				_emit("reclaim",boss.p,DIRECTOR)
				return
			if reclaimed==0 and drops==0:
				enemy.turn(chase)
				enemy.ground(dt,chase.normalized()*2.54,area)
				return
		if state=="carry":
			pace = 5.07
			if can_order and distance>2.6 and _chase_period<=.0:
				_call_charge(enemy,towards)
				_chase_period = 2.19
				return
			_chase_period = maxf(.0,_chase_period-dt)
		elif state=="fight" and can_order:
			if enemy.attempts%3==0:
				_call_charge(enemy,towards)
				return
			if enemy.attempts%3==2 and distance<3.:
				enemy.act("fuss",.82,towards)
				enemy.attempts += 1
				enemy.alert = 1.25
				_last_palm = 1.71
				_emit("warning",enemy.p,DIRECTOR,2.86,enemy.dir)
				return
	var wanted := .94 if not big else 1.18
	if can_order and distance < wanted+.17:
		enemy.attempts += 1
		var warning := .61 if big else (.67 if enemy.role=="porter" else .49)
		if hard and _down_stage==0:
			warning *= .81
		warning += .12*minf(float(_down_stage),2.)
		enemy.act("alert",warning,towards)
		enemy.alert = warning+.18
		_last_palm = warning+.48
		_emit("warning",enemy.p,enemy.number,1.,enemy.dir)
		return
	if enemy.role=="porter" and enemy.counter==0 and distance<2.02 and enemy.tired>.0:
		enemy.counter += 1
		enemy.act("cover",.85,towards)
		return
	var drive := towards*pace
	if big and enemy.tired>.0:
		drive *= .78
	if not big and distance>1.48:
		var side := Vector2(-towards.y,towards.x)*enemy.skirt
		var flank := .26 if enemy.role=="runner" else .13
		if area.has_point(enemy.p+side*1.2):
			drive += side*sin(clock*2.8+enemy.number)*pace*flank
	if distance<wanted:
		drive *= clampf((distance-wanted+.18)/.13,-.72,1.)
	enemy.turn(towards)
	enemy.ground(dt,drive,area)


func _call_charge(enemy: Person, towards: Vector2) -> void:
	var warning := .68 if hard and _down_stage==0 else .91+.13*minf(float(_down_stage),2.)
	enemy.act("prepare",warning,towards)
	enemy.alert = enemy.duration
	enemy.attempts += 1
	_last_palm = 1.45
	if not _phones:
		_say("charge",DIRECTOR)
		_phones = true
		if not hard:
			_sway = .24
	_emit("warning",enemy.p,DIRECTOR,6.44,towards)


func _showman(dt: float, enemy: Person, towards: Vector2) -> void:
	var f := enemy.progress()
	match enemy.move:
		"prepare":
			enemy.ground(dt,-.42*enemy.dir,area)
			if f<.37:
				enemy.turn(towards)
				enemy.dir = enemy.face
			if f>=1.:
				enemy.act("barge",.74,enemy.dir)
				_emit("rush",enemy.p,DIRECTOR,1.,enemy.dir)
		"barge":
			var start := enemy.p
			enemy.ground(dt,enemy.dir*8.7,area,true)
			if not enemy.contact and enemy.p.distance_to(hero.p)<.98:
				enemy.contact = true
				_bump(enemy,enemy.dir,3)
			if enemy.move!="barge":
				return
			if f>=1. or f>.1 and start.distance_to(enemy.p)<dt*2.7:
				if not enemy.contact:
					_dodge(enemy)
				enemy.act("recover",.99)
				enemy.tired = 1.15
				enemy.recoil = -.88*enemy.dir
				_emit("landing",enemy.p,DIRECTOR)
				if not _bumped:
					_say("bounce",DIRECTOR)
					_bumped = true
		"fuss":
			enemy.ground(dt,Vector2.ZERO,area)
			if f>=1.:
				enemy.act("leap",.497,enemy.dir)
				enemy.lift(4.8)
				_emit("bounce",enemy.p,DIRECTOR)
		"leap":
			enemy.ground(dt,Vector2.ZERO,area)
			if f>=1.:
				enemy.act("bang",.53)
				_emit("landing",enemy.p,DIRECTOR,2.86,enemy.dir)
		"bang":
			enemy.ground(dt,Vector2.ZERO,area)
			var d := enemy.p.distance_to(hero.p)
			if not enemy.contact and d<.52+f*2.66:
				enemy.contact = true
				_bump(enemy,towards,3)
			if enemy.move=="bang" and f>=1.:
				if not enemy.contact:
					_dodge(enemy)
				enemy.act("recover",1.13)
				enemy.tired = 1.26


func _dodge(enemy: Person) -> void:
	if hero.safe>.0 or hero.move=="dash" or dash_cd>.23:
		dodges += 1
		focus = mini(7,focus+2)
		score += 75
		_emit("dodge",enemy.p,enemy.number)


func _bump(enemy: Person, shove: Vector2, cost: int) -> void:
	if hero.safe>.0 or hero.move=="dash":
		if enemy:
			_dodge(enemy)
		return
	if hero.move=="guard":
		var perfect := guard_time<=.29
		blocks += 1
		focus = mini(7,focus+(3 if perfect else 1))
		score += 120 if perfect else 32
		hero.safe = .29
		hero.recoil = shove*(1.3 if perfect else 3.5)
		if enemy and (perfect or enemy.move=="barge"):
			enemy.recoil = -shove*3.6
			enemy.act("recover",1.03)
			enemy.tired = 1.23
		_emit("block",hero.p,0,1. if perfect else .0,-shove)
		_freeze = .052
		return
	if enemy==boss:
		if easy:
			cost = maxi(1,cost-1)
		elif enemy.move in ["barge","bang"]:
			cost += 1
	if _down_stage>=1:
		cost = maxi(1,cost-mini(_down_stage,2))
	hero.hp = maxi(0,hero.hp-cost)
	hero.pain = .38
	hero.recoil = shove*5.8
	hero.lift(2.36)
	hero.safe = .97+minf(.75,float(_down_stage)*.27)
	hero.act("stumble",.34,-shove)
	combo = 0
	_chain = 0
	_freeze = .035
	_emit("ouch",hero.p,0,float(cost),shove)
	if hero.hp<=0:
		_phase("down")
		hero.act("plop",.78)
		_say("loss",-1)
		return
	if state=="carry" and drops<2:
		drops += 1
		_drop_case(hero.p,shove*2.6,.76)
		boss.wait = .77


func _drop_case(at: Vector2, velocity: Vector2, height: float) -> void:
	_phase("grab")
	grip = false
	case_p = at
	case_y = height
	case_vy = 2.98
	case_angle = -.66
	case_velocity = velocity
	_repick = .45
	_emit("case",case_p,DIRECTOR)


func _briefcase(dt: float) -> void:
	case_p += case_velocity*dt
	case_p = case_p.clamp(area.position+.18*Vector2.ONE,area.end-.18*Vector2.ONE)
	case_vy -= dt*11.43
	case_y += dt*case_vy
	case_angle = move_toward(case_angle,.0,dt*1.1)
	if case_y<.0:
		case_y = .0
		if case_vy<-.86:
			case_vy *= -.37
			_emit("brief_thud",case_p)
		else:
			case_vy = .0
		case_velocity = case_velocity.move_toward(Vector2.ZERO,dt*8.)


func _spacing() -> void:
	for i in people.size():
		var a := people[i]
		if a.hp<=0 and a!=boss or a.move in ["plop","dash","barge"]:
			continue
		for j in range(i+1,people.size()):
			var b := people[j]
			if b.hp<=0 and b!=boss or b.move in ["plop","dash","barge"]:
				continue
			var d := b.p-a.p
			var overlap := a.radius+b.radius+.026-d.length()
			if overlap>.0:
				var edge := Vector2.RIGHT if d.length_squared()<.00001 else d.normalized()
				var share := b.mass/(a.mass+b.mass)
				a.p -= edge*(overlap*share)
				b.p += edge*(overlap*(1.-share))


func _collision(obj: Prop) -> void:
	if obj.folded:
		return
	for unit in people:
		if unit.hp<=0 and unit!=boss or unit.y>.58 or unit.move=="plop":
			continue
		var towards := unit.p-obj.p
		var gap := towards.length()
		var overlap := unit.radius+obj.radius-gap
		if overlap<.0:
			continue
		var outward := Vector2.RIGHT if gap<.00001 else towards.normalized()
		var moving := (unit.velocity+unit.recoil-obj.velocity).dot(-outward)
		var swift := unit.move in ["dash","barge"]
		if obj.kind=="box":
			if moving>1.36 or swift:
				obj.folded = true
				obj.spring = .57
				score += 33
				_emit("fold",obj.p,unit.number,1.,outward)
				return
		var share := .16 if unit==hero or swift else .57
		unit.p += outward*overlap*share
		obj.p -= outward*overlap*(1.-share)
		if obj.lock>.0 or moving<1.22:
			continue
		obj.lock = .37
		obj.spring = .46
		obj.spin = -outward.x*(4.71 if obj.kind=="chair" else 1.37)
		var rolling := obj.velocity.dot(outward)>1.56
		obj.velocity -= outward*clampf(moving*(1.08 if swift else .83),1.46,8.74)
		_emit("rattle",obj.p,unit.number,1.,outward)
		if obj.kind=="cart" and not _cart_seen:
			_cart_seen = true
			_say("cart",-2)
		if swift:
			continue
		if obj.kind=="mascot":
			if unit==hero:
				hero.lift(2.59)
				hero.safe = maxf(hero.safe,.48)
			else:
				unit.recoil += outward*2.56
		elif rolling and unit==hero and _safe_bonus<=.0:
			_safe_bonus = 1.12
			_bump(null,outward,1)
		elif rolling and unit!=hero and unit.hp>0:
			slips += 1
			_slap(unit,2,outward*4.,2)
			_emit("slip",unit.p,unit.number)
