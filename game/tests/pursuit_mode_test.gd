extends SceneTree
## Exercise the mode boundary without game saves, inventory or a campaign.
const Pursuit:=preload("res://core/pursuit/pursuit.gd")

class Display extends CanvasLayer:
	var reduced:=true
	var touch:=false
	var cleared:=0
	func clear_overlay() -> void:
		cleared+=1

class City extends Node3D:
	var _sun:=DirectionalLight3D.new()
	func _ready() -> void:
		add_child(_sun)

class Audio extends Node:
	var greenlight:=true
	func ambience(value:bool) -> void:
		greenlight=value
	func hush() -> void:
		pass

class Game extends Node3D:
	var mode:="modal"
	var panel:="statement"
	var muted:=true
	var screen_quality:=0
	var reset_camera:=false
	var hud:=Display.new()
	var world:=City.new()
	var camera:=Camera3D.new()
	var sound:=Audio.new()
	var tactile:Control
	func _ready() -> void:
		for child in [world,hud,camera,sound]:
			add_child(child)
		camera.make_current()

var game:=Game.new()
var run:=Pursuit.new(game)
var messages:Array[Dictionary]=[]
var failures:=0


func _initialize() -> void:
	_start.call_deferred()


func _check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",label)


func _key(code:int,pressed:bool=true) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=pressed
	run.input(event)


func _tap(code:int) -> void:
	_key(code)
	_key(code,false)


func _pad(axis:int,value:float) -> void:
	var motion:=InputEventJoypadMotion.new()
	motion.axis=axis
	motion.axis_value=value
	run.input(motion)


func _touch(index:int,point:Vector2,pressed:bool=true) -> void:
	var touch:=InputEventScreenTouch.new()
	touch.index=index
	touch.position=point
	touch.pressed=pressed
	run.input(touch)


func _advance(ticks:int) -> void:
	for i in ticks:
		run.step(1./60.)


func _receive(data:Dictionary) -> void:
	_check(game.mode=="modal" and root.get_camera_3d()==game.camera,"Callback after restoration")
	messages.append(data)


func _start() -> void:
	root.add_child(game)
	await process_frame
	var before:=get_node_count()
	_check(run.start(_receive,{"reason":"mall","car":"plum","boost":2}),"Can start")
	_check(not run.start(_receive),"Second start is rejected")
	_check(run.report().state=="ready" and game.mode=="pursuit","Ready state")
	_check(not game.world._sun.visible and not game.hud.visible and not game.sound.greenlight,"Only mode scene visible")
	_check(root.get_camera_3d()==run.arena.lens.camera,"Mode camera active")
	_key(KEY_W)
	_advance(16)
	run.focus_lost()
	var frozen:float=run.report().countdown
	_advance(180)
	_check(run.report().paused and run.report().countdown==frozen,"Focus suspends countdown")
	_tap(KEY_ESCAPE)
	_key(KEY_W)
	_advance(141)
	_check(run.mode=="running" and run.race.hero.speed>6.,"Driving after countdown")
	_key(KEY_X)
	_advance(1)
	_check(run.report().rear,"Rear glance")
	_key(KEY_X,false)
	_tap(KEY_C)
	_tap(KEY_G)
	_tap(KEY_SHIFT)
	_advance(1)
	_check(run.report().camera==1 and not run.report().rear,"View change")
	_check(run.race.current_horn>.0 and run.report().charges==1,"Horn and boost edges")
	_tap(KEY_ESCAPE)
	var s:float=run.race.hero.s
	_advance(90)
	_check(run.race.hero.s==s and run.inputs.gas()==.0,"Pause clears held keys")
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	_check(run.mode=="countdown" and run.report().attempt==2 and run.race.charges==2,"Retry")
	_advance(90)
	_pad(JOY_AXIS_TRIGGER_RIGHT,.87)
	_pad(JOY_AXIS_LEFT_X,.67)
	_advance(21)
	_check(run.race.hero.speed>.85 and run.race.hero.steer>.0 and run.inputs.pad,"Analog steering and throttle")
	run.focus_lost()
	_tap(KEY_ENTER)
	run.dash.buttons={"left":Rect2(20.,220.,98.,94.),"horn":Rect2(600.,202.,90.,99.)}
	_touch(1,Vector2(57.,272.))
	_touch(2,Vector2(649.,221.))
	_advance(2)
	_check(run.inputs.turn()<.0 and run.inputs.gas()>.9 and run.race.current_horn>.0,"Simultaneous touch, auto throttle and horn")
	_touch(2,Vector2(649.,221.),false)
	_check(run.inputs.turn()<.0,"Independent touch release")
	_touch(1,Vector2(57.,272.),false)
	_tap(KEY_ESCAPE)
	_tap(KEY_UP)
	_tap(KEY_ENTER)
	_check(not run.active() and messages.size()==1 and messages[0].outcome=="left","Single leave callback")
	_check(game.world._sun.visible and game.hud.visible and game.sound.greenlight and game.panel=="statement","Original scene restored")
	run.stop()
	_check(messages.size()==1 and game.mode=="modal","Idempotent stop")
	await process_frame
	await process_frame
	_check(get_node_count()==before,"No arena or controller left in the tree")
	_check(run.start(_receive,{"reason":"traffic","car":"unknown"}),"Alternate entry")
	_check(run.report().car=="cherry" and run.report().voice=="pursuit_patrol","Traffic opening and fallback car")
	_tap(KEY_E)
	_advance(780)
	_check(run.mode=="result" and run.race.state=="lost","Stationary car loses to patrol")
	_tap(KEY_ESCAPE)
	_check(messages.size()==2 and messages[1].outcome=="lost","Loss confirmation")
	_check(run.start(_receive),"Practice entry")
	run.stop()
	_check(messages.size()==2 and not run.active(),"Cancelled without callback")
	game.queue_free()
	await process_frame
	await process_frame
	if failures==0:
		print("PASS pursuit lifecycle, three input devices, pause and safe return")
	quit(1 if failures else 0)

