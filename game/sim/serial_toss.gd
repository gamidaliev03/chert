extends RefCounted

# Local pier coordinates, camera looking down +Z. The same equations drive
# the flight, the practice guide and the swept check against the three posts.
const Ledger := preload("res://sim/ledger.gd")
const G := 9.81
const WATER := -.54
const TIP := WATER + .92
const GRIP := Vector3(-.27, 1.29, .44)
const BUOYS := [Vector2(1.83, 5.49), Vector2(-.14, 7.79), Vector2(-2.46, 10.13)]
const STAKE := 750
const CASHIER := "quay_contest"
const TRIES := 3
const LIMIT := .56
const OPEN := .365
const EDGE := .622

var ledger: Ledger
var book: Dictionary
var stage := ""
var yaw := 0.
var clock := 0.
var force := .53
var wind := 0.
var flight := 0.
var linger := 0.
var pulling := false
var pull_time := 0.
var position := GRIP
var velocity := Vector3.ZERO
var spin := 0.
var wet := false
var hit := -1
var touched := -1
var shots := []
var score := 0
var prize := 0
var record := false
var line := ""


func _init(bank: Ledger) -> void:
	ledger = bank
	book = bank.state.get_or_add("quay_contest", {"best": 0, "paid": false, "rounds": 0, "trio": false})
	bank.state.wallets.get_or_add(CASHIER, STAKE)


func start() -> void:
	if stage not in ["", "over"]:
		return
	shots.clear()
	clock = 0.
	score = 0
	prize = 0
	record = false
	yaw = 0.
	_next()


func stop() -> void:
	stage = ""
	pulling = false


func _next() -> void:
	stage = "aim"
	line = ""
	linger = 0.
	flight = 0.
	force = .53
	pulling = false
	wet = false
	spin = .0
	hit = -1
	touched = -1
	var attempt := int(book.rounds) * TRIES + shots.size()
	wind = sin(float(attempt) * 2.7) * .42
	position = GRIP


func buoy(index: int, time: float) -> Vector3:
	var center: Vector2 = BUOYS[index]
	var oscillation := sin(time * (.91 + .11 * index) + .66 * index)
	var lateral := (.11 + .1 * index) * oscillation
	return Vector3(center.x + lateral, WATER + .036 * sin(time * 2.6 + index), center.y + .07 * oscillation)


func pull() -> bool:
	if stage != "aim" or pulling:
		return false
	pulling = true
	pull_time = 0.
	force = 0.
	return true


func throw_velocity() -> Vector3:
	var run := 4.05 + force * 6.73
	return Vector3(-sin(yaw) * run, 2.50 + force * 1.80, cos(yaw) * run)


func release() -> bool:
	if stage != "aim" or not pulling:
		return false
	pulling = false
	stage = "flight"
	position = GRIP
	velocity = throw_velocity()
	return true


func guide_time() -> float:
	var vertical := throw_velocity().y
	return (vertical + sqrt(vertical * vertical + 2. * G * (GRIP.y - TIP))) / G


func guide_point(fraction: float) -> Vector3:
	var time := guide_time() * fraction
	return GRIP + throw_velocity() * time + Vector3(wind, -G, 0.) * (.5 * time * time)


func tick(seconds: float) -> void:
	# Fixed upper bound for the continuous collision check on slow frames.
	if seconds <= 0. or not is_finite(seconds) or stage in ["", "over"]:
		return
	var left := minf(2.0, seconds)
	while left > .000001 and stage != "over":
		var step := minf(.016, left)
		left -= step
		clock += step
		match stage:
			"aim":
				if pulling:
					pull_time += step
					force = pingpong(pull_time * .74, 1.)
			"flight":
				_throw(step)
			"hit", "splash":
				linger += step
				if stage == "hit":
					var target := buoy(hit, clock) + Vector3.UP * .23
					position = position.lerp(target, minf(1., step * 10.))
					spin += 2.3 * step
				else:
					position += velocity * step
					position.y = WATER + .056 + sin(linger * 12.) * .08 * exp(-2. * linger)
					velocity *= exp(-3. * step)
					spin += 1.2 * step
				if linger >= 1.26:
					if shots.size() == TRIES:
						_complete()
					else:
						_next()


func _throw(step: float) -> void:
	var last := position
	var accel := Vector3(wind, -G, 0.)
	position += velocity * step + accel * (.5 * step * step)
	velocity += accel * step
	flight += step
	spin += step * 7.6
	if velocity.y >= 0.:
		return
	if touched == -1:
		for i in BUOYS.size():
			var post := buoy(i, clock)
			var top := post.y + .92
			var earlier := buoy(i, clock - step).y + .92
			if last.y < earlier or position.y > top:
				continue
			var t := (last.y - earlier) / maxf(.0001, last.y - earlier - (position.y - top))
			var d := last.lerp(position, t) - post
			d.y = 0.
			if d.length() <= OPEN:
				_catch(i)
				return
			if d.length() < EDGE:
				# Outer rubber glances off the cap. A near miss cannot
				# fall straight through the post or score on a later frame.
				touched = i
				velocity = velocity.bounce((d.normalized() + Vector3.UP * .42).normalized()) * .39
				velocity.y = maxf(.9, absf(velocity.y) * .6)
				break
	if position.y <= WATER + .045:
		position.y = WATER + .045
		velocity.y = 0.
		velocity *= .46
		stage = "splash"
		wet = true
		shots.append(-1)
		line = "Обод задел штырь. Опять мимо!" if touched >= 0 else _miss()


func _catch(index: int) -> void:
	hit = index
	stage = "hit"
	score += index + 1
	shots.append(index)
	line = ["+1   Хоть один теперь на круге.", "+2   Середина. Как твои оценки.", "+3   Наконец догнал проценты!"][index]
	if shots.size() == TRIES and shots.has(0) and shots.has(1) and shots.has(2):
		score += 2
		line = "+2 за все три буйка. Ни одного родственника не забыл."


func _miss() -> String:
	if position.z < 4.86:
		return "Близко к берегу. Подержи подольше."
	if position.z > 10.66:
		return "Дальше только остров. Отпускай пораньше."
	return ["Рыбаки передали спасибо.", "Сом попросил снять с него круг.", "Возьмём с моря расписку."][shots.size() - 1]


func _complete() -> void:
	if stage == "over" or shots.size() != TRIES:
		return
	stage = "over"
	book.rounds = int(book.rounds) + 1
	record = score > int(book.best)
	book.best = maxi(int(book.best), score)
	if shots.has(0) and shots.has(1) and shots.has(2):
		book.trio = true
	if score >= 5 and not book.paid and ledger.transfer(CASHIER, "hero", STAKE, "throwing_prize"):
		book.paid = true
		prize = STAKE

