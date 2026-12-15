extends RefCounted

const Senses := preload("res://sim/street_senses.gd")
const Witnesses := preload("res://sim/street_witnesses.gd")
const Motion := preload("res://core/street_motion.gd")
const Passing := preload("res://core/street_fruit.gd")
const Reach := preload("res://core/interaction_reach.gd")

# Animation, face and an optional sustained arm movement. Faces also work
# without a line of dialogue. Several people can react to a single event
# without a wall of simultaneous speech bubbles.
const EXPRESSIONS := {
	"car_bump": ["flinch", "alarm", "roll_off"],
	"passenger_stop": ["wave","alarm","shield"],
	"cart_bump": ["flinch", "alarm", "tumble"],
	"listen": ["", "curious", ""], "watch": ["", "curious", ""],
	"follow": ["", "anger", "signal"], "protest": ["shake", "anger", "halt"],
	"call": ["", "guard", "call"], "alert": ["", "alarm", "signal"],
	"warn": ["shake", "guard", "halt"], "brace": ["flinch", "alarm", "shield"],
	"recoil": ["flinch", "alarm", "shield"], "dodge": ["flinch", "alarm", "shield"],
	"inspect": ["nod", "curious", ""], "thank": ["wave", "kind", ""],
	"nod": ["nod", "relief", ""], "suspect": ["shake", "guard", ""],
	"shy": ["", "guard", ""], "amused": ["", "kind", "laugh"],
	"receive": ["", "curious", ""], "passing": ["", "curious", ""],
	"applaud": ["", "kind", "applaud"], "film": ["", "curious", "film"],
}
const MESSAGE := {
	"car_theft": ["Стой! Ключи-то мои!", "Эй, это чужая машина!", "А машина к хозяину вернулась?"],
	"theft": ["Эй, положи обратно!", "Ты у своих тащишь?", "Руки-то я твои помню."],
	"crash": ["Тише на повороте!", "Там все целы?", "Опять за руль?"],
	"help": ["Выручил, Тёма!", "Вот это по-соседски!", "Спасибо, что тогда помог."],
	"return": ["Ух, вернул! Спасибо.", "Всё на месте?", "Спасибо, что вернул."],
	"prank": ["Ты чего творишь?", "Ну и шуточки!", "Давай без фокусов сегодня."],
	"spill": ["По одному собирай!", "Смотри, покатилось!", "Крепче держи покупки."],
	"catch": ["", "", "Ещё пас?"],
	"near_miss": ["", "", "В этот раз объезжай, ладно?"]
}

var street
var game
var memory: Witnesses
var fruit: Passing
var active := {}
var _near := {}
var _forget := .0
var _traffic := .0
var _encounter := .0
var _seconds := .0
var _after := {}
var _next_remark := .0
var _crashed := false
var _bumped := false
var _last_trick := 0


func _init(source) -> void:
	street = source
	game = street.game
	memory = Witnesses.new(game.dinner.state)
	fruit = Passing.new(street)


func _usable(actor: Node3D, id: String) -> bool:
	return (is_instance_valid(actor) and not actor.is_queued_for_deletion() and actor.is_visible_in_tree()
		and not id.is_empty() and id != "hero" and actor.has_method("silent_reaction")
		and not street.friday.conflict.covers(id))


func _watchers() -> void:
	_near.clear()
	var hero: Vector3 = game.player.global_position
	for actor: Node3D in street.get_tree().get_nodes_in_group("conflict_residents"):
		if actor.is_queued_for_deletion() or not actor.is_visible_in_tree() or actor.global_position.distance_squared_to(hero) > 45. * 45.:
			continue
		var id := str(actor.get_meta("resident_id", ""))
		if _usable(actor, id):
			_near[id] = actor
	_forget = .34


