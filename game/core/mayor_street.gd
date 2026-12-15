extends RefCounted

const Reach := preload("res://core/interaction_reach.gd")
const Sight := preload("res://sim/perception.gd")
const GUARD := "bereg.199"
const MAYOR := "mayor_kunis"
const FEE := 1600
const LENGTH := 480

var region
var game
var story
var office
var record: Dictionary
var guard: Node3D
var mayor_actor: Node3D
var _met_at_door := false
var trail: Array[Vector3] = []
var noticed := {}
var delay := 0.0

func _init(world) -> void:
	region = world
	game = world.game
	story = world.friday
	office = world.mayor
	record = office.state.get_or_add("street_service", {"until":-1,"encounters":{},"next":0})
	for v: Array in record.get("path",[]):
		if v.size() == 3:
			trail.append(Vector3(v[0],v[1],v[2]))

func available() -> bool:
	return office.state.office_holder == "hero" and office.state.betrayed

func on_shift() -> bool:
	return available() and int(record.until)>int(story.absolute_minute) and not story.conflict.incidents.unavailable(GUARD)

func hire() -> bool:
	if not available() or on_shift() or story.conflict.incidents.unavailable(GUARD):
		return false
	if not office.ledger.transfer("hero",GUARD,FEE,"mayoral_security_shift"):
		return false
	record.until = int(story.absolute_minute) + LENGTH
	var entry: Vector3 = region.point("kunis_hall")
	if not record.has("at"):
		var spot := entry + Vector3(1.2,0,1.2)
		spot.y = region.regions.height_at(spot.x,spot.z) + .03
		record.at = [spot.x,spot.y,spot.z]
	story.population.observe("mayor_guard_hired","kunis_hall",int(story.absolute_minute),[GUARD])
	return true

func guarding() -> bool:
	return on_shift() and is_instance_valid(guard) and guard.is_visible_in_tree() and guard.position.distance_to(game.player.position) < 3.8 and Reach.clear(game.get_world_3d(),guard.position,game.player.position)

func update(delta: float) -> void:
	_city_hall(delta)
	if not available():
		return
	delay += delta
	if delay < .12:
		return
	var dt := delay
	delay = 0.0
	var pos: Vector3 = game.player.position
	var street = story.street_people
	if street == null:
		return
	if on_shift():
		if not record.has("at"):
			return
		var last: Array = record.at
		var anchor := Vector3(last[0],last[1],last[2])
		if story.room.is_empty() and pos.distance_to(anchor) < 75.0 and not is_instance_valid(guard):
			guard = street.take_actor(GUARD)
			if is_instance_valid(guard):
				guard.reparent(region,true)
			else:
				guard = street.create_resident(story.population.current_profile(GUARD))
				guard.reparent(region, false)
				guard.global_position = anchor
			guard.call("hold", "")
			guard.call("shelter", false, false)
		if is_instance_valid(guard) and not story.conflict.covers(GUARD):
			var goal: Vector3 = pos if story.room.is_empty() else story.rooms.door(story.room)
			if not game.driving and guard.position.distance_to(goal)<48 and (trail.is_empty() or trail[-1].distance_to(goal)>1.05):
				trail.append(goal)
			var old := guard.position
			while not trail.is_empty() and guard.position.distance_to(trail[0])<.85:
				trail.pop_front()
			if not trail.is_empty() and guard.position.distance_to(goal)>1.85:
				guard.call("step_on_foot",trail[0],4.6*dt)
			var shift := guard.position-old
			if shift.length_squared()>.0001:
				guard.rotation.y=atan2(-shift.x,-shift.z)
			guard.call("pose",shift.length()/dt,false,dt)
			record.at=[guard.position.x,guard.position.y,guard.position.z]
			record.path=trail.map(func(v: Vector3): return [v.x,v.y,v.z])
	elif is_instance_valid(guard) and not story.conflict.covers(GUARD):
		street.release_walker(GUARD,guard,region.regions.home(story.population.people[GUARD].home_id))
		guard=null
		trail.clear()
		record.erase("path")
		record.erase("at")
	if not story.room.is_empty() or game.driving or game.mode != "play" or story.conflict.active() or int(record.next)>int(story.absolute_minute):
		noticed.clear()
		return
	for id: String in street.actors:
		var resident: Dictionary = story.population.people.get(id,{})
		if resident.is_empty() or id == GUARD or story.conflict.covers(id):
			continue
		var town := str(resident.settlement)
		if not office.reputation.data.qualified.has(town) and not office.state.payroll.get("workers",{}).has(id):
			continue
		var encounter := "%s/%d" % [id,floori(story.absolute_minute/1440.0)]
		if record.encounters.has(encounter):
			continue
		var actor: Node3D = street.actors[id].actor
		if not actor.is_visible_in_tree() or pos.distance_squared_to(actor.position)>32:
			noticed.erase(id)
			continue
		var light := .45 if game.minutes<360 or game.minutes>1230 else 1.0
		var elapsed := float(noticed.get(id,0.0))+dt
		var phase := Sight.evaluate(actor.position,-actor.global_basis.z,pos,-game.player.visual.global_basis.z,light,Reach.clear(game.get_world_3d(),actor.position,pos),game.player.crouched,false,elapsed)
		if phase == "hidden":
			noticed.erase(id)
			continue
		noticed[id]=elapsed
		if phase != "recognized" or elapsed < .5 or pos.distance_to(actor.position)>3.3:
			continue
		var tag := "guard" if guarding() else "alone"
		record.encounters[encounter]={"at":int(story.absolute_minute),"resident":id,"outcome":tag}
		record.next=int(story.absolute_minute)+20
		story.population.observe("mayor_recognized_"+tag,town,int(story.absolute_minute),[id],{"office":"hero"})
		actor.call("gesture","guard")
		if tag == "guard":
			guard.call("gesture","guard")
			game.hud.message("%s узнал тебя. Охранник встал между вами." % resident.name)
		else:
			story.conflict.begin(id,town,actor.position,true,actor)
			game.hud.message("%s: «Ты за наш счёт теперь мэр?» C — защита. Можно отойти." % resident.name)
		game._save()
		return


