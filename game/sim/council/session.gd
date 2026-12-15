extends RefCounted

const Act := preload("res://sim/council/act.gd")
const Chair := preload("res://sim/council/chair.gd")
const Roofs := preload("res://sim/council/roofs.gd")
const Flash := preload("res://sim/council/flash.gd")
const Race := preload("res://sim/council/race.gd")
const Shift := preload("res://sim/council/shift.gd")
const Square := preload("res://sim/council/square.gd")
const Journal := preload("res://sim/council/journal.gd")
const Lines := preload("res://audio/drama.gd").LINES
const ROLES := {"chair":Chair,"roofs":Roofs,"flash":Flash,"race":Race,"shift":Shift,"square":Square}
const FIXED := 1./120.
const INTRO := {
	"chair":[["intro","smetanin",5.49],["seat","hero",2.22]],
	"roofs":[["rain","valentina",3.56],["tent","smetanin",4.79]],
	"flash":[["photo","olya",3.96],["frame","smetanin",3.94]],
	"race":[["race","smetanin",5.12]],
	"shift":[["city","olya",4.39],["motor","smetanin",4.17]],
	"square":[["stage","hero",2.54],["every","olya",3.46]]
}
const END := {
	"chair":[["fete","",3.21]],
	"race":[],
	"roofs":[], "flash":[], "shift":[],
	"crown":[["crown","olya",4.28],["name","sanya",2.57]],
	"home":[["home","valentina",3.83]], "returned":[["home","valentina",3.83]],
	"mayor":[["small","hero",3.69]], "parade":[["small","hero",3.69]]
}
var plan: Dictionary
var act: Act
var key := ""
var state := "opening"
var phase := .0
var clock := .0
var seconds := .0
var retry_count := 0
var intro := .0
var finale := .0
var done := false
var outcome := ""
var title := ""
var _stack := .0
var _events: Array[Dictionary] = []
var _script := []
var _cursor := 0
var _time := .0
var _duration := 2.
var _opening_cast: Array[String] = []


func _init(file: Dictionary) -> void:
	plan = file
	key = plan.key
	_begin({})
	title = plan.title
	var lines: Array = INTRO[key].duplicate(true)
	if key=="square":
		if int(plan.prior.parade)>0:
			lines.insert(1,["road_boss","valentina",5.081])
		# The town's biggest employer comes to the hearing in person. The
		# other custodians of this particular save take the floor in play.
		var sectors := {}
		for witness: Dictionary in plan.public:
			var speech: String = witness.voice
			if speech=="" or sectors.has(witness.kind) or _opening_cast.size()>=2:
				continue
			var track: Dictionary = Lines.get("hall_"+speech,{})
			lines.insert(lines.size()-1,[speech,witness.id,float(track.get("seconds",3.4))+.147])
			_opening_cast.append(speech)
			sectors[witness.kind] = true
	_film(lines,1.16)


func _begin(snapshot: Dictionary) -> void:
	act = ROLES[key].new()
	act.prepare(plan,retry_count,snapshot)


func _film(lines: Array, minimum: float) -> void:
	_script = lines
	_cursor = 0
	_time = .11
	_duration = .36
	for cue: Array in lines:
		_duration += float(cue[2])
	_duration = maxf(minimum,_duration)


func stage() -> float:
	return clampf(phase/_duration,.0,1.)


func _next(name: String) -> void:
	state = name
	phase = .0
	_events.append({"kind":"phase","at":act.hero,"text":name,"strength":1.,"id":""})


func _start() -> void:
	_next("live")
	_flush()
	act.reset_input()


func clear() -> void:
	act.reset_input()


func retry() -> void:
	if done or state=="ending":
		return
	var checkpoint := act.restart_point()
	retry_count += 1
	_begin(checkpoint)
	_events.clear()
	_start()


func press(button: String) -> void:
	if done:
		return
	match state:
		"opening":
			if phase>.37:
				_start()
		"live":
			act.press(button)
		"ending":
			if phase>1.29:
				_finish("won")


func _flush() -> void:
	if not act.queue.is_empty():
		_events.append_array(act.queue)
		act.queue.clear()


func take_events() -> Array[Dictionary]:
	var batch := _events
	_events = []
	return batch


func _take() -> void:
	if _cursor<_script.size() and phase>=_time:
		var cue: Array = _script[_cursor]
		_events.append({"kind":"voice","at":Vector3.ZERO,"text":cue[0],"strength":1.,"id":cue[1]})
		if act is Square and cue[0] in _opening_cast:
			act.heard(cue[0])
		_time += float(cue[2])
		_cursor += 1
	if state=="opening":
		intro = stage()
		if phase>=_duration:
			_start()
	elif state=="ending":
		finale = stage()
		if phase>=_duration:
			_finish("won")


func _finish(result: String) -> void:
	if done:
		return
	outcome = result
	_next("complete")
	done = true


func leave() -> void:
	_finish("won" if state=="ending" else ("lost" if state=="down" else "left"))


func _ending() -> void:
	if act.won:
		_next("ending")
		var chapter: String = act.verdict if act is Square else key
		if key=="square":
			title = Journal.FINALS[chapter][0]
		var lines: Array = END.get(chapter,[])
		_film(lines,3.7 if key=="square" else 2.52)
	else:
		_next("down")
		act.say("lost","smetanin")
		_flush()


func tick(delta: float, motion: Vector2, primary: bool, secondary: bool) -> void:
	_stack += clampf(delta,.0,.24)
	while _stack+.0000001>=FIXED and not done:
		_stack -= FIXED
		var dt := FIXED
		phase += dt
		clock += dt
		if state=="down":
			continue
		if state in ["opening","ending"]:
			_take()
			continue
		if act.started:
			seconds += dt
		act.animate(dt,motion,primary,secondary)
		_flush()
		if act.complete:
			_ending()


func result() -> Dictionary:
	var data := act.result()
	data.outcome = outcome if done else ("won" if state=="ending" else "left")
	data.seconds = seconds
	return data

