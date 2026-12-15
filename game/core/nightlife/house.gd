extends "turn.gd"
const Poker:=preload("river.gd")
const BETS:=[0,25,50,100,250,500]
const WHEEL:=[0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
const RED:=[1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]
const FIELDS:=["Красное","Чёрное","Чётное","Нечётное","1 – 12","13 – 24","25 – 36","Число"]
const FACTORS:=[2,2,2,2,3,3,3,36]
const ICONS:=["Чай","Рыба","Колокол","Звезда"]
const AWARDS:=[6,12,18,60]
# Ten real stops on each drum. Matches the four-symbol local machine.
const STRIP:=[0,2,1,0,3,1,0,2,0,1]
const END_ROLL:=3.746
const DURATION:=2.94
var bet_idx:=2
var bet:int:
	get: return BETS[bet_idx]
var paid:=0
var prize:=0
var factor:=0
var net:=0
var stopped:=false
var mode:=""
var playing:=false
var at:=.0
var win:=false
var split:=false
var folded:=false
var rival_folded:=false
var waiting:=false
var cards:=Poker.new()
var number:=7
var field:=0
var lens:=false
var index:=0
var sectors:=0
var wheel:=.0
var start_angle:=.0
var marble:=.0
var radius:=.458
var elevation:=.0
var final_angle:=.0
var reels:=[.0,3.,6.]
var old:=[]
var stops:=[]
var symbols:=[0,0,0]
var levers:=.0
var dial:=.0
var _settled:=false
var _tick:=0
var _reel_sounds:=[]
var _data:={}
var _result:=""


func open() -> void:
	bet_idx=int(book.memory.get("bet",2))
	if bet>book.balance:
		bet_idx=1 if book.balance>=BETS[1] else 0
	super.open()


func preview() -> void:
	status=""
	_heading()
	instruction="Игровые рубли" if bet else "Пробная партия без списаний"
	if id=="roulette":
		instruction="Выбери поле или число" if bet else "Проба без ставки  ·  выбери поле"
	if id=="poker":
		instruction="Холдем с Тимуром" if bet else "Тренировка с Тимуром"
	if id=="slots":
		instruction="Три одинаковых дают выигрыш" if bet else "Пробное вращение"
	badge="%d ₽"%bet if bet else "Проба"


func field_name() -> String:
	return FIELDS[field] if field!=7 else "№ %d"%number


func _heading() -> void:
	match id:
		"roulette":
			heading="%s  ×%d"%[field_name(),FACTORS[field]]
		"slots":
			heading="Золотой карась"
		"poker":
			heading="Покер"


func change(dir:int) -> void:
	if phase=="play":
		return
	bet_idx=posmod(bet_idx+dir,BETS.size())
	book.memory.bet=bet_idx
	phase="ready"
	flash=.0
	preview()
	book.cue("chip")


func select(which:int) -> void:
	if id!="roulette" or phase=="play":
		return
	if which>=8:
		number=clampi(which-8,0,36)
		field=7
		lens=false
	else:
		field=posmod(which,8)
		lens=field==7
	phase="ready"
	flash=.0
	preview()
	book.cue("chip")


func extra(key:String) -> void:
	if id!="roulette":
		return
	if key.begins_with("field_"):
		select(int(key.trim_prefix("field_")))
	elif key.begins_with("num_"):
		select(8+int(key.trim_prefix("num_")))
	elif key in ["down","up","secondary","third"]:
		var step:=1 if key in ["down","secondary"] else -1
		if lens and key in ["up","down"]:
			number=posmod(number+step,37)
			_heading()
			book.cue("tick")
		else:
			select(posmod(field+step,FIELDS.size()))


func _possible(cost:int,return_max:int) -> bool:
	return cost<=book.balance and return_max<=book.bank+cost


func _stake(amount:int) -> bool:
	if not amount:
		return true
	if book.pay(-amount,id):
		paid+=amount
		return true
	say("Касса закрыта",true)
	book.cue("no")
	return false


func start() -> void:
	if phase=="play":
		return
	var cap:=int(FACTORS[field]) if id=="roulette" else 60 if id=="slots" else 2
	if not _possible(bet,bet*cap):
		say("Не хватает ₽  ·  уменьши ставку" if bet>book.balance else "В кассе мало ₽  ·  уменьши ставку",true,2.)
		book.cue("no")
		return
	paid=0
	if not _stake(bet):
		return
	prize=0
	_settled=false
	stopped=false
	lens=false
	win=false
	split=false
	folded=false
	rival_folded=false
	waiting=false
	_data={}
	_result=""
	super.start()


func begin() -> void:
	_tick=-1
	at=.0
	badge="В игре  %d ₽"%paid if paid else "Проба"
	instruction=""
	playing=true
	match id:
		"poker":
			cards.new_hand(book.rng,bet,int(book.memory.get("bluffs",0)))
			mode="deal"
			_deal()
		"roulette":
			index=book.rng.randi_range(0,36)
			start_angle=wheel
			final_angle=wheel+TAU*book.rng.randf_range(1.08,1.61)
			# Mesh sectors point along +Z at angle zero. Both motions end at
			# their exact relative pocket, independent of skipped frame times.
			sectors=book.rng.randi_range(4,6)
			marble=final_angle+TAU*index/37.+TAU*sectors
			angle_from=marble+book.rng.randf_range(-.43,.43)
			mode="wheel"
			book.cue("roll")
		"slots":
			old=reels.duplicate()
			stops=[]
			_reel_sounds=[]
			for i in 3:
				var target:=book.rng.randi_range(0,9)
				symbols[i]=STRIP[target]
				stops.append(float(target)+10.*(3+i))
				_reel_sounds.append(false)
			mode="reels"
			book.cue("lever")


var angle_from:=.0


func idle(dt:float) -> void:
	if phase=="ready" and id=="roulette":
		wheel=fposmod(wheel+dt*.25,TAU)
		marble=wheel+TAU*index/37.
		radius=.315
		elevation=.0
	levers=move_toward(levers,.0,dt*5.)


static func wins(choice:int,slot:int,specific:int) -> bool:
	if choice==7:
		return slot==specific
	if slot==0:
		return false
	match choice:
		0:return slot in RED
		1:return slot not in RED
		2:return slot%2==0
		3:return slot%2==1
		4:return slot<=12
		5:return slot>=13 and slot<=24
		6:return slot>=25
	return false


func _wheel_roll() -> void:
	progress=clampf(at/END_ROLL,.0,1.)
	wheel=lerpf(start_angle,final_angle,1.-pow(1.-progress,1.986))
	var lock:=smoothstep(.688,.94,progress)
	var remain:=1.-progress
	var target:=final_angle+TAU*float(index)/37.
	marble=lerpf(target,angle_from,pow(remain,2.016))
	marble=lerpf(marble,wheel+TAU*float(index)/37.+sin(progress*146.)*(1.-lock)*.204,lock)
	radius=.463-.148*smoothstep(.487,.92,progress)+.014*absf(sin(at*39.))*(1.-lock)*smoothstep(.45,.67,progress)
	elevation=.047*(1.-smoothstep(.528,.92,progress))+.037*absf(sin(39.*at))*sin(PI*lock)
	var tick:=floori((wheel-marble)*37./TAU)
	if tick!=_tick and progress>.46:
		book.cue("chip",1.14-.37*progress,.52)
		_tick=tick
	if progress>=1.:
		var landed:int=WHEEL[index]
		win=wins(field,landed,number)
		factor=FACTORS[field] if win else 0
		_result="№ %d  ·  %s"%[landed,"красное" if landed in RED else "ноль" if landed==0 else "чёрное"]
		_data={"ball":landed,"field":field_name(),"multiplier":factor}
		_credit(factor*bet)


func _drum_roll() -> void:
	progress=clampf(at/DURATION,.0,1.)
	levers=sin(PI*minf(1.,at/.48))
	var knocked:=0
	for i in 3:
		var a:=clampf((at-.11-.084*i)/(1.73+.432*i),.0,1.)
		var t:=1.-pow(1.-a,1.745)
		var recoil:=sin((a-.886)*55.)*smoothstep(.885,.918,a)*(1.-a)*2.12
		reels[i]=lerpf(old[i],stops[i],t)+recoil
		if a==1.:
			knocked+=1
			if not _reel_sounds[i]:
				book.cue("lever",1.+.09*i,.69)
				_reel_sounds[i]=true
	var tick:=floori(float(reels[2])*.55)
	if tick!=_tick and knocked<3:
		book.cue("tick",1.-.21*progress,.46)
		_tick=tick
	if progress>=1.:
		win=symbols[0]==symbols[1] and symbols[1]==symbols[2]
		factor=AWARDS[symbols[0]] if win else 0
		for i in 3:
			reels[i]=fposmod(stops[i],10.)
		_result=("%s  ·  %s  ·  %s"%[ICONS[symbols[0]],ICONS[symbols[1]],ICONS[symbols[2]]])
		_data={"symbols":symbols.duplicate(),"multiplier":factor}
		_credit(factor*bet)


func _deal() -> void:
	mode="deal"
	waiting=false
	playing=true
	at=.0
	progress=-1.
	dial=.0
	heading=Poker.STREETS[cards.street]
	instruction=""
	badge="Банк  %d ₽"%cards.pot if bet else "Проба"
	book.cue("deal")


func _can_raise() -> bool:
	return _possible(bet,cards.pot+bet*2)


func _dealing() -> void:
	var duration:=.784 if cards.street==0 else .662 if cards.street==1 else .448
	dial=minf(1.,at/duration)
	if dial<1.:
		return
	playing=false
	waiting=true
	mode="choose"
	instruction=cards.tell
	if cards.wager:
		instruction="Тимур поднял на %d ₽"%bet if bet else "Тимур поднял"
	heading=cards.evaluation.name
	badge="Банк  %d ₽"%cards.pot if bet else "Проба"


func action(key:String) -> void:
	if id!="poker" or not waiting or _settled:
		return
	if key in ["third","down"]:
		_fold()
		return
	if key not in ["secondary","up","accept"]:
		return
	var push:bool=key!="accept"
	if push and cards.wager:
		push=false
	if (push or cards.wager) and not _can_raise():
		say("Поднять ставку не выйдет",true)
		return
	if push or cards.wager:
		if not _stake(bet):
			return
		cards.stake+=bet
		cards.pot+=bet*2
		book.cue("chip")
		badge="Банк  %d ₽"%cards.pot if bet else "Проба"
	if push:
		cards.bluff=cards.evaluation.rank==0
		rival_folded=cards.yields(book.rng)
		if cards.bluff and not rival_folded:
			book.memory.bluffs=mini(7,cards.seen+1)
		if rival_folded:
			cards.pot-=bet
			win=true
			_result="Тимур спасовал"
			_showdown(false)
			return
		say("Тимур уравнял",false,1.)
	if cards.street==3:
		win=cards.evaluation.score>cards.rival_evaluation.score
		split=cards.evaluation.score==cards.rival_evaluation.score
		_result="%s  ·  %s"%[cards.evaluation.name,cards.rival_evaluation.name]
		_showdown(true)
		return
	cards.street+=1
	cards.assess(book.rng,_can_raise())
	_deal()


func _fold() -> void:
	if _settled or mode=="show":
		return
	folded=true
	cards.folded=true
	_result="Пас"
	_showdown(false)


func _showdown(reveal:bool) -> void:
	waiting=false
	mode="show"
	cards.revealed=reveal
	at=.0
	dial=.0
	playing=true
	progress=-1.
	instruction=""
	heading="Вскрытие" if reveal else _result
	book.cue("deal")


func _pay_cards() -> void:
	dial=1.
	_data={"hand":cards.hand.duplicate(),"board":cards.board.slice(0,cards.shown),
		"rival":cards.other.duplicate() if cards.revealed else [],"rank":cards.evaluation.name,
		"rival_rank":cards.rival_evaluation.name if cards.revealed else "","bluff":cards.bluff,
		"fold":folded,"rival_fold":rival_folded,"split":split,"pot":cards.pot}
	_credit(cards.pot if win else cards.pot/2 if split else 0)


func _credit(amount:int) -> void:
	if _settled:
		return
	_settled=true
	var accepted:=book.pay(amount,id)
	prize=amount if accepted else 0
	net=prize-paid
	playing=false
	waiting=false
	stopped=true
	mode="end"
	_data.stake=paid
	_data.payout=prize
	_data.practice=bet==0
	var label:="Проба" if bet==0 else "%+d ₽"%net if net!=0 else "0 ₽"
	if not accepted:
		_data.unpaid=amount
		label="Касса не выдала %d ₽"%amount
	heading=Listings.POSTERS[id][2]
	badge="Проба" if not bet else "Ставка  %d ₽"%paid
	var details:=_result+"   ·   "+label
	var result:="won" if win else "draw" if split else "lost"
	if not accepted:
		result="lost"
	finish(result,100 if win else 50 if split else 0,id,details,4 if id=="poker" else 2,_data)


func tick(dt:float,_motion:Vector2,_held:Dictionary) -> void:
	at+=dt
	match mode:
		"wheel": _wheel_roll()
		"reels": _drum_roll()
		"deal": _dealing()
		"show":
			dial=minf(1.,at/.525)
			if at>.698:
				_pay_cards()


func separate() -> bool:
	if phase=="play" and not _settled:
		match id:
			"roulette":
				at=END_ROLL
				_wheel_roll()
			"slots":
				at=DURATION
				_drum_roll()
			"poker":
				if mode!="show":
					_fold()
				_pay_cards()
	return true


func actions() -> Array:
	if phase=="play":
		if id=="poker" and waiting:
			var result:=[button("third","Пас")]
			var call:="Уравнять" if cards.wager else "Вскрыть" if cards.street==3 else "Чек"
			if cards.wager and bet:
				call+=" %d"%bet
			result.append(button("accept",call,true))
			if not cards.wager and _can_raise():
				result.append(button("secondary","Поднять %d"%bet if bet else "Поднять"))
			return result
		return []
	var go:="Крутить" if id!="poker" else "Раздать"
	return [button("left","−"),button("accept",go+"  ·  "+("%d ₽"%bet if bet else "проба"),true),button("right","+")]


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"bet":bet,"paid":paid,"prize":prize,"mode":mode,"bank":book.bank,
		"balance":book.balance,"field":field,"number":number,"waiting":waiting})
	if id=="poker":
		data.merge({"hand":cards.hand.duplicate(),"board":cards.board.slice(0,cards.shown),
			"street":cards.street,"pot":cards.pot,"revealed":cards.revealed})
	if phase=="result":
		data.details=_data.duplicate(true)
	return data

