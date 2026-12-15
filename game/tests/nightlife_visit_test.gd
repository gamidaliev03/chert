extends SceneTree
## Real controller and real stages, independent of the campaign and its saves.
## The owner mimics the handful of services supplied by core/episodes.gd.
const Episode:=preload("res://core/nightlife/nightlife.gd")
const Book:=Episode.Book
const Controls:=Episode.Controls


class Overlay extends CanvasLayer:
	var touch:=true
	var reduced:=false
	var clears:=0

	func clear_overlay() -> void:
		clears+=1


class Radio extends Node:
	var greenlight:=true
	var score_on:=true
	var hushes:=0

	func hush() -> void:
		hushes+=1

	func ambience(on:bool) -> void:
		greenlight=on


class Outside extends Node3D:
	var _sun:=DirectionalLight3D.new()

	func _ready() -> void:
		add_child(_sun)


class Game extends Node3D:
	var sound:=Radio.new()
	var world:=Outside.new()
	var hud:=Overlay.new()
	var view:=Camera3D.new()
	var mode:="modal"
	var panel:="guest"
	var muted:=true
	var screen_quality:=1
	var reset_camera:=false
	var tactile
	var rumble:=0

	func _ready() -> void:
		add_child(sound)
		add_child(hud)
		add_child(world)
		add_child(view)
		view.make_current()

	func _rumble(_power:float,_length:float) -> void:
		rumble+=1


var game:=Game.new()
var scene:=Episode.new(game)
var money:=7200
var movements:=[]
var results:=[]
var errors:=0
var checks:=0
var nested:=false
var callback_reached:=0
var venues:=0
var base_count:=0


func _initialize() -> void:
	call_deferred("_run")


func _check(value:bool,reason:String) -> void:
	checks+=1
	if not value:
		printerr("Nightlife visit: ",reason)
		errors+=1


func _settle(delta:int,table:String) -> bool:
	_check(table in Book.Listings.TABLES,"non-casino payment")
	if delta+money<0:
		return false
	money+=delta
	movements.append([delta,table])
	return true


func _return_to_street(receipt:Dictionary) -> void:
	callback_reached+=1
	_check(not scene.active(),"callback while a venue is still active")
	_check(game.get_viewport().get_camera_3d()==game.view,"return camera")
	_check(game.world._sun.visible and game.hud.visible,"sun or HUD left hidden")
	_check(game.sound.greenlight,"ambience")
	_check(game.mode=="modal" and game.panel=="guest" and game.reset_camera,"modal state")
	_check(not receipt.active and receipt.state==receipt.outcome,"receipt state")
	_check(receipt.balance==money and receipt.money==receipt.payout-receipt.spent,"cash in receipt")
	_check(not receipt.has("on_money"),"Callable in receipt")
	_check(game.get_child_count()==base_count,"stage or layer left in owner")
	results.append(receipt)
	if nested:
		nested=false
		_open("cinema")


