extends RefCounted

## A tabletop in metres is driven with a normalized horizontal and vertical
## stick. One simulation is used for mouse, fingers, keyboard and gamepad.
## It holds no references to the campaign. Only a confirmed action can pay.
const STEP := 1./120.
const HOLD := ["listen","sweep","press","turn","unroll","tear","zip","fold","balance","horn","route"]
const TIMING := ["stamp","punch","pin","seal","scoop","music"]
const TOSS := ["throw","split","seats","pay"]
const STEER := ["slide","cart","drive","crane","catch","balance"]
const HELP := {
	"listen":"Проведи по записи", "slide":"Совмести края", "crane":"Над звездой", "sweep":"Из края в край",
	"press":"Прижми и отпусти", "split":"Раздай пачки", "throw":"Поймай момент", "turn":"Раскрути ручку",
	"unroll":"Разверни", "cart":"К грузчикам", "stamp":"Штамп в рамку", "fold":"По сгибу",
	"punch":"Пробей билет", "tear":"По пунктиру", "pin":"Зажми прищепку", "fish":"Держи натяжение",
	"scoop":"Зачерпни", "catch":"Под цветком", "balance":"Не наклоняй", "music":"В ритм",
	"drive":"У остановки", "zip":"Расстегни молнию", "seal":"Заполни печати", "pay":"В ячейку",
	"seats":"Выдай билеты", "horn":"Потяни вниз", "route":"Держать курс",
}
const PRESS := {
	"listen":"Пуск", "slide":"Подвинуть", "crane":"Захват", "sweep":"Вести", "press":"Зажать",
	"split":"Отдать", "throw":"Бросить", "turn":"Крутить", "unroll":"Тянуть", "cart":"Тормоз",
	"stamp":"Штамп", "fold":"Сложить", "punch":"Пробить", "tear":"Оторвать", "pin":"Закрепить",
	"fish":"Тянуть", "scoop":"Черпать", "catch":"Ловить", "balance":"Держать", "music":"В такт",
	"drive":"Тормоз", "zip":"Потянуть", "seal":"Печать", "pay":"Внести", "seats":"Вручить",
	"horn":"Гудок", "route":"В путь",
}
var verb := ""
var kind := ""
var target := 0.
var width := .19
var steps := 1
var count := 0
var misses := 0
var event := 0
var stage := "idle"
var result := false
var assisted := false
var age := .0
var x := .0
var v := .0
var y := .0
var amount := .0
var rotation := .0
var elapsed := .0
var swing := .0
var speed := .0
var success := false
var pressed := false
var _tap := false
var _release := false
var _clock := .0
var _timer := .0
var _sustain := .0
var _attempts := 0
var _sign := 1.
var _reduced := false
var _started := false
var _latched := false
var _flight_x := .0
var _flight_to := .0
var _pointer := false
var _drag := Vector2.INF


func setup(choice: Dictionary, easy := false) -> void:
	verb = str(choice.verb)
	kind = str(choice.kind)
	steps = int(choice.steps)
	_reduced = easy
	count = 0
	misses = 0
	_attempts = 0
	event = 0
	elapsed = .0
	_clock = .0
	_started = false
	pressed = false
	_tap = false
	_release = false
	_pointer = false
	_drag = Vector2.INF
	result = false
	success = false
	_prepare()


func _prepare() -> void:
	stage = "run"
	age = .0
	_timer = .0
	_sustain = .0
	_latched = false
	amount = .0
	x = .0
	y = .0
	v = .0
	speed = .0
	swing = .0
	rotation = .0
	_sign = -1. if count%2 else 1.
	assisted = _reduced or _attempts>=2
	width = .19
	target = .0
	match kind:
		"listen","unroll","turn","zip","tear","fold","sweep":
			if verb in ["hide","linen_sell","borrow_car","island_sale"]:
				_sign *= -1.
			x = -.73*_sign
			target = .73*_sign
			width = .14
		"slide":
			x = -.72
			target = .31 if verb not in ["list","clear"] else .06
			width = .14
		"press":
			target = .39
			width = .22 if verb!="rush" else .15
			x = -.8
		"horn":
			target = .7
			width = .16
			x = -.77
		"crane":
			x = .57
			target = -.42
			width = .18
		"drive","cart":
			x = -.83
			target = .58 if verb!="pocket" else .26
			width = .175
		"balance":
			x = .27*_sign
			target = .0
			width = .24
		"split","throw","pay","seats":
			target = _destination()
			width = .23
			x = -.68*_sign
		"music":
			target = .0
			width = .27
			x = -.82
		"stamp","punch","scoop","pin","seal":
			target = _spot()
			x = -.81*_sign
			width = .21
		"fish":
			x = -.63
			target = .12
			width = .33
		"catch":
			x = .0
			y = 1.
			target = float([-.54,.46,-.15][count%3])
			width = .255
		"route":
			x = -.66
			target = .66
	if assisted:
		width += .094


