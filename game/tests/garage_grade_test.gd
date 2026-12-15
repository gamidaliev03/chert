extends SceneTree

## Regression on the real sloping street outside the garage. The van used
## to hang by its rear axle and the showroom car was parked metres in midair.
class RoadTrip extends "res://core/main.gd":
	func _save() -> void:
		pass

var game
var errors:=0


func _initialize() -> void:
	run.call_deferred()


func expect(ok:bool,note:String) -> void:
	if not ok:
		push_error(note)
		errors+=1


func settle(ticks:=10) -> void:
	for i in ticks:
		await physics_frame


func walk_to(goal:Vector3) -> void:
	var p=game.player
	Input.action_press("move_forward")
	for i in 206:
		var vector:Vector3=goal-p.position
		if Vector2(vector.x,vector.z).length()<.35:
			break
		p.heading=atan2(-vector.x,-vector.z)
		await physics_frame
	Input.action_release("move_forward")
	await settle(16)
	print("Пешком в ",goal," → ",p.position," · ",game.context)
	expect(game._flat_distance(p.position,goal)<1.12,"Пеший проход по двору")


func run() -> void:
	game=RoadTrip.new()
	root.add_child(game)
	game._begin(true)
	# A 35% downhill approach with a simultaneous rightward camber.
	game.dinner.state.population_seed=959791901
	game.friday.enter(true)
	game.friday.room=""
	game.friday.started=true
	game.friday.intro_shown=true
	game.friday.campaign.progress.intro="passed"
	game.friday._continue_week()
	game.friday.absolute_minute=640.
	var district=game.friday.region.regions
	var gate:Vector3=district.site("employer_brod")
	district.follow(gate,true)
	var van=game.motor_pool.vehicles.ambulance
	var blue=game.motor_pool.vehicles.private
	var at:=gate+Vector3(-19,0,5.55)
	var space=game.get_world_3d().direct_space_state
	await settle(5)
	var surface:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*18,at-Vector3.UP*18,1))
	if surface.is_empty():
		push_error("Дорога у проходной не построена")
		quit(1)
		return
	van.position=surface.position+Vector3.UP*.06
	van.rotation.y=-PI*.5
	van.reset_motion()
	game.car=van
	game.player.position=van.position
	game.player.hide()
	game.driving=true
	game._close()
	await settle(7)
	expect(van._yaw_clear(van.rotation.y),"Кузов скорой не задевает склон")
	var min_count:=4
	var max_pitch:=.0
	var kmh:=.0
	var height:float=van.position.y
	Input.action_press("move_forward")
	for i in 385:
		await physics_frame
		min_count=mini(min_count,van.grounded_wheels)
		max_pitch=maxf(max_pitch,absf(van._model.rotation.x))
		kmh=maxf(kmh,van.speed*3.6)
		if van.position.x>=gate.x-2.-van.speed*van.speed/25.28:
			break
	Input.action_release("move_forward")
	Input.action_press("jump")
	await settle(78)
	Input.action_release("jump")
	print("Спуск ",height-van.position.y," м, пик ",kmh," км/ч, минимум колёс ",min_count,", наклон ",rad_to_deg(max_pitch),"°, парковка ",van.position)
	expect(absf(van.position.x-gate.x+2.)<1.25 and height-van.position.y>4.0 and kmh>28.,"Машина доехала с перевала до ворот")
	expect(min_count>=2 and max_pitch>.23 and van.wear==0,"Контакт четырёхколёсной подвески и целые бамперы")
	game._leave_car()
	await settle(6)
	expect(not game.driving,"Высадка на уклоне")
	await walk_to(gate)
	expect(game.context=="employer_brod","Вход в мастерскую доступен")
	game.motor_pool.panel(game)
	expect(game.panel=="motor_shop","Касса работает")
	game.motor_pool.service(game,"private","buy")
	game._close()
	expect(game.dinner.state.get("owns_sputnik",false),"Покупка у мастера")
	var pavement:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(blue.position+Vector3.UP*4,blue.position-Vector3.UP*8,1))
	expect(not pavement.is_empty() and absf(pavement.position.y-blue.position.y)<.14,"Стоянка на уровне асфальта")
	await walk_to(Vector3(blue.position.x+1.64,.0,gate.z+1.68))
	await walk_to(blue.position+Vector3.RIGHT*1.64)
	game._enter_car()
	expect(game.driving and game.car==blue,"В купленную машину можно сесть без перемещения её в другое место")
	if game.driving and game.car==blue:
		Input.action_press("move_forward")
		await settle(60)
		Input.action_release("move_forward")
		expect(blue.speed>3. and blue.wear==0,"Свободный выезд")
	game.queue_free()
	await process_frame
	await process_frame
	print("GARAGE_GRADE ",errors)
	quit(int(errors>0))
