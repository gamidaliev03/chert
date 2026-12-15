extends SceneTree

# Exercise real CharacterBody3D contacts and all production input paths without
# touching any game file in the user's save slot.
class TestGame extends "res://core/main.gd":
	func _save() -> void:
		pass

const STEP := 1./60
var game
var failures := 0
var total := 0
var hero
var ride
var speeds := {}
var debuged := .0


func _initialize() -> void:
	go.call_deferred()


func check(ok:bool,note:String) -> void:
	total+=1
	if not ok:
		failures+=1
		push_error(note)


func blocks(center:Vector3,size:Vector3) -> void:
	var floor_block:=StaticBody3D.new()
	game.add_child(floor_block)
	floor_block.position=center
	var hit:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	hit.shape=box
	floor_block.add_child(hit)


func go() -> void:
	game=TestGame.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	hero=game.player
	ride=game.scooter
	await physics_frame
	check(not ride.available(game),"No scooter in the kitchen")
	game.friday.room=""
	game.friday.started=true
	game.visit_was_inside=false
	game.weather.ground=0
	# An elevated, flat street with a small curb, a solid bollard and a low roof.
	blocks(Vector3(0,39.75,0),Vector3(160,.50,430))
	blocks(Vector3(23,40.073,65),Vector3(6,.146,12))
	blocks(Vector3(35,41.65,68),Vector3(4,.72,6))
	blocks(Vector3(46,41,54),Vector3(5,2,.6))
	await physics_frame
	await foot()
	await deck()
	for k in ["move_forward","move_right","run","move_back","jump","crouch"]:
		Input.action_release(k)
	game.queue_free()
	await process_frame
	await process_frame
	print("Движение · %d проверок, %d ошибок. %s"%[total,failures,str(speeds)])
	quit(failures)


func step(n:=1) -> void:
	for i in n:
		await physics_frame
		if ride.active:
			ride.step(game,STEP)
		else:
			hero.walk(STEP)


func place(x:float,z:=82.) -> void:
	for k in ["move_forward","move_right","run","move_back","jump","crouch"]:
		Input.action_release(k)
	if ride.active:
		ride.drop(game)
	hero.stop()
	hero.heading=.0
	hero.position=Vector3(x,40.04,z)
	hero.set_crouched(false)
	hero.injured=false
	hero.ground_wetness=.0
	hero.visual.rotation=Vector3.ZERO
	await step(10)
	check(hero.is_on_floor(),"Placed at %s"%hero.position)


func jump(hold:int,frames:=69) -> float:
	var highest:=.0
	var feet:float=hero.position.y
	Input.action_press("jump")
	for i in frames:
		if i==hold:
			Input.action_release("jump")
		await step()
		highest=maxf(highest,hero.position.y-feet)
	Input.action_release("jump")
	return highest


func foot() -> void:
	await place(.0)
	Input.action_press("move_forward")
	await step(24)
	check(absf(hero.velocity.z+3.75)<.1,"Walk reaches 3.75 m/s")
	Input.action_press("run")
	await step(18)
	check(absf(hero.velocity.z+6.25)<.1,"Sprint reaches 6.25 m/s")
	var dry:float=hero.position.z
	Input.action_release("move_forward")
	await step(12)
	dry-=hero.position.z
	check(dry>.23 and dry<.56 and hero.velocity.length()<.21,"Dry stopping distance %.3f"%dry)
	hero.ground_wetness=1.
	Input.action_press("move_forward")
	await step(30)
	var rain:float=hero.position.z
	Input.action_release("move_forward")
	await step(18)
	rain-=hero.position.z
	speeds.rain=[dry,rain]
	check(rain>dry*1.20,"Rain extends stopping distance")
	var short:=await jump(2)
	var full:=await jump(34)
	speeds.jumps=[short,full]
	check(short>.38 and short<full*.86 and full>.88 and full<1.19,"Variable height jumps %.2f / %.2f"%[short,full])
	check(hero.is_on_floor(),"Both jumps landed")
	await place(1.)
	Input.action_press("move_forward")
	Input.action_press("run")
	await step(27)
	hero.duck()
	var z:float=hero.position.z
	await step(9)
	check(hero.crouched and hero.slide_weight>.83 and hero.velocity.length()>6.6,"Fast slide enters under load")
	var pop:=await jump(27)
	check(not hero.crouched and hero.slide_remaining<=0 and pop>.88,"Jump cancels the slide")
	await step(35)
	hero.duck()
	z=hero.position.z
	await step(44)
	var dx:float=z-hero.position.z
	check(dx>4.1 and dx<5.2,"Slide displacement %.2f"%dx)
	await step(11)
	check(not hero.crouched and hero.slide_weight<.1,"Automatic stand after slide")
	await place(23.)
	Input.action_press("move_forward")
	Input.action_press("run")
	await step(156)
	check(hero.position.y>40.12 and hero.position.z<69.,"Step over curb %s"%hero.position)
	await place(35.,72.)
	hero.set_crouched(true)
	Input.action_press("move_forward")
	await step(104)
	hero.set_crouched(false)
	check(hero.crouched,"Low lintel blocks standing up at %s"%hero.position)
	await step(212)
	hero.set_crouched(false)
	check(not hero.crouched,"Safe to stand under open sky")


func deck() -> void:
	await place(-16.)
	ride.toggle(game)
	check(ride.active,"Deploy outside")
	Input.action_press("move_forward")
	Input.action_press("run")
	await step(138)
	var vmax:float=ride.speed
	check(vmax>9.2 and vmax<=10.6,"Kick rhythm reaches cruising speed %.2f"%vmax)
	Input.action_release("move_forward")
	await step(48)
	var coast:float=ride.speed
	check(coast<vmax-.25 and coast>vmax-1.65,"Coast %.2f -> %.2f"%[vmax,coast])
	Input.action_press("move_forward")
	Input.action_press("jump")
	await step(6)
	ride.trick()
	await step(16)
	check(ride.spin>.51 and ride.in_air>.21 and hero.position.y>40.61,"Mid-air whip %.2f / %.2f at %s"%[ride.spin,ride.in_air,hero.position])
	Input.action_release("jump")
	await step(23)
	check(ride.streak==1 and ride.boost>.27 and ride.speed>10.,"Caught the deck "+str(ride.report()))
	check(int(game.dinner.state.get("scooter",{}).get("spins",0))==1,"Career records a clean trick")
	await step(48)
	Input.action_press("jump")
	await step(31)
	ride.trick()
	await step(9)
	Input.action_release("jump")
	check(ride.streak==0 and ride.speed<8.2,"Late whip costs speed "+str(ride.report()))
	Input.action_press("move_right")
	await step(34)
	check(hero.position.x>-15. and hero.heading<-.48,"Steer right")
	Input.action_release("move_right")
	Input.action_release("move_forward")
	Input.action_press("move_back")
	await step(70)
	check(ride.speed<.2,"Braking comes to a complete stop")
	ride.toggle(game)
	check(not ride.active,"Fold at rest")
	await place(46.)
	ride.toggle(game)
	Input.action_press("move_forward")
	Input.action_press("run")
	var before_hit:int=game.fx.emitted
	await step(241)
	check(hero.position.z>54.49 and ride.speed<2.5,"The front wheel cannot cross a wall %s"%hero.position)
	check(ride.hit_timeout>0 or ride.label=="Зацепил край","Impact registered")
	check(game.fx.emitted>before_hit,"Spark burst on impact")
	speeds.coast=[vmax,coast]
	ride.drop(game)

