extends SceneTree
## --headless --path game --script res://tests/town_drives.gd
## Use the same curves and solids as the moving vehicles. Test both passenger
## and driver's lanes, including the loading courts and the Kunis evening street.
const Regions := preload("res://world/regions.gd")
const Venues := preload("res://world/venue_anchors.gd")
const Civil := preload("res://world/civil_routes.gd")
const Goods := preload("res://world/factory_routes.gd")
const Freighter := preload("res://core/factory_freight.gd")
const IDS := ["yar","plyos","tumannyi_log","bereg"]
var regions: Regions
var fronts: Venues
var probe := PhysicsShapeQueryParameters3D.new()
var center: Vector2
var label: String
var tested := 0
var failures := {}

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	regions = Regions.new()
	root.add_child(regions)
	fronts = Venues.new()
	root.add_child(fronts)
	var booking := []
	for path: String in [Venues.CATALOG_PATH, "res://world/data/kunis_night_places.json"]:
		booking.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)).places)
	assert(fronts.configure(regions, booking))
	var cargo := {}
	for factory: String in Goods.Freight.ORDERS:
		var curve := Goods.plan(regions, factory)
		assert(curve.get_baked_length()>12.)
		cargo[factory] = curve
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.17,1.73,6.45)
	probe.shape = shape
	probe.collision_mask = 1
	for id: String in IDS:
		var stop := regions.stop(id+"_station")
		center = regions._towns[id]
		regions.follow(stop,true)
		fronts.follow(stop)
		await physics_frame
		await physics_frame
		var before := tested
		# Check a body's clearance on the carriageway and the offset public bus.
		for key: String in regions._roads:
			var pair := key.split("/")
			if not (pair[0].ends_with("_station") and pair[1].ends_with("_station")):
				continue
			var road: PackedVector3Array = regions._roads[key]
			if not _in_town(road):
				continue
			label = key
			_path(road)
			label += " (civil)"
			_path(Civil.bus_leg(regions,pair[0],pair[1]).get_baked_points())
		for gate: String in cargo:
			label = gate
			var path: Curve3D = cargo[gate]
			var points := path.get_baked_points()
			var dist := 0.
			for i in range(1, points.size()):
				var step := points[i-1].distance_to(points[i])
				if _near(points[i]) and dist+step >= Freighter.PAD and dist <= path.get_baked_length()-Freighter.PAD:
					var along := clampf(dist,Freighter.PAD,path.get_baked_length()-Freighter.PAD)
					var ahead := path.sample_baked(along+.75)-path.sample_baked(along-.75)
					_sample(path.sample_baked(along),ahead)
				dist += step
		if id=="bereg":
			var night := regions.site("kunis_night")
			fronts.follow(night)
			await physics_frame
			await physics_frame
			label = "kunis_night"
			for path: PackedVector2Array in Regions.KunisNight.walks():
				for i in 72:
					var pt := path[0].lerp(path[1], i/71.)
					var foot := regions._surface_point(pt)
					# A narrow head-height segment runs along each pavement.
					var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.5,foot+Vector3.UP*1.65,1)
					assert(root.world_3d.direct_space_state.intersect_ray(ray).is_empty(),str(foot))
			for i in 143:
				_sample(regions._surface_point(center+Vector2(38.+i,48)),Vector3.RIGHT)
		print("Vehicle checks ",id,"  ",tested-before,"  issues ",failures.size())
	for key: String in failures:
		printerr(key," ",failures[key])
	fronts.queue_free()
	regions.queue_free()
	await process_frame
	print("Town drives ",tested," poses, ",failures.size()," failures")
	quit(0 if failures.is_empty() and tested>1000 else 1)


func _near(p: Vector3) -> bool:
	return absf(p.x-center.x)<137. and absf(p.z-center.y)<133.


func _in_town(path: PackedVector3Array) -> bool:
	for p in path:
		if _near(p):
			return true
	return false


func _path(path: PackedVector3Array) -> void:
	for i in range(1,path.size()):
		if not _near(path[i]):
			continue
		var a := path[i-1]
		var b := path[i]
		var count := maxi(1,ceili(a.distance_to(b)/.8))
		for j in count:
			_sample(a.lerp(b,float(j)/count),b-a)


func _sample(at: Vector3, ahead: Vector3) -> void:
	if ahead.length_squared()<.0001:
		return
	tested += 1
	var towards := Basis.looking_at(ahead.normalized(),Vector3.UP)
	probe.transform = Transform3D(towards,at+Vector3.UP*1.58)
	var hits := root.world_3d.direct_space_state.intersect_shape(probe, 6)
	for contact: Dictionary in hits:
		var body: CollisionObject3D = contact.collider
		if body.name in ["GroundCollision","RoadCollision"]:
			continue
		var child := body.shape_owner_get_owner(body.shape_find_owner(contact.shape)) as CollisionShape3D
		var key := "%s: %s[%s]" % [label,body.get_path(),contact.shape]
		if not failures.has(key):
			var p := (Vector2(at.x,at.z)-center).snapped(Vector2.ONE*.01)
			var c := child.global_position
			var here := (Vector2(c.x,c.z)-center).snapped(Vector2.ONE*.01)
			failures[key] = "at %s, obstacle %s, height %.2f" % [p,here,c.y-at.y]
