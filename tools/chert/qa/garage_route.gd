extends SceneTree
var game
var failed := 0
var ledger
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, note: String) -> void:
	print("PASS " if ok else "FAIL ",note)
	failed += int(not ok)
func press(label: String) -> bool:
	for b in game.hud.choices:
		if b.text.begins_with(label):
			b.pressed.emit()
			return true
	return false
func settle(count := 4) -> void:
	for i in count: await physics_frame
func run() -> void:
	game=preload("res://core/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._begin(true)
	game.friday.room="";game.friday.started=true;game.friday.intro_shown=true
	game.friday.campaign.progress.intro="passed"
	game.friday._continue_week()
	game.friday.absolute_minute=640
	var world=game.friday.region
	var pool=game.motor_pool
	ledger=game.friday.campaign.ledger
	var a=pool.vehicles.ambulance
	game.player.position=a.position+Vector3(1.6,0,0)
	world.regions.follow(a.position,true)
	game._close()
	await settle()
	game._refresh_context()
	print("VAN ",a.position," ENTRY ",game.context)
	game._enter_car()
	check(game.driving and game.car==a,"enter physical ambulance outside office")
	if not game.driving: quit(1);return
	var wall:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(6,3,.4)
	shape.shape=box;wall.add_child(shape);root.add_child(wall)
	wall.position=a.position-a.global_basis.z*10.5+Vector3.UP*1.1
	Input.action_press("move_forward")
	for i in 210:
		await physics_frame
		if a.wear>0:break
	Input.action_release("move_forward")
	print("After drive ",a.position,"speed ",a.speed," seat ",game.driving," mode ",game.mode," panel ",game.panel," contact ",a.collision_speed)
	var harm:int=a.wear
	var debt:int=ledger.liability(int(game.friday.absolute_minute))
	check(harm>0 and debt==harm*35,"real collision creates employer invoice")
	wall.queue_free()
	var gate:Vector3=world.regions.site("employer_brod")
	var private_car=pool.vehicles.private
	world.regions.follow(gate,true)
	print("GATE ",gate," SALE ",private_car.position," sale terrain ",world.regions.height_at(private_car.position.x,private_car.position.z))
	a.position=gate+Vector3(-19,0,5.55)
	var snap=game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a.position+Vector3.UP*15,a.position-Vector3.UP*15,1))
	a.position.y=snap.position.y+.06 if not snap.is_empty() else world.regions.height_at(a.position.x,a.position.z)+.06
	a.rotation.y=-PI*.5; a.reset_motion()
	game.player.position=a.position;game.player.heading=0;game.player.stop();game.driving=true;game.car=a
	game._save()
	var rec:=FileAccess.open("res://../staged-save.json",FileAccess.WRITE)
	rec.store_string(JSON.stringify(game.saved))
	rec.close()
	a.position=gate+Vector3(0,.08,5.0);a.reset_motion()
	game.player.position=a.position
	await settle()
	game._leave_car()
	check(not game.driving,"exit ambulance parked at workshop")
	game.player.position=gate+Vector3(0,.04,.08)
	await settle()
	world.employer_jobs.update()
	game._refresh_context()
	print("DESK ",game.context)
	game._act()
	check(press("Покупка и ремонт"),"open actual workshop desk")
	var start:int=ledger.balance("hero")
	check(press("Выправить кузов"),"accept mechanic quote")
	check(a.wear==0 and ledger.liability(int(game.friday.absolute_minute))==debt,"repaired van preserves dispatch invoice")
	check(ledger.balance("hero")==start-(harm*28+180),"repair charged once")
	check(press("Купить синий"),"purchase private vehicle")
	check(not press("Купить синий"),"sale closes after purchase")
	game._close()
	# Park the purchased car and move the service van out of the working bay.
	a.position+=Vector3(13,0,2); a.reset_motion()
	private_car.position=gate+Vector3(0,.05,4);private_car.reset_motion()
	game.player.position=private_car.position+Vector3(1.7,0,0);await settle()
	game._enter_car()
	check(game.driving and game.car==private_car,"owned car independently enterable")
	game._leave_car()
	game.player.position=gate;await settle();game._refresh_context();game._act()
	press("Покупка и ремонт")
	check(press("Установить колодки"),"brake upgrade sold at physical workshop")
	check(private_car.improved_brakes,"installed brakes change vehicle parameter")
	game._close();game._save()
	var money:int=ledger.balance("hero")
	game._resume();await settle()
	check(game.car==private_car and private_car.improved_brakes and a.wear==0,"reload restores both vehicles")
	check(game.friday.campaign.ledger.balance("hero")==money and game.friday.campaign.ledger.liability(int(game.friday.absolute_minute))==debt,"money and independent invoice survive reload")
	print("END ",failed)
	game.queue_free();await process_frame;await create_timer(.5).timeout;quit(int(failed>0))
