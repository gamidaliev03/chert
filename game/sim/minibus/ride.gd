extends RefCounted

## A ride is a closed transaction. The host receives a single receipt when
## the doors open. Once a wallet starts hopping a pause cannot erase the risk.
const Party:=preload("party.gd")
const Game:=preload("challenge.gd")
const CHATS:=["seat","punch","nap","song","lens_f"]
const GIVE:=["gift","nap","song","band","stop"]
var party:Party
var mode:="intro"
var age:=.0
var life:=.0
var paused:=false
var choices:=0
var selected:=0
var bay:=0.
var cross:=.0
var start:=.0
var end:=.0
var span:=.0
var pace:=.0
var waiting:=""
var outcome:=""
var view:Game
var events:Array[Dictionary]=[]
var delivery:=""
var parcel:=""
var receipt:={}
var help_is_on:=false
var reduced:=false
var _closed:=false
var _last:=0
var memory:=""
var _recalled:={}


func _init(options:Dictionary={}, town:Dictionary={}, quiet:=false) -> void:
	party=Party.new(options,town)
	if party.people.size()!=5:
		_closed=true
		mode="unavailable"
		return
	reduced=quiet
	help_is_on=party.easy
	_emit("voice","return" if party.visit>0 else "intro")
	_emit("cue","door")


func _emit(event:String, value:="") -> void:
	events.append({"event":event,"value":value})


func _state(value:String) -> void:
	mode=value
	age=.0
	_emit("screen",value)
	memory=""
	if mode=="aisle" and not _recalled.has(selected):
		memory=str(party.people[selected].remember)
		if not memory.is_empty():
			_recalled[selected]=true
			_emit("memory")


func can_leave() -> bool:
	return party.deeds.is_empty() and outcome.is_empty()


func committed() -> bool:
	return mode in ["caught","duel","return","exit","slip"] or (mode=="play" and view!=null and view.kind in ["wallet","fight"])


func pause(on:=true) -> void:
	if _closed or mode=="slip" or paused==on:
		return
	if view and view.held:
		view.held=false
	paused=on
	choices=0
	_emit("paused","on" if on else "off")


func _choose_pause(index:int) -> void:
	if index==1:
		help_is_on=not help_is_on
		if view:
			view.assist(help_is_on)
		_emit("cue","click")
		return
	if index==2 and not committed():
		pause(false)
		if can_leave():
			_finish("left")
		else:
			_leave("arrived")
		return
	pause(false)


func _begin_walk(next:int, action:="") -> void:
	waiting=action
	selected=clampi(next,0,4)
	if absf(bay-selected)<.02:
		bay=float(selected)
		_settle()
		return
	start=bay
	end=float(selected)
	span=.53+absf(start-end)*.44
	if reduced:
		span*=.72
	_last=-1
	_state("walk")


func _settle() -> void:
	cross=.0
	pace=.0
	var requested:=waiting
	waiting=""
	match requested:
		"help":_help()
		"risk":_risk()
		_:
			_state("aisle")


func _help() -> void:
	if party.can_present(selected):
		party.present(selected)
		_state("present")
		_emit("cue","photo")
	elif party.helped.size()==5:
		_leave("arrived")
	elif selected!=party.helped.size():
		_begin_walk(party.helped.size(),"help")
	else:
		_play(Party.TASKS[selected])


func _risk() -> void:
	if party.available(selected):
		_state("offer")
		_emit("cue","croak")
	else:
		_emit("toast","Эта квакушка уже сыграла")
		_emit("cue","click")


func pass_time()->float:
	return (2.19 if selected==4 else 1.174)*(.675 if reduced else 1.)


func _start_task()->void:
	_state("play")
	var voice:String="lens_m" if selected==4 and not party.people[4].woman else CHATS[selected]
	_emit("voice",voice)
	_emit("cue","clip")


func _play(kind:String) -> void:
	view=Game.new(kind,party.token+selected,help_is_on)
	if kind in Party.TASKS:
		if not parcel.is_empty() and selected in [1,2,3,4]:
			_state("give")
			_emit("cue","wood" if selected==1 else "clip")
		else:
			_start_task()
		return
	_state("play")
	if kind=="wallet":
		party.admit(selected)
		_emit("cue","sprout")
	elif kind=="fight":
		_emit("voice","fight")


