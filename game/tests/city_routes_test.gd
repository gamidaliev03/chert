extends SceneTree

## Godot --headless --fixed-fps 60 --path game --script res://tests/city_routes_test.gd
## Exercise the real player capsule, the first side streets and the working quay.
const Block := preload("res://world/neighborhood.gd")
const Dressing := preload("res://world/dressing.gd")
const Rooms := preload("res://world/friday_places.gd")
const Regions := preload("res://world/regions.gd")
const Venues := preload("res://world/venue_anchors.gd")
const Walker := preload("res://core/walker.gd")

class Pose extends Node3D:
	func pose(_speed: float,_seated: bool,_delta: float) -> void:
		pass

var walker: Walker
var fields: Regions
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool,message: String) -> void:
	if not ok:
		failed += 1
		print("FAIL ",message)


func _run() -> void:
	for action in ["move_forward","move_back","move_left","move_right","run","jump"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var block := Block.new()
	root.add_child(block)
	root.add_child(Dressing.new())
	root.add_child(Rooms.new())
	fields = Regions.new()
	root.add_child(fields)
	_survey_bank(block)
	var west_map := fields.brod_streets(Rect2(-212,126,40,40))
	_check(west_map.any(func(line): return line.kind == "road" and line.start == Vector2(-193,146)),
		"Western city roads appear on the street plan")
	_check(west_map.any(func(line): return line.kind == "building"),
		"Western city frontages appear on the street plan")
	var local_map := fields.radar_geometry(Rect2(37,121,7,10))
	_check(local_map.any(func(line): return line.kind == "building" and absf(line.start.x-38.51)<.1),
		"Station platform appears on the radar")
	walker = Walker.new()
	walker.visual = Pose.new()
	walker.add_child(walker.visual)
	root.add_child(walker)
	var sites := Venues.new()
	root.add_child(sites)
	_check(sites.configure(fields),"Venue fixtures load")
	sites.follow(Vector3(0.,0.,143.))
	await physics_frame
	await physics_frame
	for row in [[-8.15,207.45],[-8.15,208.92],[-9.,143.7],[-9.,144.55],[-9.,145.48],[-11.,79.70],[-11.,80.64],[-9.26,59.68]]:
		var west := Vector3(row[0],0.,row[1])
		var east := Vector3(.74,0.,row[1])
		await _walk(west,east)
		await _walk(east,west)
	# One continuous pavement to the morning shift and the market.
	Input.action_press("run")
	await _walk(Vector3(2.42,.0,208.65),Vector3(2.42,.0,26.))
	for edge: float in [1.82,3.02]:
		await _walk(Vector3(edge,.0,208.65),Vector3(edge,.0,48.))
	await _walk(Vector3(17.131,.0,117.5),Vector3(25.4,-.19,117.5))
	await _walk(Vector3(30.1,-.105,126.),fields.stop("brod_rail_station"))
	Input.action_release("run")
	await _walk(Vector3(.64,0.,208.81),Vector3(.64,0.,143.7))
	await _walk(Vector3(.64,0.,143.7),Vector3(.64,0.,59.91))
	await _walk(Vector3(.64,0.,61.16),Vector3(16.03,0.,61.16))
	await _walk(Vector3(.64,0.,64.65),Vector3(-9.26,0.,59.68))
	await _walk(Vector3(-8.495,0.,61.1725),Vector3(-9.26,.0,59.68))
	await _walk(Vector3(16.03,0.,63.58),Vector3(30.11,0.,63.58))
	await _walk(Vector3(30.11,0.,63.58),Vector3(16.03,0.,63.58))
	await _walk(Vector3(16.03,0.,64.65),Vector3(30.11,0.,64.65))
	await _walk(Vector3(30.20,0.,53.83),Vector3(30.20,3.60,64.68))
	await _walk(Vector3(30.20,3.60,64.68),Vector3(33.4,3.60,64.68))
	await _walk(Vector3(30.20,3.60,64.68),Vector3(30.20,0.,53.83))
	await _walk(Vector3(36.05,.0,68.93),Vector3(36.05,.0,64.51))
	for at: Vector2 in [Vector2(16.93,64.09),Vector2(15.44,64.27),Vector2(29.11,63.68),
			Vector2(31.11,63.72),Vector2(24.25,63.20)]:
		var shape := PhysicsShapeQueryParameters3D.new()
		shape.shape = walker.capsule
		shape.collision_mask = 1
		shape.transform = Transform3D(Basis.IDENTITY,Vector3(at.x,.877,at.y))
		_check(root.world_3d.direct_space_state.intersect_shape(shape,1).is_empty(),"Blocked character position %s" % at)
	await _walk(Vector3(.64,0.,192.85),Vector3(46.6,0.,192.85))
	await _walk(Vector3(46.6,0.,192.85),Vector3(.64,0.,192.85))
	await _walk(Vector3(50.75,.17,239.73),Vector3(50.75,0.,208.19))
	await _walk(Vector3(30.67,-.145,242.12),Vector3(44.5,-.08,242.32))
	await _walk(Vector3(44.5,-.08,242.32),Vector3(50.75,.17,239.73))
	var camp := fields.site("river_camp")
	await _walk(Vector3(16.19,.0,-9.561),Vector3(22.646,.0,-10.33))
	await _walk(Vector3(22.646,.0,-10.33),camp)
	await _walk(camp,Vector3(25.,-.125,-17.741))
	await _walk(camp,Vector3(22.646,.0,-10.33))
	var ticket := Vector3(65.9,fields.height_at(65.9,226.04),226.04)
	await _walk(Vector3(65.9,fields.height_at(65.9,232.023),232.023),ticket)
	var wheel = get_first_node_in_group("brod_ferris")
	_check(wheel!=null and wheel.cars.size()==12,"Ferris cabin rig")
	if wheel:
		wheel.controlled=true
		wheel.close_view(true)
		_check(not wheel.front_frame.visible and not wheel.front_ring.visible and wheel.cars[0].visible,"Portrait sightline is clear")
		wheel.close_view(false)
		_check(wheel.front_frame.visible and wheel.front_ring.visible,"Wide shot restores supports")
		wheel.set_angle(PI)
		_check(wheel.cars[0].global_position.y>18.65,"Wheel rises")
		_check(wheel.cars[0].global_basis.y.dot(Vector3.UP)>.999,"Wheel passenger stays upright")
		wheel.set_angle(.0)
		_check(absf(wheel.cars[0].global_position.y-3.738)<.01,"Wheel boarding height")
		wheel.controlled=false
	Input.action_press("run")
	await _walk(Vector3(25.4,-.19,96.2),Vector3(16.85,.0,96.2))
	await _walk(Vector3(25.4,-.19,96.2),Vector3(16.85,.0,98.91))
	await _walk(Vector3(-25.61,-.19,121.98),Vector3(-20.08,.0,121.98))
	Input.action_release("run")
	_check(failed==0,"The introductory route stays clear with leisure lots loaded")
	print("Sadovaya two-way routes | failures ",failed)
	# Survey physical entrances, not map symbols. A river bend cutting
	# through a town used to put jobs and housing under the water plane.
	for points: Dictionary in [fields._homes,fields._sites,fields._stops]:
		for id in points:
			var point: Vector3 = points[id]
			_check(point.y>Regions.Terrain.SEA,"Underwater entrance "+str(id))
	for id in sites._venues:
		_check(sites._venues[id].point.y>Regions.Terrain.SEA,"Underwater venue "+str(id))
	var yar := fields.stop("yar_station")
	sites.follow(yar)
	fields.follow(yar,true)
	await physics_frame
	await physics_frame
	var fishing := yar+Vector3(5.35,.0,-10.5)
	fishing.y = fields.height_at(fishing.x,fishing.z)
	var bridge := fields.point("yar")
	var yard := fields.point("yar","neighbors")
	await _walk(yar,fishing)
	await _walk(fishing,yard)
	await _walk(yar,bridge)
	await _walk(bridge,yar)
	sites.follow(fields.stop("brod_pier"))
	fields.follow(fields.stop("brod_pier"),true)
	fields.banquet_stage(true)
	await physics_frame
	await physics_frame
	var start := fields.stop("brod_pier")
	var table := fields.banquet_point("table")
	var desk := fields.banquet_point("desk")
	var helm := fields.banquet_point("horn")
	await _walk(Vector3(360.,.17,1539.38),Vector3(385.5,.1,1539.38))
	await _walk(Vector3(385.5,.1,1539.38),Vector3(385.5,.1,1544.80))
	await _walk(Vector3(385.5,.1,1544.80),Vector3(385.5,.1,1539.38))
	await _walk(Vector3(385.5,.1,1539.38),Vector3(360.,.17,1539.38))
	await _walk(Vector3(352.627,.18,1539.37),Vector3(352.627,.058,1559.91))
	var turn := Vector3(start.x,table.y,desk.z)
	var gangway := Vector3(helm.x,table.y,table.z+.4)
	await _walk(start,turn)
	await _walk(turn,desk)
	await _walk(desk,table)
	await _walk(table,gangway)
	await _walk(gangway,helm)
	await _walk(helm,gangway)
	await _walk(gangway,desk)
	await _walk(turn,start)
	walker.position = start+Vector3.UP*.048
	for key: String in ["desk","table","guest1","guest2","guest3","guest4","guest5","pilot","crew","captain","horn"]:
		var p := fields.banquet_point(key)
		_check(p.is_finite(),"Missing stage mark "+key)
		var shape := PhysicsShapeQueryParameters3D.new()
		shape.shape = walker.capsule
		shape.collision_mask = 1
		shape.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP*.861)
		var hits := root.world_3d.direct_space_state.intersect_shape(shape,1)
		_check(hits.is_empty(),"Obstructed guest station "+key)
		_check(absf(_ground(p)-p.y)<.039,"Guest feet float at "+key)
	_check(fields.height_at(helm.x,helm.z)<-.9,"The launch sits over water")
	fields.banquet_stage(true,"sailed")
	await physics_frame
	for i in 72:
		await physics_frame
	_check(fields.banquet_point("pilot").z>helm.z+.125,"The launch leaves its berth")
	_check(_ground(helm)<-.44,"No invisible collision deck remains after departure")
	fields.banquet_stage(false)
	fields.banquet_stage(true,"sailed")
	await physics_frame
	_check(not fields._harbor._boat.visible,"Loading an ending cannot replay the voyage")
	fields.banquet_stage(true,"party")
	await physics_frame
	_check(absf(_ground(helm)-helm.y)<.035,"The picnic leaves a usable boat")
	fields.banquet_stage(false)
	var island := fields.stop("advokatura_pier")
	fields.follow(island,true)
	await physics_frame
	await physics_frame
	var island_end := island+Vector3(0.,.15,16.2)
	await _walk(island,island_end)
	await _walk(island_end,island)
	print("City routes and banquet | failures ",failed)
	quit(0 if failed==0 else 1)