func _destination() -> float:
	match verb:
		"fair": return float([-.57,.0,.57][count])
		"keep_rita_share": return float([-.57,.0,.0][count])
		"together": return float([-.56,.0,.56][count])
		"surprise": return .48 if count==0 else -.48
		"alone": return .0
		"pay","picnic","donate","payback","garage_honest": return .4
		"self_pay": return .46*_sign
		"skim","blame","garage_rent": return -.42
	return .29


func _spot() -> float:
	match kind:
		"punch": return -.35 if count==0 else .4
		"scoop": return .46*_sign
		"pin","seal": return float([-.52,.0,.52][count%3])
		_:
			if verb=="blank" or verb=="silent":
				return .0
			if verb=="island_stamp":
				return -.44*_sign
			return .34 if verb not in ["name_everyone","flowers_copy"] else -.34


func button(value: bool) -> void:
	if pressed==value or result:
		return
	pressed = value
	if value:
		_tap = true
		_started = true
	else:
		_release = true


func release_all() -> void:
	pressed = false
	_tap = false
	_release = false
	_drag = Vector2.INF
	_pointer = false


func tick(delta: float, axis: float, pointer := Vector2.INF) -> void:
	if stage in ["idle","done"]:
		return
	_clock += minf(.25,delta)
	var stick := clampf(axis,-1.,1.)
	if absf(stick)>.01:
		_started = true
	while _clock+.00000001>=STEP and not result:
		_clock -= STEP
		elapsed += STEP
		age += STEP
		var using := pointer.is_finite()
		if using:
			_started = true
		var lift := _pointer and not using
		_pointer = using
		_drag = pointer
		if stage=="land":
			if age>=.285:
				if success:
					count += 1
					_attempts = 0
				if count>=steps:
					stage = "done"
					result = true
				else:
					_prepare()
		elif stage=="flight":
			_flight()
		elif stage=="winch":
			_lower()
		elif stage=="run":
			_tick(stick,lift)
		_tap = false
		_release = false


func _tick(axis: float, lift: bool) -> void:
	_sustain = _sustain+STEP if pressed else .0
	if not assisted and age>6.:
		assisted = true
		width += .08
	if kind in TIMING:
		_timing(axis,lift)
	elif kind in TOSS:
		_aim(axis,lift)
	else:
		match kind:
			"slide":
				var drive := axis
				if pressed and absf(drive)<.1:
					drive = clampf((target-x)*3.-v*.49,-1.,1.)
				_move(drive,3.15,12.)
				if aligned() and absf(v)<.38:
					_timer+=STEP
					if _timer>.125:
						_land(true)
				else:
					_timer = .0
			"crane":
				var last := v
				if assisted and pressed:
					axis = clampf((target-x)*3.-v*.42,-1.,1.)
				_move(axis,1.87,9.)
				speed += (-31.*swing-4.9*speed)*STEP-(v-last)*.28
				swing = clampf(swing+speed*STEP,-.42,.42)
				if (not assisted and (_tap or lift)) or (assisted and (pressed or lift) and aligned()) or (_tap and aligned()):
					stage = "winch"
					age = .0
			"press","horn":
				_pull(axis,lift)
			"cart","drive":
				_roll(axis,lift)
			"fish":
				_fish(axis)
			"balance":
				_balance(axis)
			"catch":
				_catch(axis)
			"route":
				amount = smoothstep(.0,.34,age)
				x = lerpf(-.66,.66,amount)
				if age>=.34:
					_land(true)
			_:
				_draw_line(axis)


func _move(axis: float, cap: float, force: float) -> void:
	if _pointer:
		axis = clampf((_drag.x-x)*5.2-v*.32,-1.,1.)
	v = move_toward(v,axis*cap,force*STEP)
	x = clampf(x+v*STEP,-.882,.882)
	if absf(x)>=.881 and signf(x)==signf(v):
		v *= -.17