func react(kind: String, at: Vector3, data: Dictionary) -> Array[String]:
	var direct: Array[String] = []
	if not Senses.INCIDENTS.has(kind) or not at.is_finite() or not street.friday.room.is_empty() or game.visit_was_inside:
		return direct
	var cue: Dictionary = Senses.INCIDENTS[kind]
	var owner := str(data.get("owner", ""))
	var hero: bool = str(data.get("culprit", "hero")) == "hero"
	var minute := int(street.friday.absolute_minute)
	var light := Senses.daylight(minute, game.raining)
	var quiet: bool = hero and game.player.crouched and kind in ["theft", "prank", "throw"]
	var loudness := clampf(float(data.get("loudness", 1.)), .0, 2.)
	var audible := float(cue.heard) * loudness * (.58 if quiet else 1.) * (.8 if game.raining else 1.)
	var high := .22 if kind == "spill" else 1.03
	var focus := at + Vector3.UP * clampf(float(data.get("height", high)), .0, 3.4)
	var velocity: Vector3 = data.get("velocity", Vector3.ZERO)
	var bystander := ""
	var best := INF
	var follow := ""
	var runner := INF
	_watchers()
	for id: String in _near:
		var actor: CharacterBody3D = _near[id]
		var delta := at - actor.global_position
		var distance := delta.length()
		var gaze := -actor.global_basis.z
		if actor.has_meta("look_at_point"):
			gaze = gaze.lerp(-actor._head.global_basis.z.normalized(), .73)
		var looking := Senses.vision(delta, gaze, light, cue.size, quiet)
		if not looking and distance > audible:
			continue
		var open := _clear(actor, focus)
		var age := int(street.friday.population.current_profile(id).get("age", 40))
		var delay := .081 + posmod((id + kind).hash(), 20) * .009 + distance * .009 + .093 * smoothstep(52., 81., age)
		if not looking or not open:
			if distance <= audible * (1. if open else .27):
				var startle: bool = kind in ["crash", "horn"] and distance < 4.7 and open
				_begin(id, actor, "brace" if startle else "listen", focus, 2 if startle else 1, 1.18, delay)
			continue
		direct.append(id)
		var profile: Dictionary = street.friday.population.current_profile(id)
		var personal := id == owner
		var initiative := Senses.resolve(id, profile, owner, street.circle.angry(id))
		var familiar: bool = personal or actor.get_meta("familiar", false) or street.circle.met(id)
		var known := hero and Senses.recognized(actor.global_position, game.player.global_position, -game.player.visual.global_basis.z, familiar, light)
		if known:
			known = _clear(actor, game.player.global_position + Vector3.UP * (1.08 if game.player.crouched else 1.48))
		if hero and not profile.is_empty():
			memory.remember(id, kind, owner, minute, known)
		var action := Senses.response(kind, distance, initiative, age, personal, actor._prop_kind == "phone")
		if action == "applaud" and (actor._prop_kind != "" or actor._sheltered):
			action = "thank" if age < 42 else "nod"
		var rank := distance * .42 - initiative * 3. - (12. if personal else .0)
		var walker: bool = street.actors.get(id, {}).get("actor") == actor
		if action == "follow":
			# One person follows. Friends point or call out from their own
			# places so a group never walls the player into a corner.
			if walker and hero and rank < runner:
				if active.has(follow):
					active[follow].action = "alert"
				runner = rank
				follow = id
			else:
				action = "alert"
		if kind in ["throw", "spill"] and velocity.is_finite() and velocity.length_squared() > .1:
			var to_person := -delta
			var t := clampf(to_person.dot(velocity) / velocity.length_squared(), .0, .85)
			if t > .0 and (to_person - velocity * t).length_squared() < 1.3:
				action = "brace" if kind == "throw" else "recoil"
		var life := float(cue.linger) * (.86 + .035 * posmod(id.hash(), 9))
		var event := _begin(id, actor, action, focus, cue.priority, life, delay)
		if event.is_empty():
			continue
		event.kind = kind
		event.owner = owner
		event.knows = known
		event.hero = hero and kind in ["theft", "car_theft", "prank", "return", "help", "trick", "clatter"]
		event.pace = lerpf(4.57, 2.45, smoothstep(49., 75., age))
		event.velocity = velocity if velocity.is_finite() else Vector3.ZERO
		if rank < best:
			best = rank
			bystander = id
	if active.has(bystander):
		active[bystander].speaker = hero
		if kind in Senses.URGENT:
			active[bystander].relay = true
	return direct


