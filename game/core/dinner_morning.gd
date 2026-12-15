extends RefCounted

# The dinner has no apartment interior. After a night at home, start on the
# pavement facing the cafe. A car actually brought home is parked across the
# street, facing the right way for Saturday traffic. Do not move a distant car.
static func wake(game) -> void:
	var car = game.car
	var at: Vector3 = car.position
	if absf(at.z - game.HOME.z) < 9.0 and at.x > 4.1 and at.x < 14.2:
		var bay := _bay(game)
		if bay.is_finite():
			car.position = bay
	car.face_destination()
	var player = game.player
	player.position = game.HOME + Vector3(0, 0, -1.35)
	player.set_crouched(false)
	player.stop()
	player.heading = 0.0
	player.visual.rotation.y = 0.0
	player.pitch = -.20
	game.safe_feet = player.position
	game.reset_camera = true


static func _bay(game) -> Vector3:
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var hull := BoxShape3D.new()
	hull.size = Vector3(2.02, 1.22, 4.42)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = hull
	query.collision_mask = 1 | 4 | 8
	query.exclude = [game.car.get_rid()]
	for z: float in [203.65, 201.4, 205.9]:
		var curb := Vector3(12.93, .0, z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(curb + Vector3.UP, curb + Vector3.DOWN, 1))
		if hit.is_empty() or hit.normal.y < .96:
			continue
		curb.y = hit.position.y + .025
		query.transform = Transform3D(Basis.IDENTITY, curb + Vector3.UP * .81)
		if space.intersect_shape(query, 1).is_empty():
			return curb
	return Vector3.INF