func _draw_line(axis: float) -> void:
	var distance := 1.46
	var pace := 2.14
	match kind:
		"listen": pace = 1.16
		"sweep": pace = 3.46
		"turn": pace = 1.7
		"zip": pace = 1.78
		"tear": pace = 2.57
	var drive := axis if absf(axis)>.07 else (_sign if pressed else 0.)
	if _pointer:
		drive = clampf((_drag.x-x)*8.-v*.22,-1.,1.)
	var drag := 11. if kind!="turn" else 3.3
	v = move_toward(v,drive*pace,drag*STEP)
	if kind in ["tear","zip"] and absf(drive)>.02:
		v *= 1.-.036*absf(sin(x*24.))
	x = clampf(x+v*STEP,-.81,.81)
	amount = clampf((x*_sign+.73)/distance,.0,1.)
	rotation = amount*TAU*1.48*_sign
	if aligned() and amount>.91:
		_land(true)


func _pull(axis: float, lift: bool) -> void:
	var holding := pressed or axis<-.25
	if _pointer:
		var desired := clampf((_drag.y+.65)/1.32,.0,1.)
		v = clampf((desired-amount)*11.,-3.,3.)
	elif holding:
		var force := 4.4-amount*2.3
		v = minf(1.54,v+STEP*force)
	else:
		v = move_toward(v,-1.1,STEP*8.)
	amount = clampf(amount+v*STEP,.0,1.)
	if amount<=.0:
		v = maxf(.0,v)
	x = amount*1.6-.8
	rotation = .86*amount
	if kind=="horn":
		y = amount
		if aligned():
			_land(true)
		return
	if _release or lift:
		if amount>.08:
			_land(aligned())
	elif amount>=.999:
		if assisted or _sustain>1.25:
			amount = .74
			x = target
			_land(true)


func _roll(axis: float, lift: bool) -> void:
	if _tap and not aligned() and absf(v)<.14:
		_latched = true
	if assisted and pressed:
		axis = clampf((target-x)*3.-v*.39,-1.,1.)
	elif _latched and (pressed or absf(axis)>.1):
		axis = signf(target-x)
	var brake := (pressed and not _latched and not assisted) or lift
	if _latched and (not pressed or absf(x-target)<.24):
		_latched = false
		brake = true
	if _pointer:
		axis = clampf((_drag.x-x)*3.7-v*.47,-1.,1.)
	var force := 5.1 if kind=="drive" else 4.4
	if brake:
		v = move_toward(v,.0,STEP*14.)
	else:
		v += (force*axis-v*(2.18+absf(v)*.31))*STEP
	v = clampf(v,-2.19,2.19)
	var old := x
	x = clampf(x+v*STEP,-.885,.885)
	if absf(x)>=.884:
		v *= -.24
	rotation += (x-old)*6.1
	swing = lerpf(swing,(old-x)*8.,STEP*10.)
	if aligned() and absf(v)<.20:
		_timer += STEP
	else:
		_timer = 0.
	amount = clampf(_timer/.29,.0,1.)
	if _timer>.29:
		_land(true)


func _timing(axis: float, lift: bool) -> void:
	if lift and kind!="music":
		_land(aligned())
		return
	var pace := 2.27
	match kind:
		"stamp": pace = 2.44
		"punch": pace = 2.72
		"pin": pace = 1.92
		"scoop": pace = 2.19
		"music": pace = 3.18+count*.12
		"seal": pace = 2.11
	if assisted:
		pace *= .65
	rotation+=STEP*(pace+axis*.81)
	x = -.84*cos(rotation)*_sign
	y = sin(rotation)*.39 if kind=="scoop" else .0
	amount = fposmod(rotation,TAU)/TAU
	if _pointer:
		if kind!="music":
			x = clampf(_drag.x,-.88,.88)
		else:
			x = -.84*cos(rotation)
	if _tap or lift or (assisted and pressed and aligned()):
		_land(aligned())


func _aim(axis: float, lift: bool) -> void:
	var pace := 1.79 if kind=="pay" else 2.07
	if kind=="throw":
		pace = 2.57
	if assisted:
		pace *= .66
	if _pointer or absf(axis)>.04:
		_latched = true
	if _latched:
		if not _pointer and lift:
			v = .0
		else:
			_move(axis,2.14,13.)
	else:
		rotation += pace*STEP
		x = -.78*cos(rotation)*_sign
	if _tap or lift or (assisted and pressed and aligned()):
		_flight_x = -.61 if kind=="throw" else .0
		_flight_to = x
		stage = "flight"
		age = .0