func _survey_bank(block:Block) -> void:
	# Compare the actual irregular mesh, not another copy of the hill formula.
	var count := 0
	var error := .0
	for patch in block._bank.get_children():
		if not patch is MeshInstance3D or patch.material_override!=block._bank._hills:
			continue
		var faces:PackedVector3Array = patch.mesh.get_faces()
		for i in range(0,faces.size(),3):
			var p := (faces[i]+faces[i+1]+faces[i+2])/3.
			error = maxf(error,absf(Block.RIVER.sample(p.x,p.z)-p.y))
			count += 1
	_check(count>10000 and error<.0003,"Shore faces %d, largest sampling error %.6f m" % [count,error])
	for p:Vector2 in [Vector2(-137.,-105.),Vector2(-31.,-134.),Vector2(24.,-133.),Vector2(83.,-122.)]:
		_check(fields.height_at(p.x,p.y)>=Block.RIVER.sample(p.x,p.y)-.001,
			"Navigation reached the buried regional surface at %s" % p)
	var roots := 0
	for id:String in ["RiverPines","RiverBirches"]:
		var trees := block.get_node(id) as MultiMeshInstance3D
		for i in trees.multimesh.instance_count:
			var pose := trees.multimesh.get_instance_transform(i)
			var p:Vector3 = pose.origin-pose.basis.y*trees.multimesh.mesh.size.y*.5
			var here := Vector2(p.x,p.z)
			_check(p.y<Block.RIVER.sample(p.x,p.z) and not Block.RIVER.near_track(here),
				"Floating trunk or tree on the track at %s" % p)
			roots += 1
	_check(roots>100,"Both woods survived the track clearance")
	for point in fields.rail_route(Regions.RAIL_FROM,Regions.RAIL_TO):
		if point.z<-20. and point.z>-380.:
			_check(point.y>=Block.RIVER.sample(point.x,point.z)+.052,"Tunnel under the riverbank at %s" % point)
	print("Shoreline | %d collision faces, %d tree roots, max difference %.6f m" % [count,roots,error])


func _ground(point: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.137,point+Vector3.DOWN*6.,1)
	var hit := root.world_3d.direct_space_state.intersect_ray(ray)
	return hit.position.y if hit else -INF


func _walk(from: Vector3,to: Vector3) -> void:
	walker.position = from+Vector3.UP*.043
	walker.stop()
	var delta := to-from
	delta.y = 0.
	walker.heading = atan2(-delta.x,-delta.z)
	var length := delta.length()
	var along := delta.normalized()
	Input.action_press("move_forward")
	var drift := 0.
	for i in ceili(length*60./Walker.WALK_SPEED)+19:
		await physics_frame
		walker.walk(1./60.)
		var at := walker.position
		drift = maxf(drift,absf((at-from).cross(along).y))
		if (at-from).dot(along)>=length-.024:
			break
	Input.action_release("move_forward")
	var gap := Vector2(to.x-walker.position.x,to.z-walker.position.z).length()
	_check(gap<.147 and drift<.175 and absf(walker.position.y-to.y)<.32,
		"Walk %s → %s stopped at %s, drift %.2f" % [from,to,walker.position,drift])

