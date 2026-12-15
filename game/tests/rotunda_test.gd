extends "res://tests/serial_play_test.gd"
## Uses Main's real Walker and the in-memory Friday fixture. Add --fixed-fps
## 60 in CI to advance fixed physics ticks without waiting for real time.
const Rotunda := preload("res://world/brod/rotunda.gd")
const STEP := 1./60.
var checks := 0
var frames := 0
var place: Rotunda
var centre := Vector3.ZERO
var actor


func _check(ok: bool, what: String) -> void:
	checks += 1
	super._check(ok,what)


func _ray(xz: Vector2, height := 4.2) -> float:
	var top := centre+Vector3(xz.x,height,xz.y)
	var query := PhysicsRayQueryParameters3D.create(top,top-Vector3.UP*6.,1)
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
	_check(not hit.is_empty(),"Ground at "+str(xz))
	if hit.is_empty():
		return -9.
	return float(hit.position.y)-centre.y


func _find() -> Rotunda:
	return world.regions.find_child("BrodRotunda",true,false) as Rotunda


func _furniture() -> void:
	for side: float in [-1.,1.]:
		for h: float in [-1.,1.]:
			var bench := Vector2(7.06*side,7.48*h)
			var seat := _ray(bench)
			_check(absf(seat-.483)<.01,"Wood seat "+str(bench)+" "+str(seat))
			var rail := bench+bench.normalized()*.319
			_check(_ray(rail)>.81,"Back rest "+str(bench))
			_check(_ray(Vector2(side*5.165,h*8.98))>2.8,"Cast lamp")
			_check(_ray(Vector2(side*10.49,h*2.41))>1.88,"Planter trunk")
			_check(absf(_ray(Vector2(side*10.49,h*2.97))-.48)<.02,"Planter edge")
		_check(_ray(Vector2(2.61*side,10.91))>3.2,"Gate post")
		_check(absf(_ray(Vector2(2.61*side,10.91-.352))-.485)<.013,"Gate base")
	_check(_ray(Vector2(.0,10.91))>3.44,"The name board")
	_check(absf(_ray(Vector2(.0,10.91),2.38))<.014,"Clearance below gate")
	_check(absf(_ray(Vector2(.0,1.39))-.142)<.01,"The fountain has a shallow floor")
	_check(absf(_ray(Vector2(.0,2.21))-.522)<.012,"The coping is solid")
	_check(_ray(Vector2.ZERO)>2.83,"Sculpture sits above the bowl")
	for p: Vector2 in [Vector2(5.31,4.59),Vector2(-4.58,5.27),Vector2(5.004,7.631),
			Vector2(-5.004,2.369),Vector2(.0,5.),Vector2(3.6,.0),Vector2(-3.6,.0)]:
		_check(absf(_ray(p))<.012,"Level stone at a street appointment "+str(p))


func _apron() -> void:
	for k in 48:
		var angle := k*TAU/48.
		var ray := Vector2(cos(angle),sin(angle))
		var before := _ray(ray*11.77,1.62)
		for i in 12:
			var radius := 11.77+(i+1)*.183
			var floor_y := _ray(ray*radius,1.62)
			_check(absf(floor_y-before)<.156,"Gap into the court at "+str(ray*radius))
			before = floor_y


func _start(at: Vector2) -> void:
	actor.stop()
	actor.input_guide = Vector3.ZERO
	actor.global_position = centre+Vector3(at.x,.034+_ray(at,1.74),at.y)
	for k in 8:
		await physics_frame
		actor.walk(STEP)


func _earlier_visit() -> void:
	# Players can resume at the old terrain elevation. The contact normal
	# must put the capsule on the new paving before the first input.
	for point: Vector2 in [Vector2(.0,5.),Vector2(-4.58,5.27),Vector2(5.31,4.59),Vector2(-4.,-2.7)]:
		actor.stop()
		actor.global_position = centre+Vector3(point.x,-Rotunda.RISE,point.y)
		for k in 15:
			await physics_frame
			actor.walk(STEP)
		var p: Vector3 = actor.global_position-centre
		_check(absf(p.y)<.019 and Vector2(p.x,p.z).distance_to(point)<.041,
			"Resume onto the paving "+str(point)+" got "+str(p))


func _lane(a: Vector2,b: Vector2) -> void:
	await _start(a)
	var goal := centre+Vector3(b.x,.0,b.y)
	var delta := b-a
	var target := Vector3(delta.x,.0,delta.y).normalized()
	actor.heading = atan2(-target.x,-target.z)
	Input.action_press("move_forward")
	Input.action_press("run")
	var elapsed := 0
	var high := .0
	for i in ceili(delta.length()*12.)+22:
		await physics_frame
		frames += 1
		elapsed += 1
		actor.walk(STEP)
		var remaining: Vector3 = goal-actor.global_position
		remaining.y=.0
		high = maxf(high,absf(target.cross(remaining).y))
		if remaining.length()<.123:
			break
	Input.action_release("move_forward")
	Input.action_release("run")
	var last: Vector3 = goal-actor.global_position
	last.y = .0
	_check(last.length()<.123 and high<.24,
		"Walker stopped at "+str(actor.global_position-centre)+" on "+str(a)+" to "+str(b))
	_check(elapsed>8,"Route must be walked")
	actor.stop()


