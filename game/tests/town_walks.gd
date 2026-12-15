extends SceneTree

## --headless --path game --script res://tests/town_walks.gd
## Real collision checks for town additions. The original markers, shops,
## private homes and their residents keep their own interaction volumes.
const Regions := preload("res://world/regions.gd")
const Venues := preload("res://world/venue_anchors.gd")
const Survey := preload("res://world/towns/survey.gd")
const Night := preload("res://world/kunis_night.gd")
const RAYS := 144
var regions: Regions
var fronts: Venues
var probe := PhysicsShapeQueryParameters3D.new()
var base: Vector2
var current: String
var tested := 0
var failures := {}
var active := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	regions = Regions.new()
	root.add_child(regions)
	fronts = Venues.new()
	root.add_child(fronts)
	var places := []
	for data: String in [Venues.CATALOG_PATH,"res://world/data/kunis_night_places.json"]:
		places.append_array(JSON.parse_string(FileAccess.get_file_as_string(data)).places)
	if not fronts.configure(regions,places):
		printerr(fronts.last_error)
		quit(1)
		return
	var shape := CapsuleShape3D.new()
	shape.radius = .39
	shape.height = 1.74
	probe.shape = shape
	probe.collision_mask = 1
	for id: String in Survey.TOWNS:
		current = id
		base = regions._towns[id]
		var before := tested
		var stop := regions.stop(id+"_station")
		regions.follow(stop,true)
		fronts.follow(stop)
		await physics_frame
		await physics_frame
		_arrivals(stop)
		_sightlines(stop)
		_through_routes()
		_approaches()
		if id=="bereg":
			var street := regions.site("kunis_night")
			regions.follow(street,true)
			fronts.follow(street)
			await physics_frame
			await physics_frame
			for strip: PackedVector2Array in Night.walks():
				for i in range(1,strip.size()):
					_route("kunis_night",strip[i-1]-base,strip[i]-base)
		print("Walks ",id,": ",tested-before," poses, ",Survey.parcels(id).size()," infill lots")
	regions.follow(regions.stop("brod_station"),true)
	await process_frame
	await physics_frame
	if not get_nodes_in_group("town_solids").is_empty():
		failures["unload"] = "Previous town still live in Brod"
	for key: String in failures:
		printerr("Blocked ",key," ",failures[key])
	print("Town walks ",tested," poses, ",failures.size()," failures")
	fronts.free()
	regions.free()
	await process_frame
	quit(0 if failures.is_empty() and tested>3000 else 1)


func _arrivals(stop: Vector3) -> void:
	var key := current+"_station"
	for offset: Vector2 in [Vector2(.7,2.6),Vector2(.7,4.1),Vector2(-.15,1.76),Vector2(1.75,.21)]:
		var at := Vector2(stop.x,stop.z) + offset
		_route("arrival "+str(offset),at-base,Vector2(4.6,4.9))
		if regions.nearest_stop(regions._surface_point(at),5.) != key:
			failures[key] = "Station lost its boarding area"
	_route("shelter",Vector2(4.6,4.9),Vector2(7.61,3.31))


