extends SceneTree

const Car = preload("res://core/car.gd")

var failures: int
var car: Car
var scene: Node3D

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	scene = Node3D.new()
	root.add_child(scene)
	_obstacle(Vector3(0, -0.30, 0), Vector3(300, 0.60, 300))
	_obstacle(Vector3(0, 0.075, -13), Vector3(5, 0.15, 12))
	_obstacle(Vector3(12.68, 0.8, -9), Vector3(0.42, 1.6, 0.50))
	_obstacle(Vector3(81.7, 0.9, 67), Vector3(0.44, 1.8, 2.4))
	_obstacle(Vector3(110, 2.8, 40), Vector3(10, 0.5, 34), Vector3(0.16, 0, 0.048))
	car = Car.new()
	scene.add_child(car)
	await physics_frame
	await physics_frame
	_turn()
	_reverse()
	_curb()
	_workshop_ramp()
	_side_wall()
	_friction()
	_fixed_step()
	_restore()
	_door_clearance()
	scene.queue_free()
	await process_frame
	quit(failures)

func _turn() -> void:
	_park(Vector3(-50, 0, 60))
	_steps(60, 1.0, 0.0)
	_steps(95, 1.0, 0.78)
	var yaw := rad_to_deg(car.rotation.y)
	var offset := car.position.x + 50.0
	var roll := rad_to_deg(car.get_node("Coachwork").rotation.z)
	print("Turn: %.2f degrees, %.2f m to the side, %.2f degrees body roll" % [yaw, offset, roll])
	_check(yaw < -30.0 and offset > 2.0 and absf(roll) > 0.3, "Car turns and banks instead of shifting on global X")

func _reverse() -> void:
	_park(Vector3(-28, 0, 45))
	_steps(120, 1.0, 0.0)
	var approach := car.speed
	_steps(8, -1.0, 0.0)
	_check(car.speed > 0.0 and car.speed < approach and car.braking, "S slows forward movement first")
	_check(car.find_child("StopLamps", true, false).visible, "Brake input lights the rear lamps")
	var frames := _stop_from_moving()
	var stopped_at := car.position.z
	_steps(48, -1.0, 0.0)
	print("Reverse: %.2f m/s to zero in %.2f s, then %.2f m backward" % [
		approach, float(frames + 8) / 60.0, car.position.z - stopped_at,
	])
	_check(car.speed < -0.5 and car.position.z > stopped_at + 0.2, "Held S engages and moves in reverse after stopping")

func _curb() -> void:
	_park(Vector3(0, 0, 0))
	var peak := 0.0
	var supported := 0
	for index in range(147):
		car.step_controls(Car.STEP, 1.0, 0.0)
		peak = maxf(peak, car.position.y)
		if car.grounded_wheels == 4:
			supported += 1
	print("Curb: end z %.2f m, suspension crest %.3f m, four supports %d/147 ticks" % [car.position.z, peak, supported])
	_check(car.position.z < -12.0 and car.position.y > 0.10 and peak < 0.38, "Car rolls onto 15 cm curb without tunnelling or jumping")
	_check(supported > 135, "Ground is sampled independently under four wheels")

func _side_wall() -> void:
	_park(Vector3(12, 0, 0))
	var maximum := 0.0
	for index in range(155):
		car.step_controls(Car.STEP, 1.0, 0.0)
		maximum = maxf(maximum, car.collision_speed)
	print("Corner obstacle: bumper stop at z %.2f m, %.2f m/s recorded impact, %.2f m/s remaining" % [
		car.position.z, maximum, car.speed,
	])
	_check(car.position.z > -7.10 and maximum > 5.0, "Volume detects an obstacle off the central forward ray")
	_check(car.speed < 0.4, "Forward movement is physically blocked")

