extends SceneTree

const Motion := preload("res://core/passage/motion.gd")
const Plan := preload("res://core/passage/plan.gd")
var failures := 0
var frames := 0
var actions := 0
var _by_kind := {}


func _initialize() -> void:
	for verb: String in Plan.CARDS:
		var item := Plan._option(Plan.CARDS[verb],verb,"")
		_case(item)
	for id: String in Plan.LOCATIONS:
		_case(Plan._option([id,Plan.LOCATIONS[id],"route",1,0],id,""))
	_miss()
	print("Катер · %d вариантов · %d механик · %d кадров" % [actions,_by_kind.size(),frames])
	print("Время самой длинной попытки ",_by_kind)
	quit(failures)


func _case(item: Dictionary) -> void:
	if not Motion.HELP.has(item.kind) or not Motion.PRESS.has(item.kind):
		_error("Нет подсказки "+str(item))
	for fps: int in [23,60,117]:
		for touch in [false,true]:
			for assist in [false,true]:
				var trial := Motion.new()
				trial.setup(item,assist)
				var attempts := 0
				for frame in 21*fps:
					frames+=1
					var move := drive(trial,touch)
					var was := trial.pressed
					var hold := move.y>.5
					if hold and not was:
						attempts+=1
					trial.button(hold)
					trial.tick(1./fps,move.x,drag(trial,frame) if touch else Vector2.INF)
					if not is_finite(trial.x+trial.y+trial.v+trial.elapsed+trial.amount):
						_error("Числа на столе "+item.verb)
						break
					if trial.result:
						break
				actions+=1
				_by_kind[trial.kind] = snappedf(maxf(trial.elapsed,float(_by_kind.get(trial.kind,0.))),.01)
				if not trial.result or trial.count!=trial.steps:
					_error("%s · %d · %s · %s · %d нажатий · %s" % [item.verb,fps,touch,assist,attempts,trial.report()])
					return
				var before := trial.report()
				trial.button(true)
				trial.tick(.5,1.)
				if before!=trial.report():
					_error("Замок финала "+item.verb)


func _miss() -> void:
	var crane := Motion.new()
	crane.setup(Plan._option(Plan.CARDS.play_crane,"play_crane",""))
	for i in 2:
		crane.button(true)
		crane.tick(.12,.0)
		crane.button(false)
		for _j in 16:
			crane.tick(.1,.0)
	if crane.result or crane.misses!=2 or not crane.assisted:
		_error("После двух промахов становится проще "+str(crane.report()))
	crane.setup(Plan._option(Plan.CARDS.play_crane,"play_crane",""))
	if crane.elapsed!=0. or crane.misses>0 or crane.assisted:
		_error("Повтор должен сбрасывать сложность")


static func drive(trial: Motion, touch := false) -> Vector2:
	if trial.stage!="run":
		return Vector2.ZERO
	if touch and trial.kind in ["pin","stamp","seal","split","pay","seats","punch","throw","slide","scoop","crane","catch","drive","cart"]:
		return Vector2.ZERO
	var turn := .0
	var action := false
	var error := trial.target-trial.cursor()
	if trial.kind in Motion.TIMING or trial.kind in Motion.TOSS:
		action = trial.aligned() and absf(error)<trial.width*.74
	elif trial.kind in ["cart","drive"]:
		if absf(error)>.157:
			turn = signf(error)
		elif absf(trial.v)>.20:
			action = true
	elif trial.kind=="fish":
		action = error>-.04
	elif trial.kind=="crane":
		turn = signf(error) if absf(error)>.13 else .0
		action = absf(error)<.145
	elif trial.kind=="press":
		action = trial.x<trial.target-.05
	elif trial.kind=="catch":
		turn = signf(error) if absf(error)>.082 else .0
	else:
		action = true
	return Vector2(turn,1. if action else .0)


static func drag(trial: Motion, frame: int) -> Vector2:
	if trial.stage!="run":
		return Vector2.INF
	if trial.kind in ["stamp","seal","punch","pin","scoop"]:
		if frame%13<8:
			return Vector2(trial.target,.0)
	elif trial.kind in ["throw","split","pay","seats","crane"]:
		if not trial.aligned() or absf(trial.v)>.18 or frame%10<5:
			return Vector2(trial.target,.0)
	elif trial.kind in ["slide","catch","drive","cart"]:
		return Vector2(trial.target,.0)
	return Vector2.INF


func _error(msg: String) -> void:
	failures+=1
	push_error(msg)