static func _clear(actor, at: Vector3) -> bool:
	var eye: Vector3 = actor.eye_target()
	var query := PhysicsRayQueryParameters3D.create(eye, at.move_toward(eye, .045), 1)
	query.hit_from_inside = true
	return actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _begin(id: String, actor: CharacterBody3D, action: String, focus: Vector3, priority: int, life: float, delay: float) -> Dictionary:
	var old: Dictionary = active.get(id, {})
	if not old.is_empty():
		if old.priority > priority or (old.action == action and old.age < .52):
			return {}
		release(id)
	var state := {
		"actor": actor, "action": action, "priority": priority, "age": -delay, "life": life,
		"started": false, "kind": "", "hero": false, "owner": "", "knows": false, "speaker": false,
		"focus": focus, "origin": focus, "home": actor.global_position, "dest": actor.global_position,
		"velocity": Vector3.ZERO, "pace": 3.1, "speed": .0, "yaw_offset": .0, "next": .0,
		"track": .0, "relay": false, "memory": false, "coast": .0,
	}
	active[id] = state
	_after[id] = _seconds + life + 12.
	return state


func offer_fruit(node: Node3D, velocity: Vector3, callback: Callable, gravity: float) -> bool:
	for event: Dictionary in active.values():
		if event.has("delivery") and not event.delivery.released and event.delivery.node == node:
			return true
	var delivery := fruit.offer(node, velocity, callback, gravity, active)
	if delivery.is_empty():
		return false
	var state := _begin(delivery.id, delivery.actor, "receive", delivery.from, 6, 6.1, .0)
	if state.is_empty():
		return false
	state.delivery = delivery
	return true


func received(id: String) -> int:
	if not fruit.pending.erase(id) or not street.friday.population.people.has(id):
		return memory.passes(id)
	var minute := int(street.friday.absolute_minute)
	var total := memory.received(id, minute)
	if total >= 2 and not street.circle.met(id):
		street.circle.introduce(id, street.area, minute)
		if street.actors.has(id):
			street.actors[id].actor.set_meta("familiar", true)
	if street.actors.has(id):
		var body: Node3D = street.actors[id].actor
		body.silent_reaction(1.2, "kind")
		body.gesture("nod")
	return total


func release(id: String) -> void:
	var state: Dictionary = active.get(id, {})
	if state.is_empty():
		return
	active.erase(id)
	var actor = state.actor
	if state.started and is_instance_valid(actor):
		for field: String in ["street_response", "reacting", "look_at_point"]:
			if actor.has_meta(field):
				actor.remove_meta(field)
	if state.has("delivery"):
		fruit.cancel(state.delivery)


func clear() -> void:
	for id: String in active.keys():
		release(id)
	fruit.pending.clear()
	_near.clear()
	_after.clear()
	_forget = .0
	_encounter = .0
	_traffic = .0
	_bumped = false
	_crashed = false


func advance(dt: float) -> void:
	_seconds += dt
	_forget -= dt
	_traffic -= dt
	_encounter -= dt
	fruit.advance(dt)
	if _forget <= .0:
		_watchers()
	if _traffic <= .0:
		_traffic = .055 if game.driving or game.scooter.active else .21
		Motion.scan(game, _near, _vehicle)
	_ride_events()
	if _encounter <= .0:
		_encounter = .32
		if not game.driving and not game.scooter.active and (not memory.records.is_empty() or street.wire.has_news()):
			_encounters()
	# Story residents have their own movement and pose drivers. Give them
	# the same expressions and gestures without pulling them off their mark.
	for id: String in active.keys():
		if not active.has(id):
			continue
		var state: Dictionary = active[id]
		if not is_instance_valid(state.actor) or not _usable(state.actor, id):
			release(id)
			continue
		if street.actors.get(id, {}).get("actor") != state.actor:
			_step(id, state, dt, .0, false)


func _ride_events() -> void:
	# Use the real completion and contact signals. Starting a spin or
	# holding the handlebars against a wall must not farm applause.
	if game.scooter.active:
		if game.scooter.just_landed and game.scooter.spin_count > _last_trick:
			var viewers:=react("trick", game.player.global_position, {"height": .73})
			game.dares.contact("trick","",game.player.global_position,viewers)
		if game.scooter.hit_timeout > .0 and not _bumped:
			react("clatter", game.player.global_position, {"height": .36})
		_bumped = game.scooter.hit_timeout > .0
	else:
		_bumped = false
	_last_trick = game.scooter.spin_count
	if game.driving and game.car.collision_speed > 3.4:
		if not _crashed:
			_crashed = true
			react("crash", game.car.global_position, {"loudness": clampf(game.car.collision_speed / 7., .6, 1.47)})
	elif not game.driving or game.car.collision_speed <= .1:
		_crashed = false


