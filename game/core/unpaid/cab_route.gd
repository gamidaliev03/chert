extends RefCounted

## Sadovaya's stops are bays on the same street. Joining whole public routes
## sent a passenger to the far end of town and back past the very same bay.
const Curves := preload("res://world/civil_routes.gd")


static func bay(regions, stop: String) -> Vector3:
	var point: Vector3 = regions.stop(stop)
	if stop == "brod_station":
		point.x = 3.87
	elif stop in ["brod_market","brod_sadovaya"]:
		point.x = 14.96
	elif stop == "brod_pier":
		# Leave the two doors clear of the ticket barrier on the jetty.
		point.x += .86
		point.z += 1.93
		point.y = regions.height_at(point.x,point.z)
	point.y += .055
	return point


static func _curve(at: Vector3, lane: float, forward: float, leaving: bool) -> PackedVector2Array:
	var start := Vector2(at.x,at.z)
	var course := PackedVector2Array()
	var parked := (1. if at.x < 9.2 else -1.) * (1. if leaving else -1.)
	if at.z > 220. or is_equal_approx(forward, parked):
		for i in 8:
			var f := float(i) / 7.
			course.append(Vector2(lerpf(at.x, lane, smoothstep(.0,1.,f)),at.z + forward * f * 9.8))
	else:
		# A half circle in the road turns the passenger door towards the kerb.
		var radius := .5 * absf(lane - start.x)
		for i in 16:
			var theta := PI * float(i) / 15.
			course.append(Vector2(lerpf(at.x,lane,.5-.5*cos(theta)),at.z - forward * radius * sin(theta)))
	return course


static func _coast(regions, inbound: bool) -> PackedVector3Array:
	var coast: PackedVector3Array = regions.route("brod_market","brod_pier")
	var result := PackedVector3Array()
	var pier := bay(regions,"brod_pier")
	# Stay in the same lane as the regular bus. A centre-line route would
	# meet an oncoming bus head-on even though the other lane was empty.
	for i in range(1,coast.size()-1):
		var at := coast[i]
		if at.z < 226.:
			continue
		var forward := coast[i-1].direction_to(coast[i+1])
		var shoulder := Vector3(-forward.z, .0, forward.x).normalized()
		var slip := smoothstep(pier.z-37.,pier.z-14.,at.z)
		var next := at + shoulder * (-1.61 if inbound else 1.61)
		next.x = lerpf(next.x,pier.x,slip)
		next.y = regions.height_at(next.x,next.z) + .069
		result.append(next)
	if not result.is_empty():
		result.append(pier)
	return result


static func build(regions, origin: String, destination: String) -> PackedVector3Array:
	var a := bay(regions,origin)
	var b := bay(regions,destination)
	var rest := PackedVector3Array()
	if "brod_pier" in [origin,destination]:
		rest = _coast(regions,origin == "brod_pier")
		if rest.is_empty():
			return rest
		if origin == "brod_pier":
			a = rest[0]
		else:
			b = rest[0]
	var lane := 7.1 if b.z > a.z else 11.7
	var forward := signf(b.z - a.z)
	var path := _curve(a,lane,forward,true)
	var park := _curve(b,lane,-forward,false)
	park.reverse()
	path.append_array(park)
	var street := Curves._round(regions,path,false).get_baked_points()
	if street.size() < 2:
		return PackedVector3Array()
	if not rest.is_empty():
		if origin == "brod_pier":
			rest.reverse()
			rest.append_array(street.slice(1))
			return rest
		street.append_array(rest.slice(1))
	return street