func _rim() -> void:
	await _start(Vector2(.0,3.76))
	actor.heading = .0
	Input.action_press("move_forward")
	for i in 37:
		await physics_frame
		actor.walk(STEP)
	var edge: Vector3 = actor.global_position-centre
	_check(absf(edge.z-2.616)<.085,"Walker stops at the actual outside lip "+str(edge))
	Input.action_press("jump")
	for i in 55:
		await physics_frame
		if i==20:
			Input.action_release("move_forward")
		actor.walk(STEP)
	Input.action_release("jump")
	var inside: Vector3 = actor.global_position-centre
	_check(inside.z>1. and inside.z<1.83 and absf(inside.y-.142)<.041,
		"Walker can land inside the shallow basin "+str(inside))
	actor.heading = PI
	Input.action_press("jump")
	Input.action_press("move_forward")
	for i in 60:
		await physics_frame
		actor.walk(STEP)
	Input.action_release("jump")
	Input.action_release("move_forward")
	var out: Vector3 = actor.global_position-centre
	_check(out.z>3.36 and absf(out.y)<.04,"Walker can leave the water "+str(out))
	actor.stop()


func _clock() -> void:
	for hour: float in [12.,23.4,13.8]:
		world.regions.set_hour(hour)
		place.refresh()
		var night := hour>20.
		_check(is_equal_approx(place._night,1. if night else .0),"Shared district time")
		_check(is_equal_approx(float(place._pool.get_shader_parameter("night")),place._night),"Fountain time")
		_check(is_equal_approx(float(place._stone.get_shader_parameter("night")),place._night),"Mosaic time")
	world.regions._dress.set_weather(2,.82)
	place.refresh()
	_check(place._cold==1. and place._wet>.81,"Frost and rain")
	world.regions._dress.set_weather(0,.0)
	place.refresh()
	_check(place._cold==.0 and place._wet==.0,"Thaw")


func _run_episode() -> void:
	game._close()
	var window: Window = game.get_window()
	if window.focus_exited.is_connected(game._focus_lost):
		window.focus_exited.disconnect(game._focus_lost)
	actor = game.player
	var site: Vector3 = world.point("brod_plaza")
	actor.global_position = site+Vector3.UP*.47
	world.regions.follow(site,true)
	for i in 6:
		await physics_frame
	place = _find()
	_check(is_instance_valid(place),"Streamed parcel present")
	if not is_instance_valid(place):
		return
	centre = place.global_position
	_check((centre-Vector3.UP*Rotunda.RISE+Vector3.BACK*5.).distance_to(site)<.011,"Same square and map pin")
	var triangles := 0
	var calls := 0
	for child: Node in place.get_children():
		if child is MeshInstance3D and not child.name=="Silhouette":
			for i in child.mesh.get_surface_count():
				triangles += int(child.mesh.surface_get_array_index_len(i)/3.)
				calls += 1
	print("Rotunda body ",triangles," triangles in ",calls," main surfaces")
	_check(calls<=4 and triangles<36000,"Bounded draw cost")
	_furniture()
	_apron()
	_clock()
	await _earlier_visit()
	# The first three are literal Brod resident routes in neighbourhood_walks.
	await _lane(Vector2(-12.,4.7),Vector2(11.,4.7))
	await _lane(Vector2(-9.,-1.9),Vector2(-9.,10.))
	await _lane(Vector2(-9.,10.),Vector2(8.,10.))
	await _lane(Vector2(11.,4.7),Vector2(-12.,4.7))
	await _lane(Vector2(.0,14.8),Vector2(.0,3.19))
	await _lane(Vector2(-4.,-14.8),Vector2(-4.,11.2))
	await _lane(Vector2(12.1,-14.),Vector2(5.31,4.59))
	await _rim()
	# Evict the complete cell. Rebuilding it cannot retain its old lights,
	# physical shapes or references to materials owned by that tile.
	var old: int = place.get_instance_id()
	world.regions.follow(Vector3(1750.,.0,-1750.),true)
	for i in 3:
		await process_frame
	_check(not is_instance_valid(place),"Old plaza released")
	world.regions.follow(site,true)
	for i in 4:
		await physics_frame
	place = _find()
	_check(is_instance_valid(place) and place.get_instance_id()!=old,"Freshly streamed plaza")
	_check(absf(_ray(Vector2(.0,5.)))<.012,"Walk restored after travel")
	print("Rotunda ",frames," walk ticks, ",checks," checks, ",failures," failures")