func _vehicle(id: String, actor: CharacterBody3D, source: Node3D, vehicle: String,
		danger: bool, away: Vector3, arrival: float, speed: float) -> void:
	if not _usable(actor, id):
		return
	var focus := source.global_position + Vector3.UP * (1.35 if vehicle == "scooter" else .98)
	if not danger:
		if active.has(id) or _seconds < float(_after.get(id, .0)) or id.hash() % 4 == 0:
			return
		var glance := _begin(id, actor, "passing", focus, 1, .83, .058)
		glance.source = source
		return
	var old: Dictionary = active.get(id, {})
	if vehicle=="car":
		# A person looking at their phone or away from the street needs a
		# different amount of time to notice the same approaching vehicle.
		var to_vehicle:Vector3=source.global_position-actor.global_position
		var looks:float=to_vehicle.normalized().dot(-actor.global_basis.z)
		var alert:float=.64+.14*looks+.055*float(id.hash()%4)
		if actor.get("_prop_kind")=="phone" or actor.get("_prop_kind")=="parcel":
			alert-=.12
		if looks<-.34:
			alert-=.18
		if arrival>maxf(.24,alert) and old.get("action","")!="dodge":
			return
		if arrival<.18 and old.get("action","")!="dodge":
			_begin(id,actor,"brace",focus,5,.51,.0)
			return
	if vehicle=="cart":
		# Some late walkers only have enough time to put their hands up.
		if arrival<.208 and old.get("action","")!="dodge":
			_begin(id,actor,"brace",focus,5,.79,.0)
			return
		if id.hash()%3==0 and arrival>.165:
			return
	if old.get("action", "") == "dodge" and old.get("source") == source:
		old.focus = focus
		old.life = minf(2.53, maxf(old.life, float(old.age) + arrival + .44))
		return
	var urgency := 1. - smoothstep(.19, .94, arrival)
	var dodge := _begin(id, actor, "dodge", focus, 7, arrival + .71, .12 * (1. - urgency))
	if dodge.is_empty():
		return
	dodge.source = source
	dodge.kind = "near_miss"
	if not away.is_zero_approx() and street.actors.get(id, {}).get("actor") == actor:
		dodge.dest = Motion.avoid(actor, away)
		dodge.speed = 3.65 + 1.58 * urgency
	# An ordinary bus or a taxi is never the player's fault.
	if vehicle != "traffic" and speed > 5.5 and away.length_squared() > .78:
		var minute := int(street.friday.absolute_minute)
		var familiar: bool = actor.get_meta("familiar", false) or street.circle.met(id)
		var clear := _clear(actor, focus)
		var known := clear and (familiar or (vehicle == "scooter" and actor.global_position.distance_squared_to(focus) < 27.))
		if clear:
			memory.remember(id, "near_miss", "", minute, known)


func _encounters() -> void:
	var minute := int(street.friday.absolute_minute)
	var light := Senses.daylight(minute, game.raining)
	var at: Vector3 = game.player.global_position
	for id: String in _near:
		if active.has(id) or _seconds < float(_after.get(id, .0)):
			continue
		if not is_instance_valid(_near[id]):
			continue
		var actor: CharacterBody3D = _near[id]
		if not _usable(actor, id):
			continue
		var delta := at - actor.global_position
		if delta.length_squared() > 5.4 * 5.4 or not Senses.vision(delta, -actor.global_basis.z, light, 1., game.player.crouched):
			continue
		var note := memory.recall(id, minute)
		var direct := not note.is_empty() and bool(note.known)
		var report: Dictionary = street.recognition(id,actor) if not direct or not str(note.get("source","")).is_empty() else {}
		if (not direct and report.is_empty()) or not Reach.clear(actor.get_world_3d(), actor.global_position, at):
			continue
		if not report.is_empty():
			var response := _begin(id, actor, report.action, at + Vector3.UP * 1.57, 2, 2.12, .16)
			if not response.is_empty():
				response.hero = true
				response.speaker = true
				response.report = report
				_after[id] = _seconds + 54.
			continue
		var profile: Dictionary = street.friday.population.current_profile(id)
		var initiative := Senses.resolve(id, profile, note.owner, street.circle.angry(id))
		var action := Senses.recollection(note.kind, not note.source.is_empty(), id == note.owner, initiative)
		var state := _begin(id, actor, action, at + Vector3.UP * 1.57, 2, 1.83, .13)
		state.kind = note.kind
		state.hero = true
		state.owner = note.owner
		state.memory = true
		state.speaker = note.source.is_empty()
		_after[id] = _seconds + 47.


