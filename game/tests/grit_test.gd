extends "res://tests/kinetics_test.gd"

const Grit := preload("res://core/grit.gd")
var actual = []
var drift := .0

func go() -> void:
	game = TestGame.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	hero = game.player
	ride = game.scooter
	game.friday.room = ""
	game.friday.started = true
	game.visit_was_inside = false
	game.weather.ground = .0
	game.hud.radar.geometry.clear()
	blocks(Vector3(0,39.75,0),Vector3(160,.50,430))
	await physics_frame
	game.hud.radar.geometry.append({"kind":"trail","start":Vector2(-65.,102.),"end":Vector2(-65.,35.),"width":3.1})
	await _sole("sand", -65., false)
	await _sole("grass", -54., true)
	await _sole("stone", 7., true)
	game.weather.ground = .7
	game.snow_season = false
	await _sole("wet", -65., true)
	await _jump_and_land()
	_arcs()
	_impulse()
	for k in ["move_forward","move_right","run","move_back","jump","crouch"]:
		Input.action_release(k)
	print("Опора · %s · отскок при 24–144 Гц, разброс %.4f мм · %d проверок, %d ошибок" % [actual, drift * 1000., total, failures])
	game.queue_free()
	await process_frame
	await process_frame
	quit(failures)


func _sole(material: String, x: float, fast: bool) -> void:
	var fx = game.fx
	fx.reset()
	await place(x)
	var start := int(fx.footsteps)
	fx.drive_camera(game, STEP)
	Input.action_press("move_forward")
	if fast:
		Input.action_press("run")
	var last_side := -1
	var landed := int(fx.contacts)
	var registered := -1
	for i in 144:
		await step()
		var old := int(fx.footsteps)
		var emitted := int(fx.emitted)
		var foot = hero.visual._footwork
		fx.drive_camera(game, STEP)
		if i == 0:
			registered = foot.strikes
		if fx.footsteps != old:
			check(fx._shoe != last_side, "Alternate legs on a straight street")
			last_side = fx._shoe
			check(fx.planted.distance_to(foot.contact_at) < .001, "Grains start under the planted sole")
			check(absf(fx.planted.y - 40.) < .01, "Ground height")
			check(fx.ground_kind == material, "Correct material: " + str(fx.ground_kind))
			check(fx.emitted > emitted, "No empty step")
		for p: Dictionary in fx.active:
			if p.gravity > .0:
				check(p.pos.y >= 39.999, "A chip went through the road")
	var walked := int(fx.footsteps) - start
	actual.append([material, walked, int(fx.contacts) - landed])
	check(walked >= 5 and walked == hero.visual._footwork.strikes - registered, "One sound per real contact")
	check(int(fx.contacts) > landed, "Bouncing grains or droplets")
	Input.action_release("move_forward")
	Input.action_release("run")
	for i in 40:
		await step()
		fx.drive_camera(game, STEP)
	var count := int(fx.footsteps)
	for i in 20:
		await step()
		fx.drive_camera(game, STEP)
	check(count == int(fx.footsteps), "Standing idle and settling should be silent")


func _jump_and_land() -> void:
	var fx = game.fx
	fx.reset()
	await place(6.)
	fx.drive_camera(game, STEP)
	Input.action_press("jump")
	var lifted := false
	var strike := int(fx.footsteps)
	for i in 90:
		if i == 19:
			Input.action_release("jump")
		await step()
		fx.drive_camera(game, STEP)
		lifted = lifted or not hero.is_on_floor()
	check(lifted and hero.is_on_floor() and fx.last_drop > .3, "Landing strength follows the actual drop")
	check(fx.footsteps == strike, "No step sounds in mid-air")


func _arcs() -> void:
	for normal: Vector3 in [Vector3.UP, Vector3(-.18,1.,.37).normalized()]:
		var bed := Plane(normal, Vector3(-2.,.47,8.))
		var previous_run: Array[Vector3] = []
		for rate: int in [24,30,60,120,144]:
			var f := {"pos":Vector3(-2.,.57,8.),"v":Vector3(1.8,2.3,-.64),"gravity":9.81,"bed":bed,
				"rest":false,"bounces":0,"elastic":.51,"glide":.7}
			var results: Array[Vector3] = []
			var hits := 0
			for i in 2 * rate:
				hits += Grit.fly(f, 1. / rate)
				check(bed.distance_to(f.pos) >= -.00001,"Bounded at "+str(rate))
				if (i+1) % (rate / 6) == 0:
					results.append(f.pos)
					if not previous_run.is_empty():
						drift = maxf(drift, previous_run[results.size()-1].distance_to(f.pos))
			check(hits == 3 and f.rest,"Three impacts, then rest")
			previous_run = results
	check(drift < .0001, "Frame-independent flight")


func _impulse() -> void:
	var fx = game.fx
	var origin := Vector3(6.,40.3,72.)
	fx.reset()
	fx.random.seed = 2451
	fx.impact(origin,.35)
	var soft := float(fx.last_power)
	var gentle := fx.active.size() as int
	var light := int(fx.stars)
	fx.reset()
	fx.impact(origin,1.94,true,Vector3.RIGHT)
	check(fx.last_power > soft and fx.active.size() > gentle and fx.stars > light, "Stronger impacts have a distinct response")
	for i in 130:
		fx.impact(origin,1.65,true)
	check(fx.active.size() <= fx.LIMIT, "Bounded capacity")
	for i in 60:
		fx._advance(STEP)
		for row: Dictionary in fx.active:
			check(row.pos.is_finite() and row.v.is_finite() and row.pos.y >= 39.99, "Finite impulse")
	check(fx.active.is_empty(), "Settled particles leave the pool")
	for pool: MultiMesh in fx.pools.values():
		check(pool.visible_instance_count == 0, "No stale pixels")