func _flight() -> void:
	var duration := .53 if kind!="pay" else .41
	amount = clampf(age/duration,.0,1.)
	x = lerpf(_flight_x,_flight_to,amount)
	if kind in ["pay","split"]:
		y = 4.*amount*(1.-amount)*.18
	else:
		y = 4.*amount*(1.-amount)
	rotation = amount*PI*.7 if kind=="throw" else .0
	if amount>=1.:
		_land(aligned())


func _lower() -> void:
	var down := clampf(age/.52,.0,1.)
	var up := clampf((age-.52)/.51,.0,1.)
	y = down-up
	speed += (-31.*swing-5.2*speed)*STEP
	swing+=speed*STEP
	if age>=.52 and not _latched:
		_latched = true
		success = aligned()
		event += 1
	if age>=1.03:
		_land(success)


func _fish(axis: float) -> void:
	if not _started:
		age=.0
		return
	var reel := pressed or axis>.4
	var pull := 2.7 if reel else -2.27
	if _pointer:
		pull = (_drag.y-x)*7.
	speed = lerpf(speed,pull,STEP*13.)
	x = clampf(x+speed*STEP,-.88,.88)
	target = .12+sin(age*3.15)*.129
	if aligned():
		amount = minf(1.,amount+STEP*1.37)
	else:
		amount = maxf(.0,amount-STEP*.105)
	if absf(x)>.83:
		_timer+=STEP
		if _timer>.55 and amount<.91:
			if reel and (assisted or _attempts>0):
				amount=minf(1.,amount+STEP*.52)
			else:
				_miss_float()
	else:
		_timer=.0
	swing = sin(age*3.8)*(.5-.38*amount)
	rotation+=STEP*(2.2 if reel else -.95)
	y = amount
	if amount>=1.:
		_land(true)


func _miss_float() -> void:
	_timer = .0
	_attempts += 1
	misses += 1
	event += 1
	if _attempts>=2:
		assisted = true
		width = .49
	x = -.22
	speed = .0


func _balance(axis: float) -> void:
	if not _started:
		age=.0
		return
	var restoring := .0 if not pressed and not assisted else -x*7.7
	var pulse := cos(age*4.86)*2.45+sin(age*2.3)*1.5
	if _pointer:
		axis = clampf((_drag.x-x)*4.4-speed*.63,-1.,1.)
	speed += (axis*6.9+pulse+restoring-speed*(4.45 if pressed else 2.8))*STEP
	x = clampf(x+speed*STEP,-.85,.85)
	if absf(x)>.775:
		speed*=-.35
		x*=.64
		misses+=1
		event+=1
		if misses>=2:
			assisted = true
			width = .39
	if aligned():
		amount+=STEP*.76
	else:
		amount=maxf(.0,amount-STEP*.092)
	swing = -.46*x
	y = .12*absf(sin(age*5.))
	if amount>=1.:
		_land(true)


func _catch(axis: float) -> void:
	if not _started:
		age=.0
		return
	if pressed or assisted:
		axis = clampf((target-x)*3.9-v*.6,-1.,1.)
	_move(axis,2.05,11.)
	y=1.-pow(clampf(age/(1.34 if assisted else 1.17),.0,1.),1.6)
	if y<=.0:
		_land(aligned())


func cursor() -> float:
	return x+sin(swing)*.39 if kind=="crane" else x


func aligned() -> bool:
	return absf(cursor()-target)<=width


func _land(good: bool) -> void:
	if stage=="land" or result:
		return
	success = good
	event += 1
	if not good:
		misses += 1
		_attempts += 1
	stage = "land"
	age = .0


func hint() -> String:
	if kind=="press" and aligned():
		return "Отпусти"
	if kind=="fish" and x>target+width:
		return "Ослабь леску"
	if kind in ["drive","cart"] and x<target-.28 and absf(v)<.1:
		return "Подкати"
	if kind=="crane" and stage=="winch":
		return "Поднимаем"
	if stage=="land" and not success:
		return "Ещё раз"
	return str(HELP.get(kind,"К цели"))


func report() -> Dictionary:
	return {"kind":kind,"step":count,"of":steps,"phase":stage,"done":result,"near":aligned(),
		"value":snappedf(cursor(),.001),"goal":snappedf(target,.001),"range":snappedf(width,.001),
		"x":snappedf(x,.001),"v":snappedf(v,.001),"hold":pressed,"time":snappedf(elapsed,.01),
		"misses":misses,"assisted":assisted,"amount":snappedf(amount,.01)}