func _alert(id: String, state: Dictionary) -> void:
	var actor: Node3D = state.actor
	var point := actor.global_position + Vector3.UP * 1.48
	var candidates := []
	for who: String in _near:
		if who == id or active.has(who) or not is_instance_valid(_near[who]):
			continue
		var other: Node3D = _near[who]
		if not _usable(other, who):
			continue
		var distance := actor.global_position.distance_to(other.global_position)
		if distance > 7.9 or not _clear(other, point):
			continue
		candidates.append([distance, who])
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(2, candidates.size()):
		var who: String = candidates[i][1]
		var call := _begin(who, _near[who], "listen", point, 1, 1.47, .14 + i * .19)
		call.then_look = state.focus


func _start(id: String, state: Dictionary, mobile: bool) -> void:
	state.started = true
	var actor: CharacterBody3D = state.actor
	actor.set_meta("reacting", state.action)
	actor.set_meta("street_action", "")
	if mobile:
		actor.set_meta("look_until", -1.)
		actor.set_meta("greet_until", -1.)
		actor.set_meta("check_face_at", street.friday.absolute_minute + 5.)
		if actor.has_meta("glance"):
			actor.remove_meta("glance")
	var behaviour: Array = EXPRESSIONS[state.action]
	var gesture := str(behaviour[0])
	if gesture == "wave" and (actor._sheltered or actor._prop_kind == "parcel"):
		gesture = "nod"
	if not gesture.is_empty():
		actor.gesture(gesture)
	actor.silent_reaction(minf(2.35, state.life), behaviour[1])
	if mobile and state.action in ["cart_bump","car_bump"]:
		return
	if mobile and state.action in ["recoil", "shy", "inspect"]:
		var shift := actor.global_position - Vector3(state.focus)
		shift.y = 0.
		if state.action == "inspect":
			shift = -shift.normalized() * clampf(shift.length() - 1.46, .0, 1.91)
			state.speed = 1.72
		else:
			shift = shift.normalized() * (.56 if state.action == "shy" else 1.29)
			state.speed = 1.13 if state.action == "shy" else 3.16
		state.dest = Motion.avoid(actor, shift)
	elif mobile and state.action not in ["follow", "dodge", "receive"]:
		# Most walkers finish a step while looking round. A scooter riding
		# alongside only slows them a little, it never freezes the pavement.
		var previous := minf(3.5, float(actor.get_meta("speed", .0)))
		if previous > .35:
			var glance: bool = state.action == "passing"
			var duration := .84 if glance else .34
			var along := -actor.global_basis.z * previous * duration * (.78 if glance else .5)
			var target := Motion.accessible(actor, along)
			if target.is_finite():
				state.dest = target
				state.speed = previous
				state.coast = duration
	if not state.speaker or (not MESSAGE.has(state.kind) and not state.has("report")) or not mobile:
		return
	var hero: Vector3 = game.player.global_position
	if _seconds < _next_remark or street._silence > .0 or actor.global_position.distance_squared_to(hero) > 9. * 9.:
		return
	if game.mode != "play" or not street._in_view(actor.global_position):
		return
	if state.has("report"):
		street.remark(actor,state.report,gesture,behaviour[1])
		_next_remark = _seconds + 5.4
		return
	var line := str(MESSAGE[state.kind][2 if state.memory else 0 if id == state.owner else 1])
	if not line.is_empty():
		street._say(actor, line, gesture, behaviour[1])
		_next_remark = _seconds + 5.4