func command(code:String, on:=true) -> void:
	if _closed or code.is_empty():
		return
	if not on:
		if mode=="play" and not paused and view:
			view.button(code,false)
		return
	if paused:
		if code in ["resume","pause","back"]:
			pause(false)
		elif code=="easy":
			_choose_pause(1)
		elif code=="leave":
			_choose_pause(2)
		elif code in ["up","down","left","right"]:
			choices=posmod(choices+(-1 if code in ["left","up"] else 1),2 if committed() else 3)
			_emit("cue","click")
		elif code=="act":
			_choose_pause(choices)
		return
	if mode=="slip":
		if code in ["act","pause","back","exit"] and age>.22:
			_finish(outcome)
		return
	if code=="easy":
		_choose_pause(1)
		_emit("toast","С подсказкой" if help_is_on else "Своими силами")
		return
	if code=="pause":
		pause(true)
		return
	if code=="back":
		if mode=="offer":
			_state("aisle")
			_emit("cue","click")
		elif mode in ["give","play"] and not committed():
			view=null
			_state("aisle")
			_emit("cue","click")
		else:
			pause(true)
		return
	if mode=="intro":
		if code in ["act","exit"] or code.begins_with("seat"):
			_state("aisle")
			if code=="act":
				return
		else:
			return
	if mode=="aisle":
		if code=="exit":
			_leave("arrived")
		elif code=="act":
			_help()
		elif code=="risk":
			_risk()
		elif code.begins_with("seat"):
			_begin_walk(clampi(int(code.trim_prefix("seat")),0,4))
		elif code in ["right","up","left","down"]:
			_begin_walk(posmod(selected+(1 if code in ["right","up"] else -1),5))
		return
	if mode=="walk":
		if code=="act":
			waiting="help"
		elif code=="risk":
			waiting="risk"
		elif code=="exit":
			waiting="exit"
		return
	if mode=="offer":
		if code=="act":
			_play("wallet")
		elif code in ["risk","exit","left","right"]:
			_state("aisle")
		return
	if mode=="play":
		if code in ["left","act","right"]:
			view.button(code,true)
			_deliver()
		return
	if mode=="exit" and code=="act" and age>.36:
		_state("slip")


func _advance_seat() -> void:
	view=null
	var next:=mini(party.helped.size(),4)
	if next!=selected and delivery=="help":
		_begin_walk(next)
	else:
		_state("aisle")
	delivery=""


func _deliver() -> void:
	if mode!="play" or not view:
		return
	for signal_name:String in view.signals:
		_emit("cue",signal_name)
	view.signals.clear()
	if not view.result:
		return
	if view.kind=="fight" and view.result<0:
		party.fight="lost"
		party.deeds.append({"id":party.victim,"kind":"lost"})
		_state("caught")
		delivery="jailed"
		_emit("voice","lost")
		return
	if view.kind=="wallet" and view.result<0:
		delivery=party.notice(selected)
		_state("caught")
		var woman:=bool(party.people[selected].woman)
		if delivery=="reported":
			_emit("voice","call" if woman else "call_m")
		else:
			_emit("voice","dare_f" if woman else "dare")
		return
	if view.kind in ["fight","wallet"]:
		if view.kind=="fight":
			party.fight="won"
			party.deeds.append({"id":party.victim,"kind":"duel"})
		party.keep()
		delivery="wallet"
		_emit("voice","empty" if int(party.attempts.back().amount)==0 else "purse")
		_emit("cue","coin")
	else:
		party.assist(selected,view.quality())
		parcel=["pie","ticket","score","film","print"][selected]
		delivery="help"
		if selected in [0,3,4]:
			_emit("voice","picture" if selected==4 else GIVE[selected])
		_emit("cue","solve")
	_state("return")


func _leave(which:String) -> void:
	outcome=which
	view=null
	receipt=party.result(outcome)
	_state("exit")
	_emit("cue","brake")
	_emit("voice","stop" if which=="arrived" else ("report" if which=="reported" else "lost"))


func _finish(which:String) -> void:
	if _closed:
		return
	_closed=true
	if receipt.is_empty():
		receipt=party.result(which)
	_emit("finish",which)


func step(dt:float,axis:=.0,point:=INF) -> void:
	if paused or _closed or not is_finite(dt) or dt<=.0:
		return
	dt=minf(.16,dt)
	age+=dt
	life+=dt
	match mode:
		"intro":
			if age>=(1.06 if reduced else 2.81):
				_state("aisle")
		"walk":
			var f:=clampf(age/span,.0,1.)
			cross=smoothstep(.0,.26,f)*(1.-smoothstep(.74,1.,f))
			pace=smoothstep(.15,.85,f)
			bay=lerpf(start,end,pace)
			var foot:=floori(.05+absf(bay-start)*2.67)
			if foot!=_last:
				_last=foot
				_emit("cue","step")
			if age>=span:
				bay=end
				if waiting=="exit":
					waiting=""
					cross=.0
					_leave("arrived")
				else:
					_settle()
		"give":
			if age>=pass_time():
				parcel=""
				_start_task()
		"play":
			view.tick(dt,axis,point)
			_deliver()
		"caught":
			if age>=(1.12 if reduced else 1.86):
				if delivery=="fight":
					_play("fight")
				else:
					_leave(delivery)
		"return":
			if age>=(1.06 if reduced else 1.69):
				_advance_seat()
		"present":
			if age>=(1.285 if reduced else 2.178):
				parcel=""
				_state("aisle")
		"exit":
			if age>=(1.02 if reduced else 2.39):
				_state("slip")


func report() -> Dictionary:
	var roster:Dictionary=party.result("moving") if receipt.is_empty() else receipt.duplicate(true)
	roster.state=mode
	roster.age=age
	roster.active=not _closed
	roster.paused=paused
	roster.easy=help_is_on
	roster.seat=selected+1
	roster.person=party.people[selected].id if not party.people.is_empty() else ""
	roster.remember=memory if age<4. else ""
	roster.next=mini(party.helped.size()+1,6)
	roster.complete=party.helped.size()>=5
	roster.available=party.available(selected)
	roster.delivery=delivery
	roster.parcel=parcel
	roster.task=view.report() if view else {}
	roster.waiting=waiting
	return roster
