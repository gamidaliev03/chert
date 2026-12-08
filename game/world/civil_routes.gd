extends RefCounted

const SADOVAYA := [
	Vector2(7.1, 27),
	Vector2(7.1, 224),
	Vector2(5.5, 227.5),
	Vector2(-11, 228.6),
	Vector2(-28, 222.7),
	Vector2(-46.6, 212.7),
	Vector2(-46.6, 147.5),
	Vector2(-117.8, 147.5),
	Vector2(-118.5, 212.5),
	Vector2(-51, 212.5),
	Vector2(-29, 225),
	Vector2(-11, 231.5),
	Vector2(8.5, 231.5),
	Vector2(11.7, 227.5),
	Vector2(11.7, 28),
	Vector2(11.2, 25.7),
	Vector2(9.5, 24.8),
	Vector2(7.7, 25.4),
]

const HARBOR_BREAD := [
	Vector2(13.9, 277),
	Vector2(13.4, 262),
	Vector2(11.7, 229),
	Vector2(11.7, 75),
	Vector2(12.60, 69),
	Vector2(12.65, 61),
	Vector2(11.7, 54),
	Vector2(11.7, 34),
	Vector2(11.2, 30.6),
	Vector2(9.4, 29.7),
	Vector2(7.6, 30.5),
	Vector2(7.1, 34),
	Vector2(5.75, 47),
	Vector2(5.75, 56),
	Vector2(7.1, 64),
	Vector2(7.1, 226),
	Vector2(8.55, 238),
	Vector2(11.8, 276),
	Vector2(10.2, 281.2),
	Vector2(11.2, 282.2),
	Vector2(12.9, 281.2),
]


static func make(regions, line: String) -> Curve3D:
	if line == "harbor_bread":
		return _round(regions, PackedVector2Array(HARBOR_BREAD), true)
	if line == "sadovaya":
		return _round(regions, PackedVector2Array(SADOVAYA), true)
	var target := "zavodskoe_station" if line == "village_bread" else "brod_station"
	var directed: PackedVector3Array = regions.route("lipki_station", target)
	var track := PackedVector2Array()
	var distance := 0.
	for v in directed:
		var p := Vector2(v.x, v.z)
		if track.size() > 0:
			var leg := p.distance_to(track[-1])
			if leg < .06:
				continue
			if distance + leg > 245.:
				track.append(track[-1].move_toward(p, 245. - distance))
				break
			distance += leg
		track.append(p)
	if track.size() < 2:
		return Curve3D.new()
	var path := _lane(track, 1.18)
	track.reverse()
	path.append_array(_lane(track, 1.18))
	return _round(regions, path, true)


static func bus_leg(regions, from: String, to: String) -> Curve3D:
	var ground: PackedVector3Array = regions.route(from, to)
	var points := PackedVector2Array()
	for v in ground:
		var p := Vector2(v.x, v.z)
		if points.is_empty() or points[-1].distance_squared_to(p) > .01:
			points.append(p)
	if points.size() < 2:
		return Curve3D.new()
	# Stops are on the sidewalk. Keep the public bus on its side of the carriageway.
	for i in points.size():
		if points[i].y >= 31 and points[i].y <= 170 and absf(points[i].x - 9.2) < 9.0:
			points[i].x = 9.2
	var clean := PackedVector2Array()
	for p in points:
		if clean.is_empty() or clean[-1].distance_squared_to(p) > 1.:
			clean.append(p)
	if clean.size() < 2:
		return Curve3D.new()
	return _round(regions, _lane(clean, 1.65), false)


static func _lane(points: PackedVector2Array, offset: float) -> PackedVector2Array:
	var lane := PackedVector2Array()
	for i in points.size():
		var toward := points[maxi(0, i - 1)].direction_to(points[mini(points.size() - 1, i + 1)])
		lane.append(points[i] + Vector2(-toward.y, toward.x) * offset)
	return lane


static func _round(regions, points: PackedVector2Array, loop: bool) -> Curve3D:
	var corners := PackedVector2Array()
	for i in points.size():
		var corner := points[i]
		if not loop and (i == 0 or i == points.size() - 1):
			corners.append(corner)
			continue
		var before := points[posmod(i - 1, points.size())]
		var after := points[(i + 1) % points.size()]
		var radius := minf(5., minf(before.distance_to(corner), after.distance_to(corner)) * .36)
		var a := corner.move_toward(before, radius)
		var b := corner.move_toward(after, radius)
		corners.append(a)
		for j in range(1, 5):
			var t := float(j) / 4.
			corners.append(a.lerp(corner, t).lerp(corner.lerp(b, t), t))
	if loop:
		corners.append(corners[0])
	var curve := Curve3D.new()
	curve.bake_interval = .8
	for i in range(1, corners.size()):
		var a := corners[i - 1]
		var b := corners[i]
		if a.distance_squared_to(b) < .0001:
			continue
		if curve.point_count == 0:
			curve.add_point(_surface(regions, a))
		var steps := maxi(1, ceili(a.distance_to(b) / 8.))
		for step in range(1, steps + 1):
			curve.add_point(_surface(regions, a.lerp(b, float(step) / steps)))
	return curve


static func _surface(regions, at: Vector2) -> Vector3:
	var level := (
		0.
		if at.x >= 4.2 and at.x <= 14.2 and at.y >= -10 and at.y <= 228
		else float(regions.height_at(at.x, at.y))
	)
	return Vector3(at.x, level + .055, at.y)


static func after_stop(regions, from: Vector3, forward: Vector3, leg: Curve3D) -> Curve3D:
	# A scheduled reversal first turns in the bay. The axle never teleports across both lanes.
	if leg.point_count < 2 or from.distance_to(leg.sample_baked(0.)) < .18:
		return leg
	var target := leg.sample_baked(0.)
	var a := Vector2(from.x, from.z)
	var b := Vector2(target.x, target.z)
	var delta := b - a
	var dir := Vector2(forward.x, forward.z).normalized()
	var span := maxf(2.8, minf(5., delta.length()))
	var links := PackedVector2Array(
		[a, a + dir * span, a + dir * (span + 1.4) + delta * .5, b + dir * span, b]
	)
	var curve := _round(regions, links, false)
	for i in range(1, leg.point_count):
		curve.add_point(leg.get_point_position(i))
	return curve


static func calls(line: String, curve: Curve3D) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	match line:
		"harbor_bread":
			result.append(curve.get_closest_offset(Vector3(12.6, .05, 63)))
			result.append(curve.get_closest_offset(Vector3(5.75, .05, 52)))
		"village_bread", "village_mail":
			result.append(curve.get_baked_length() * .50)
			result.append(curve.get_baked_length() * .985)
	return result