func _follow(state: Dictionary, dt: float) -> void:
	var actor: CharacterBody3D = state.actor
	var hero: Vector3 = game.player.global_position
	var now := float(state.age)
	if now >= float(state.next):
		state.next = now + .125
		if actor.global_position.distance_squared_to(hero) < 17. * 17. and Reach.clear(actor.get_world_3d(), actor.global_position, hero):
			state.focus = hero + Vector3.UP * (1.08 if game.driving else 1.49)
			state.track = now
		elif now - float(state.track) > .6:
			state.life = minf(state.life, now + .44)
		if state.action != "follow":
			return
		var offset: Vector3 = state.focus - actor.global_position
		offset.y = .0
		var distance := offset.length()
		var buffer := 3.48 if game.driving else 1.83
		if distance <= buffer or state.life - now < .49 or actor.global_position.distance_squared_to(state.home) >= 7.5 * 7.5:
			state.dest = actor.global_position
			state.speed = .0
			return
		var toward := offset.normalized() * minf(distance - buffer, 1.32)
		state.dest = Motion.avoid(actor, toward)
		state.speed = minf(state.pace, 1.31 + 2. * (distance - buffer))
	if state.action == "follow" and state.speed > .0 and now - float(state.track) < .14 and game.player.velocity.length_squared() > 2.:
		# Feet go to the last clear point, eyes follow between sight checks.
		state.focus += game.player.velocity.limit_length(6.) * dt


func _animate(state: Dictionary, dt: float) -> void:
	var actor: CharacterBody3D = state.actor
	var now := float(state.age)
	if state.hero:
		_follow(state, dt)
	elif state.has("source") and is_instance_valid(state.source) and state.source.is_inside_tree():
		state.focus = state.source.global_position + Vector3.UP * 1.13
	elif state.has("then_look") and now > .53:
		state.focus = state.then_look
	elif state.kind in ["throw", "spill"] and now < 1.3:
		var t := minf(now, .65)
		state.focus = state.origin + state.velocity * t * (1. - .51 * t)
		if state.kind == "throw":
			state.focus.y = maxf(float(state.home.y) + .14, float(state.focus.y) - 7. * t * t)
	var move := str(EXPRESSIONS[state.action][2])
	if move.is_empty():
		return
	var end := minf(float(state.life), 1.23 if move in ["signal", "shield"] else 2.15)
	var weight := smoothstep(.0, .13 if move == "shield" else .24, now) * (1. - smoothstep(end - .36, end, now))
	if move=="roll_off":
		weight=smoothstep(.0,.073,now)*(1.-smoothstep(float(state.life)-.76,float(state.life),now))
		actor.set_meta("street_response",{"move":move,"weight":weight,"time":now,"force":state.get("force",.58),"side":state.get("side",1.),"life":state.life})
	else:
		actor.set_meta("street_response", {"move": move, "weight": weight, "time": now})


func step(id: String, dt: float, separation: float) -> bool:
	if not active.has(id):
		return false
	var state: Dictionary = active[id]
	if street.actors.get(id, {}).get("actor") != state.actor:
		return false
	return _step(id, state, dt, separation, true)


func _step(id: String, state: Dictionary, dt: float, separation: float, mobile: bool) -> bool:
	var actor: CharacterBody3D = state.actor
	state.age += dt
	if state.age < .0:
		return false
	if state.age >= state.life or separation > 38. * 38.:
		release(id)
		return false
	if not state.started:
		_start(id, state, mobile)
	if state.relay and state.age > .31:
		state.relay = false
		_alert(id, state)
	var delivery := state.has("delivery")
	if delivery:
		if not mobile or not fruit.prepare(state, dt):
			release(id)
			return false
	else:
		_animate(state, dt)
	actor.set_meta("look_at_point", state.focus)
	if not mobile:
		# Some vendors are posed once at creation, others have a story
		# animator. Advance only the ones whose owner hasn't updated them.
		if is_equal_approx(float(state.get("posed", -.01)), actor._elapsed):
			actor.pose(.0, actor._sit > .5, dt)
		state.posed = actor._elapsed
		return true
	_move(actor, state, dt, .0 if delivery else separation)
	if delivery and not fruit.after(state):
		release(id)
	return true