func _workshop_ramp() -> void:
	var at := Vector3(110, 0, 49)
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 7, at, 1)
	var floor := scene.get_world_3d().direct_space_state.intersect_ray(ray)
	_park(floor.position + Vector3.UP * 0.06)
	car.set_profile("ambulance")
	var impact := 0.0
	var least_support := 4
	var full_support := 0
	for step in 155:
		car.step_controls(Car.STEP, 1.0, 0.0)
		impact = maxf(impact, car.collision_speed)
		least_support = mini(least_support, car.grounded_wheels)
		full_support += int(car.grounded_wheels == 4)
	var travel := at.z - car.position.z
	print("Workshop ramp: %.2f m forward, %.2f m/s on arrival, %d minimum contacts, four supports %d/155, %.2f m/s maximum impact" % [
		travel, car.speed, least_support, full_support, impact,
	])
	_check(travel > 10.0 and car.speed > 8.0 and impact < 0.1, "Ambulance climbs the ramp without catching its bumper")
	# The uphill front probe can lose the next patch when the front axle rises above its step limit.
	_check(least_support >= 3 and full_support >= 60, "Banked ramp keeps the ambulance supported throughout acceleration")

func _friction() -> void:
	var dry := _brake_test(0.0, "sedan")
	var wet := _brake_test(1.0, "sedan")
	var ambulance := _brake_test(0.0, "ambulance")
	print("Brake from 10 m/s: sedan dry %.2f m / %.2f s; wet %.2f m / %.2f s; ambulance %.2f m / %.2f s" % [
		dry.distance, dry.seconds, wet.distance, wet.seconds, ambulance.distance, ambulance.seconds,
	])
	_check(wet.distance > dry.distance * 1.4 and wet.seconds > dry.seconds, "Water reduces grip and extends braking distance")
	_check(ambulance.distance > dry.distance and ambulance.seconds > dry.seconds, "Ambulance profile is heavier to stop")

func _brake_test(wet: float, vehicle_profile: String) -> Dictionary:
	_park(Vector3(43, 0, 40))
	car.set_profile(vehicle_profile)
	car.set_wetness(wet)
	car.speed = 10.0
	var before := car.position.z
	var count := _stop_from_moving()
	return {"distance": before - car.position.z, "seconds": float(count) / 60.0}

func _stop_from_moving() -> int:
	var count := 0
	while car.speed > 0.0 and count < 160:
		car.step_controls(Car.STEP, -1.0, 0.0)
		count += 1
	return count

func _fixed_step() -> void:
	var results: Array[Vector3] = []
	var headings: Array[float] = []
	for rate in [30, 60, 120]:
		_park(Vector3(57, 0, 64))
		_steps(rate * 3, 0.78, -0.51, 1.0 / float(rate))
		results.append(car.position)
		headings.append(car.rotation.y)
	var maximum: float = maxf(results[0].distance_to(results[1]), results[0].distance_to(results[2]))
	print("Fixed step: %.5f m drift between 30/60/120 Hz inputs; headings %.5f / %.5f / %.5f rad" % [
		maximum, headings[0], headings[1], headings[2],
	])
	_check(maximum < 0.015 and absf(headings[0] - headings[2]) < 0.002, "Fixed dynamics agree across input tick rates")

func _restore() -> void:
	_park(Vector3(70, 0, 64))
	car.set_profile("ambulance")
	car.set_wetness(0.75)
	_steps(124, 1.0, 0.35)
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(car.save_state()))
	_steps(96, 0.65, -0.19)
	var position_after := car.position
	var speed_after := car.speed
	car.restore_state(snapshot)
	_steps(96, 0.65, -0.19)
	print("Save restore: %.5f m positional drift, %.5f m/s speed drift" % [
		car.position.distance_to(position_after), absf(car.speed - speed_after),
	])
	_check(car.profile == "ambulance" and is_equal_approx(car.wetness, 0.75), "Profile and wet road restored")
	_check(car.position.distance_to(position_after) < 0.015 and absf(car.speed - speed_after) < 0.003, "Motion resumes deterministically")

func _door_clearance() -> void:
	_park(Vector3(83, 0, 67))
	var exit := car.safe_exit_point()
	_check(exit.is_finite() and exit.x > car.position.x, "Blocked driver door redirects exit to open passenger side")

func _park(at: Vector3) -> void:
	car.position = at
	car.rotation = Vector3.ZERO
	car.set_wetness(0.0)
	car.set_profile("sedan")
	car.reset_motion()

func _obstacle(at: Vector3, size: Vector3, angles := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation = angles
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	scene.add_child(body)

func _steps(count: int, throttle: float, steering: float, delta: float = Car.STEP) -> void:
	for index in range(count):
		car.step_controls(delta, throttle, steering)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