func _through_routes() -> void:
	# Match both the junction itself and the walking line offset by the
	# neighbouring crowd manager.
	var fork := Vector2(3.8,3.7)
	for end: Vector2 in [Vector2(-29,17),Vector2(38,17),Vector2(-18,-21),Vector2(30,-19)]:
		var shoulder := end.direction_to(fork).orthogonal()*.64
		for k: float in [-1.,.0,1.]:
			_route("junction "+str(end)+" "+str(k),fork+shoulder*k,end+shoulder*k)
	_route("station",Vector2(5.9,-11.3),Vector2(5.9,14))
	_route("crossing",Vector2(-9.3,6.3),Vector2(19,6.3))
	_route("landmark",Vector2(1.3,4.6),Vector2(-10.8,-10.8))
	_route("bench",Vector2(-19.8,-10.1),Vector2(11.1,-8.6))
	_route("store",Vector2(17.1,-20.3),Vector2(17.1,-4.3))
	_parallel("square",Vector2(-14.8,-13.8),11.)
	_parallel("shop",Vector2(15.1,-12.3),12.)
	var job := regions.site("employer_"+current)
	var entry := Vector2(job.x,job.z)-base
	if job.is_finite():
		_route("employer",entry,entry+Vector2(0,8))
		_route("workyard",entry+Vector2(0,8),entry+Vector2(11,8))
	var mall := regions.site("mall_"+current)
	if mall.is_finite():
		_parallel("mall",Vector2(mall.x,mall.z)-base,14.)
	else:
		_parallel("trade",Vector2(-48,12),15.)
	var bay := Vector2(4.6,4.9)
	_route("to_square",bay,Vector2(-14.8,-13.8))
	_route("to_neighbors",bay,Vector2(15.1,-12.3))
	_route("to_wc",bay,Vector2(-7.98,15.43))
	if current=="yar":
		_route("fishing",bay,Vector2(9.95,-5.6))
		_route("fishing_bench",Vector2(9.95,-5.6),Vector2(15.1,-12.3))


func _approaches() -> void:
	for key: String in fronts._venues:
		var shop: Dictionary = fronts._venues[key]
		if shop.settlement != current:
			continue
		var approach := Vector2(shop.point.x,shop.point.z)-base
		var inside := Vector2(shop.inside.x,shop.inside.z)-base
		for side: float in [-.91,.0,.91]:
			_route(key,approach+Vector2(side,0),inside+Vector2(side,0))
	for source: Dictionary in [regions._homes,regions._sites]:
		for key: String in source:
			var door: Vector3 = source[key]
			var offset := Vector2(door.x,door.z)-base
			if absf(offset.x)>218. or absf(offset.y)>142.:
				continue
			active = key
			_pose(door)


func _parallel(label: String,at: Vector2,radius: float) -> void:
	for h: float in [1.,4.8,-3.3]:
		_route(label+" "+str(h),at+Vector2(-radius,h),at+Vector2(radius,h))


func _route(label: String,a: Vector2,b: Vector2) -> void:
	active = label
	var length := maxi(1,ceili(a.distance_to(b)/.32))
	for i in length+1:
		_pose(regions._surface_point(base + a.lerp(b,float(i)/length)))


func _pose(p: Vector3) -> void:
	probe.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP)
	tested += 1
	for hit: Dictionary in root.world_3d.direct_space_state.intersect_shape(probe,16):
		var body: Node3D = hit.collider
		if body.is_in_group("town_solids"):
			var at := Vector2(p.x,p.z)-base
			failures.get_or_add(current+" "+active,[at.snapped(Vector2.ONE*.01),body.name,hit.shape])


func _sightlines(stop: Vector3) -> void:
	# An upper view over parked cars includes only continuous building volumes.
	# Mask out the station canopy itself by aiming above its roof.
	var origin := stop+Vector3.UP*4.42
	var near := 0
	var middle := 0
	var far := 0
	var dist := PackedFloat32Array()
	for i in RAYS:
		var dir := Vector3.BACK.rotated(Vector3.UP,TAU*i/RAYS)
		var query := PhysicsRayQueryParameters3D.create(origin,origin+dir*117.,1)
		var hit := root.world_3d.direct_space_state.intersect_ray(query)
		var d := 117. if hit.is_empty() else origin.distance_to(hit.position)
		if d<32.:
			near += 1
		if d<64.:
			middle += 1
		if d<116.:
			far += 1
		dist.append(d)
	dist.sort()
	print("Sightlines at ",current," station, ",RAYS," rays: <=32/64/116 m ",Vector3i(near,middle,far)," median ",snappedf(dist[RAYS/2],.1)," m")
	if middle<.66*RAYS or far<.75*RAYS:
		failures[current+" density"] = [middle,far]