func _move(actor: CharacterBody3D, state: Dictionary, dt: float, separation: float) -> void:
	var previous := actor.global_position
	var to_goal: Vector3 = state.dest - previous
	to_goal.y = .0
	var old_speed := float(actor.get_meta("speed", .0))
	var sidestep: bool = state.action in ["dodge","cart_bump","car_bump"]
	var desired := float(state.speed)
	if state.coast > .0:
		var coast := clampf(state.age / state.coast, .0, 1.)
		desired *= 1. - coast * (.42 if state.action == "passing" else 1.)
	var speed := move_toward(old_speed, desired, dt * (27. if sidestep else 13.))
	if state.speed > .0 and to_goal.length_squared() > .0004:
		var target := actor.get_parent_node_3d().to_local(state.dest)
		actor.step_on_foot(target, minf(speed * dt, to_goal.length()))
		var foot := Motion.floor_at(actor, actor.global_position)
		actor.global_position = foot if foot.is_finite() else previous
	var step_taken := actor.global_position - previous
	step_taken.y = .0
	var moving := step_taken.length_squared() > .000001
	var face: Vector3 = state.focus - actor.global_position
	var back: bool = state.action in ["shy", "recoil","cart_bump","car_bump"]
	if moving and not back:
		if sidestep:
			face = step_taken.normalized() + face.normalized() * .34
		else:
			face = step_taken
	if state.action == "passing":
		face = -actor.global_basis.z
	var yaw := actor.rotation.y
	if absf(face.x) + absf(face.z) > .0001:
		var next_yaw := atan2(-face.x, -face.z) + float(state.yaw_offset)
		actor.rotation.y = rotate_toward(yaw, next_yaw, dt * (10.6 if sidestep else 6.13))
	var actual := step_taken.length() / maxf(.001, dt)
	var turn := angle_difference(yaw, actor.rotation.y) / maxf(.001, dt * 6.)
	actor.set_meta("speed", actual)
	actor.locomotion(.0, true, turn, (actual - old_speed) / maxf(.001, dt * 17.))
	actor.walk_at(actual, separation, dt)


func push_cart(id:String,where:Vector3,motion:Vector3) -> bool:
	var body:CharacterBody3D=street.actors.get(id,{}).get("actor")
	if not is_instance_valid(body) or not _usable(body,id):
		return false
	var delta:=body.global_position-where
	delta.y=.0
	var speed:=motion.length()
	if speed<2.5 or delta.length()>2. or not Reach.clear(body.get_world_3d(),where,body.global_position):
		return false
	var event:=_begin(id,body,"cart_bump",where+Vector3.UP,9,1.6,.0)
	if event.is_empty():
		return false
	var direction:=motion.normalized()
	var axis:=direction.cross(Vector3.UP).normalized()
	var turn:=delta.dot(axis)
	var side:=signf(turn) if absf(turn)>.03 else (1. if id.hash()%2 else -1.)
	var shift:=axis*side*(1.36+.04*speed)+direction*minf(.92,.052*speed)
	event.dest=Motion.avoid(body,shift)
	event.speed=clampf(speed*1.08,4.87,12.)
	event.kind="spill"
	event.owner=id
	event.knows=true
	event.hero=true
	event.speaker=false
	event.velocity=motion
	body.set_meta("speed",event.speed)
	memory.remember(id,"spill",id,int(street.friday.absolute_minute),true)
	return true

func car_contact(id:String,vehicle,hit:Dictionary) -> bool:
	var body:CharacterBody3D=hit.person
	if not is_instance_valid(body) or not _usable(body,id):
		return false
	var axis:Vector3=hit.velocity
	axis.y=.0
	var force:=clampf(float(hit.speed)*.071,.1,1.)
	var forward:=axis.normalized()
	var dist:=body.global_position-Vector3(vehicle.global_position)
	var cross_dir:=forward.cross(Vector3.UP).normalized()
	var lateral:=dist.dot(cross_dir)
	var side:=signf(lateral) if absf(lateral)>.085 else (1. if id.hash()%2 else -1.)
	var sideway:=cross_dir*side
	if hit.speed<2.35:
		var slow:=_begin(id,body,"dodge",hit.point,7,.79,.0)
		if not slow.is_empty():
			slow.dest=Motion.avoid(body,sideway*1.55+forward*.33)
			slow.speed=2.62
		return false
	var event:=_begin(id,body,"car_bump",hit.point,11,3.58+force*1.88,.0)
	if event.is_empty():
		return false
	var shift:=sideway*(1.61+.42*force)+forward*(.71+1.46*force)
	event.dest=Motion.avoid(body,shift)
	event.speed=clampf(hit.speed*1.37,5.55,13.45)
	event.coast=.575
	event.kind="crash"
	event.owner=id
	event.knows=true
	event.hero=true
	event.side=side
	event.force=force
	event.velocity=axis
	body.set_meta("speed",event.speed)
	memory.remember(id,"crash",id,int(street.friday.absolute_minute),true)
	return true