func _city_hall(delta: float) -> void:
	if story.conflict.covers(MAYOR):
		return
	var entry: Vector3 = region.point("kunis_hall")
	var pos: Vector3 = game.player.global_position
	if (office.state.office_holder != MAYOR or not story.room.is_empty()
		or not entry.is_finite() or pos.distance_squared_to(entry) > 47.0 * 47.0):
		if is_instance_valid(mayor_actor):
			mayor_actor.hide()
			mayor_actor.queue_free()
			mayor_actor = null
		_met_at_door = false
		return
	if not is_instance_valid(mayor_actor):
		var spot := _front_steps(entry)
		if not spot.is_finite():
			return
		mayor_actor = game._actor("mayor", region, spot, PI)
		mayor_actor.set_meta("resident_id", MAYOR)
		mayor_actor.call("personality", MAYOR, 52)
		mayor_actor.call("hold", "receipt")
	var toward := pos - mayor_actor.global_position
	toward.y = 0
	var yaw := PI
	if toward.length_squared() < 8.0 * 8.0 and toward.length_squared() > .14:
		yaw = atan2(-toward.x, -toward.z)
		if not _met_at_door and Reach.clear(game.get_world_3d(), pos, mayor_actor.global_position):
			_met_at_door = true
			mayor_actor.call("gesture", "wave" if office.state.deal.is_empty() else "nod")
	elif toward.length_squared() > 14.0 * 14.0:
		_met_at_door = false
	mayor_actor.rotation.y = rotate_toward(mayor_actor.rotation.y, yaw, delta * 2.81)
	mayor_actor.call("pose", 0.0, false, delta)


func _front_steps(entry: Vector3) -> Vector3:
	var world: World3D = game.get_world_3d()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.74
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = capsule
	probe.collision_mask = 1 | 2 | 4 | 8
	for side: float in [-1.28, 1.28, -1.84, 1.84]:
		var spot := entry + Vector3(side, .0, .42)
		var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP, spot - Vector3.UP, 1)
		var floor_hit := world.direct_space_state.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit.normal.y < .76:
			continue
		spot.y = float(floor_hit.position.y) + .011
		probe.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * .91)
		if world.direct_space_state.intersect_shape(probe, 1).is_empty() and Reach.clear(world, entry, spot):
			return spot
	return Vector3.INF
