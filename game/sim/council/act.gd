extends RefCounted

# The six set pieces share a small input vocabulary. Their actual movement,
# collisions and scoring stay local to each set, without a Godot scene tree.
var plan: Dictionary
var queue: Array[Dictionary] = []
var clock := .0
var age := .0
var started := false
var easy := false
var hard := false
var retries := 0
var primary := false
var secondary := false
var tap := false
var flick := false
var stick := Vector2.ZERO
var neutral := .0
var holding := .0
var primary_cd := .0
var secondary_cd := .0
var action := .0
var upset := .0
var complete := false
var won := false
var score := 0
var stars := 0
var good := 0
var greedy := 0
var errors := 0
var keep := false
var rounds := 0
var goal := 0
var ttl := .0
var limit := .0
var line := ""
var icon := "star"
var label := ""
var tool := "hand"
var other := "brake"
var help := ""
var aim := Vector2.ZERO
var target := Vector3.ZERO
var cursor := Vector3.ZERO
var hero := Vector3.ZERO
var official := Vector3.ZERO


func prepare(file: Dictionary, attempt: int, checkpoint: Dictionary = {}) -> void:
	plan = file
	retries = attempt
	hard = file.hard and retries==0
	easy = file.easy or retries>=2
	start(checkpoint)


func start(_checkpoint: Dictionary) -> void:
	pass


func restart_point() -> Dictionary:
	return {}


func press(button: String) -> void:
	if button=="main":
		tap = true
	elif button=="side":
		flick = true


func animate(dt: float, direction: Vector2, fire: bool, assist: bool) -> void:
	if complete:
		return
	clock += dt
	stick = direction.limit_length(1.)
	primary = fire or tap
	secondary = assist or flick
	if stick.length()>.14:
		neutral = .0
	else:
		neutral += dt
	holding = holding+dt if primary else .0
	primary_cd = maxf(.0,primary_cd-dt)
	secondary_cd = maxf(.0,secondary_cd-dt)
	action = maxf(.0,action-dt)
	upset = maxf(.0,upset-dt)
	if not started and (primary or secondary or stick.length()>.15):
		started = true
	if started:
		age += dt
	step(dt)
	tap = false
	flick = false


func step(_dt: float) -> void:
	pass


func reset_input() -> void:
	tap = false
	flick = false
	primary = false
	secondary = false
	stick = Vector2.ZERO
	holding = .0
	neutral = .0


func emit(kind: String, at: Vector3 = Vector3.ZERO, text := "", level := 1., id := "") -> void:
	queue.append({"kind":kind,"at":at,"text":text,"strength":level,"id":id})


func say(voice: String, who: String) -> void:
	emit("voice",Vector3.ZERO,voice,1.,who)


func win(rank: int) -> void:
	if complete:
		return
	complete = true
	won = true
	stars = clampi(rank,1,3)
	emit("win",hero)


func lose(title: String) -> void:
	if complete:
		return
	complete = true
	won = false
	line = title
	emit("lost",hero,title)


func result() -> Dictionary:
	return {"score":maxi(0,score-75*retries),"stars":stars,"public":good,"private":greedy,"keep":keep,
		"errors":errors,"rounds":rounds,"retries":retries,"seconds":age}


func progress() -> float:
	return clampf(float(good+greedy)/maxf(1.,float(goal)),.0,1.)


func ready() -> bool:
	return primary_cd<=.0 and started


func snapshot() -> Dictionary:
	return {"player":[hero.x,hero.y,hero.z],"aim":[aim.x,aim.y],"cursor":[cursor.x,cursor.y,cursor.z],
		"target":[target.x,target.y,target.z],"prompt":line,"icon":icon,"started":started,
		"progress":progress(),"remaining":ttl,"time":age,"goal":goal,"ready":ready()}
