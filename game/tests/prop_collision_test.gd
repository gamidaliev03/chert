extends SceneTree
## Run Godot --headless --fixed-fps 60 --path game --script res://tests/prop_collision_test.gd.
const Block := preload("res://world/neighborhood.gd")
const Dressing := preload("res://world/dressing.gd")
const Regions := preload("res://world/regions.gd")
const Population := preload("res://sim/population.gd")
const Walker := preload("res://core/walker.gd")
const Car := preload("res://core/car.gd")

class Pose extends Node3D:
	func pose(_speed: float,_seated: bool,_delta: float) -> void:
		pass

var failed := 0
var contacts := {}
var hero: Walker
var car: Car
var regions: Regions

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool,title: String) -> void:
	print("PASS " if ok else "FAIL ",title)
	if not ok:
		failed+=1

func _walk(start: Vector3,yaw: float,ticks: int,crouched := false) -> Vector3:
	contacts.clear()
	hero.global_position=start
	hero.stop()
	hero.heading=yaw
	hero.set_crouched(crouched)
	Input.action_press("move_forward")
	for i in ticks:
		await physics_frame
		hero.walk(1./60.)
		for index in hero.get_slide_collision_count():
			var hit:=hero.get_slide_collision(index)
			contacts[hit.get_collider_id()]=true
	Input.action_release("move_forward")
	return hero.global_position

func _hit(a: Vector3,b: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func _run() -> void:
	for action in ["move_forward","move_back","move_left","move_right","run","jump"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	root.add_child(Block.new())
	var art := Dressing.new()
	root.add_child(art)
	regions=Regions.new()
	regions.configure(Population.new({}))
	root.add_child(regions)
	hero=Walker.new()
	root.add_child(hero)
	hero.visual=Pose.new()
	hero.add_child(hero.visual)
	car=Car.new()
	root.add_child(car)
	await physics_frame
	await physics_frame
	var stopped:=await _walk(Vector3(-3.5,.03,153.3),0.,85)
	_check(stopped.z>150.97 and stopped.z<151.7,"walker stops at bent sidewalk trunk")
	var passed:=await _walk(Vector3(-2.50,.03,153.3),0.,85)
	_check(passed.z<149.3,"walker passes beside trunk under canopy")
	stopped=await _walk(Vector3(3.14,.04,28.5),0.,75)
	_check(stopped.z>26.58 and stopped.z<27.05,"walker stops at street sign post")
	passed=await _walk(Vector3(3.76,.04,28.5),0.,75)
	_check(passed.z<25.2,"standing walker passes under side of overhead sign")
	var board: StaticBody3D
	for child in art.get_children():
		if child is StaticBody3D and is_equal_approx(child.position.z,111.0):
			board=child
			break
	if board!=null:
		var start:=board.to_global(Vector3(-2.34,-board.position.y+.03,2.1))
		stopped=await _walk(start,board.rotation.y,80)
		var local:=board.to_local(stopped)
		_check(contacts.has(board.get_instance_id()) and (local.z>-.25 or absf(local.x+2.34)>=.36),"turned billboard support stops or deflects walker around visible post")
		start=board.to_global(Vector3(0.,-board.position.y+.03,2.1))
		passed=await _walk(start,board.rotation.y,80)
		_check(board.to_local(passed).z< -1.25,"space between billboard posts is walkable")
		_check(not _hit(board.to_global(Vector3(0,.3,1)),board.to_global(Vector3(0,.3,-1))).is_empty(),"billboard panel is solid at its real height")
	else:
		_check(false,"billboard present")
	var rock:=Vector3(-19.9,0.,72.4)
	stopped=await _walk(rock+Vector3(0,.04,2.3),0.,90)
	_check(stopped.z>72.7 and stopped.z<73.7,"walker stops at boulder")
	passed=await _walk(rock+Vector3(1.55,.04,2.3),0.,90)
	_check(passed.z<71.1,"open verge beside boulder")
	hero.position=Vector3(40,10,140)
	await _drive(rock,"boulder")
	await _drive(Vector3(3.25,0,199.4),"street sign")
	if board!=null:
		car.global_position=board.to_global(Vector3(0,-board.position.y+.01,5.3))
		car.rotation.y=board.rotation.y
		car.reset_motion()
		for i in 130:
			await physics_frame
			car.step_controls(1./60.,1.,0.)
		_check(board.to_local(car.global_position).z< -2.0,"sedan drives through clear billboard opening")
	for z in [26.3,111.0]:
		car.global_position=Vector3(12.25,.01,z+5.2)
		car.rotation.y=0.0
		car.reset_motion()
		for i in 135:
			await physics_frame
			car.step_controls(1./60.,1.,0.)
		_check(car.global_position.z<z-2.0,"billboard leaves the traffic lane clear at z=%s" % z)
	await _stream_roundtrip()
	print("PROP_COLLISIONS ",failed)
	quit(1 if failed else 0)

func _drive(at: Vector3,label: String) -> void:
	car.global_position=at+Vector3(0,.025,5.9)
	car.rotation.y=0.
	car.reset_motion()
	var impact:=0.
	for i in 125:
		await physics_frame
		car.step_controls(1./60.,1.,0.)
		impact=maxf(impact,car.collision_speed)
	_check(car.position.z>at.z+1.55 and car.position.z<at.z+3.4 and impact>.55,"sedan hull hits "+label)

func _stream_roundtrip() -> void:
	var focus:=Vector3(730,10,440)
	regions.follow(focus,true)
	await physics_frame
	await physics_frame
	var trunk: CollisionShape3D
	var hit_cell: Vector2i
	for cell: Vector2i in regions._cells:
		var parcels: Node = regions._cells[cell].get_node_or_null("ParcelCollision")
		if parcels==null:
			continue
		for shape in parcels.get_children():
			if shape is CollisionShape3D and shape.shape is CylinderShape3D and shape.shape.height>1.56 and absf(shape.basis.y.x)+absf(shape.basis.y.z)>.04:
				trunk=shape
				hit_cell=cell
				break
		if trunk!=null:
			break
	if trunk==null:
		_check(false,"existing woodland tile has a procedural solid trunk")
		return
	var pos:=trunk.global_position
	var a:=pos+Vector3.BACK
	var b:=pos+Vector3.FORWARD
	var result:=_hit(a,b)
	_check(not result.is_empty() and result.collider==trunk.get_parent(),"streamed regional tree hits on trunk axis")
	regions.follow(Vector3(-1150,20,800),true)
	for i in 3:
		await process_frame
		await physics_frame
	_check(not regions._cells.has(hit_cell) and _hit(a,b).is_empty(),"unloaded tree has no ghost physics")
	regions.follow(pos,true)
	await physics_frame
	await physics_frame
	result=_hit(a,b)
	_check(not result.is_empty() and result.collider.name=="ParcelCollision","same regional tree collision returns on reload")