func _key(key:int,on:bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=key
	# Deliberately use the physical key with an unrelated logical layout.
	event.keycode=KEY_UNKNOWN
	event.pressed=on
	scene.input(event)


func _tap(key:int) -> void:
	_key(key,true)
	_key(key,false)


func _pad(button:int,pressed:bool) -> void:
	var event:=InputEventJoypadButton.new()
	event.button_index=button
	event.pressed=pressed
	scene.input(event)


func _finger(id:int,point:Vector2,on:bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=id
	event.position=point
	event.pressed=on
	scene.input(event)


func _drag(id:int,point:Vector2) -> void:
	var event:=InputEventScreenDrag.new()
	event.index=id
	event.position=point
	scene.input(event)


func _move(value:float) -> void:
	var event:=InputEventJoypadMotion.new()
	event.axis=JOY_AXIS_LEFT_X
	event.axis_value=value
	scene.input(event)


func _open(id:String) -> void:
	var options:={"kind":id,"title":"Тест «Градусы»","place":"brod","venue":"quay",
		"host_id":"house_1","host_model":"mikhail","host":"Семен Соснов","host_role":"хозяин",
		"balance":money,"seed":147,"bank":54000,"on_money":_settle,"intoxication":.671,
		"companion_id":"old_friend_19","companion":"Ника","witnesses":["art","art"],
		"friends":[{"id":"old_friend_20","name":"Майя"}],"rapport":2,"night_step":1}
	_check(scene.start(_return_to_street,options),id+" start")
	_check(not scene.start(_return_to_street,options),id+" second instance")
	if not scene.active():
		return
	_check(game.get_child_count()==base_count+2,id+" unexpected objects under game")
	_check(not game.world._sun.visible and not game.hud.visible and not game.sound.greenlight,id+" outside visible")
	_check(game.get_viewport().get_camera_3d()==scene.arena.camera,id+" room camera")
	_check(game.panel=="nightlife" and game.mode=="nightlife",id+" input ownership")
	var status:=scene.report()
	_check(status.active and status.state=="ready",id+" ready")
	_check(status.host_model=="mikhail" and status.host=="Семен",id+" model")
	_check(status.activity==id and status.place=="brod" and status.title=="Градусы",id+" room key")
	_check(scene.book.company.code=="old_friend_19",id+" lost campaign resident ID")
	_check(scene.book.witnesses==["art","old_friend_19"],id+" lost witness ID")
	_check(scene.book.company.people[0].age>=21,id+" adult cast")
	_check(status.actors>0 and status.music!="",id+" stage has no actors or theme")
	status.rooms.clear()
	status.disturbance.started=true
	_check(not scene.book.rooms.is_empty() and not scene.book.disturbance.started,id+" exposed a live report reference")
	venues+=1


func _roundtrip(id:String,n:int) -> void:
	game.screen_quality=n%2
	game.hud.reduced=n%3==1
	var wallet:=money
	var old_callbacks:=callback_reached
	_open(id)
	if not scene.active():
		return
	if n%3==0:
		_pad(JOY_BUTTON_A,true)
		_pad(JOY_BUTTON_A,false)
		_check(scene.inputs.pad,id+" pad acceptance")
	elif n%3==1:
		_tap(KEY_E)
	else:
		# Headless SceneTree has no rendered UI. Model its hit rect.
		scene.hud.buttons.accept=Rect2(12,36,170,90)
		_finger(0,Vector2(27,63),true)
		_finger(0,Vector2(27,63),false)
	_check(scene.turn.phase=="play",id+" challenge start")
	scene.step(.118)
	var snapshot:=scene.turn.time
	_key(KEY_W,true)
	scene.focus_lost()
	_check(scene.paused and scene.inputs.held.is_empty() and scene.music.paused,id+" pause")
	_key(KEY_W,false)
	scene.step(300.)
	_check(is_equal_approx(scene.turn.time,snapshot),id+" simulated while paused")
	_tap(KEY_ESCAPE)
	_check(not scene.paused and not scene.music.paused,id+" resume")
	if n%2:
		_pad(JOY_BUTTON_Y,true)
		_pad(JOY_BUTTON_Y,false)
	else:
		_tap(KEY_G)
	_check(scene.turn is Episode.Rally and scene.book.disturbance.started,id+" no confetti")
	_check(scene.turn.id==id,id+" wrong incident set")
	var current:=scene.arena
	_tap(KEY_G)
	_check(scene.arena==current,id+" second paper burst")
	_check(scene.arena.emcee!=null and scene.arena.emcee.get_meta("resident_id","")=="house_1",id+" host replaced")
	for frame in 6:
		scene.step(.138)
	_check(scene.book.disturbance.recorded,id+" no witness recording")
	_tap(KEY_F if n%2 else KEY_BACKSPACE)
	_check(callback_reached==old_callbacks+1,id+" duplicate or missing callback")
	_check(not scene.active(),id+" close")
	if scene.active():
		scene.stop()
		return
	if results.size()<=old_callbacks:
		return
	var receipt:Dictionary=results.back()
	var disturbance:Dictionary=receipt.disturbance
	_check(receipt.money==money-wallet,id+" wallet changed twice")
	_check(receipt.companion_id=="old_friend_19" and receipt.company[0].id==receipt.companion_id,id+" changed companion")
	_check(disturbance.peaceful and disturbance.apologized==bool(n%2),id+" peace route")
	_check(disturbance.witnesses==["art","old_friend_19"],id+" wrong witness list")
	_check(disturbance.broken==4 and disturbance.damage>0,id+" missing item bill")
	_check(receipt.events[-1].event=="disturbance",id+" event missing")
	if id in Book.Listings.TABLES:
		_check(receipt.events[0].activity==id and receipt.spent==50,id+" unsettled bet")
		if id=="poker":
			_check(receipt.events[0].details.fold,"poker not folded")
	elif id=="bar":
		_check(receipt.bar.home and receipt.bar.played and receipt.bar.trouble==2,"bar exit")
	elif id=="sleepover":
		_check(receipt.morning.total==3 and not receipt.morning.caught_bus,"missing morning result")
	else:
		_check(money==wallet and receipt.spent==0,id+" non-casino money")
	_tap(KEY_BACKSPACE)
	scene.stop()
	_check(callback_reached==old_callbacks+1,id+" double settlement after stop")
	_check(receipt==scene.report(),id+" lost last receipt")


func _devices() -> void:
	_open("club")
	_tap(KEY_TAB)
	_check(scene.turn.id=="karaoke","keyboard next room")
	_pad(JOY_BUTTON_RIGHT_SHOULDER,true)
	_pad(JOY_BUTTON_RIGHT_SHOULDER,false)
	_check(scene.turn.id=="vinyl","controller next room")
	_tap(KEY_Q)
	_check(scene.turn.id=="karaoke","previous room")
	_tap(KEY_E)
	scene.hud.buttons={"left":Rect2(10,510,100,100),"right":Rect2(155,510,100,100)}
	_finger(4,Vector2(20,540),true)
	_finger(5,Vector2(67,533),true)
	_check(scene.inputs.held.get("left")==2,"same key by two fingers")
	_finger(4,Vector2(20,540),false)
	_check(scene.inputs.movement().x< -.93,"first release cancelled second finger")
	_drag(5,Vector2(186,576))
	_check(scene.inputs.movement().x>.92 and not scene.inputs.held.has("left"),"drag between arrow keys")
	_finger(5,Vector2(186,576),false)
	_move(.08)
	_check(scene.inputs.movement()==Vector2.ZERO,"stick dead zone")
	_move(-.9)
	_check(scene.inputs.movement().x< -.7,"analog stick")
	_move(.0)
	_check(scene.inputs.held.is_empty(),"controller stuck")
	_key(KEY_W,true)
	_key(KEY_UP,true)
	_key(KEY_W,false)
	_check(scene.inputs.held.get("up")==1,"two keyboard sources")
	_key(KEY_UP,false)
	_tap(KEY_TAB)
	_check(scene.turn.id=="karaoke","unintended room change mid-note")
	_tap(KEY_ESCAPE)
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	_check(not scene.active(),"pause menu selection")


func _close_paths() -> void:
	var old:=callback_reached
	_open("roulette")
	_tap(KEY_E)
	var current:=scene.turn as Episode.Casino
	var expected:=Episode.Casino.wins(current.field,Episode.Casino.WHEEL[current.index],current.number)
	var before:=money
	scene.stop()
	_check(callback_reached==old,"emergency stop called back")
	_check(not scene.active() and game.view.current,"emergency camera")
	_check(money==before+(100 if expected else 0),"emergency roll discarded")
	_open("club")
	nested=true
	_tap(KEY_BACKSPACE)
	_check(scene.active() and scene.turn.id=="cinema" and scene.turn.phase=="ready","nested scene reopened")
	_check(callback_reached==old+1,"nested invitation fired twice")
	_tap(KEY_BACKSPACE)
	_check(callback_reached==old+2 and not scene.active(),"nested exit")
	_open("slots")
	_tap(KEY_H)
	_check(scene.turn.id=="bar","direct bar")
	_tap(KEY_E)
	scene.step(.163)
	_tap(KEY_X)
	var report:Dictionary=results.back()
	_check(report.activity=="bar" and report.outcome=="played","casino classified bar exit as a bet")
	_check(report.bar.home and report.bar.played and report.bar.trouble==0,"quiet home")
	_check(report.bar.witnesses==["art","old_friend_19"],"bar witnesses")
	_open("bar")
	_tap(KEY_E)
	_tap(KEY_F)
	scene.step(.1)
	_tap(KEY_X)
	report=results.back()
	_check(report.bar.home and report.bar.trouble==3 and report.bar.wobble>.8,"deliberate spill")
	_check(report.event=="foam" and not report.disturbance.started,"spill and confetti conflated")


func _run() -> void:
	root.add_child(game)
	base_count=game.get_child_count()
	var i:=0
	for id:String in Book.Listings.POSTERS:
		_roundtrip(id,i)
		i+=1
		await process_frame
	_devices()
	_close_paths()
	_check(game.get_child_count()==base_count,"orphaned children")
	_check(game.hud.clears==venues,"overlay lifecycle")
	_check(game.sound.hushes==2*venues,"audio lifecycle")
	_check(game.rumble>0,"no rumble")
	_check(scene._done.is_null() and not scene.active(),"stale callback")
	game.free()
	await process_frame
	print("Nightlife visits: %d venues, %d returns, %d transfers, %d checks, %d errors"%[venues,callback_reached,movements.size(),checks,errors])
	quit(int(errors>0))

