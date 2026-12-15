extends RefCounted
## Standalone episode for Episodes.open("minibus", done, options). Changes to
## time, tickets, the wallet ledger and reputation belong to the street callback.
const Ride:=preload("res://sim/minibus/ride.gd")
const Stage:=preload("stage.gd")
const HUD:=preload("hud.gd")
const Score:=preload("score.gd")
const Controls:=preload("controls.gd")
var game
var ride:Ride
var arena:Stage
var hud:HUD
var keys:Controls
var score:Score
var layer:CanvasLayer
var _callback:=Callable()
var _previous:={}
var _last:={}
var _counter:=0
var _finishing:=false


func _init(owner)->void:
	game=owner


func active()->bool:
	return ride!=null and is_instance_valid(arena)


func start(done:Callable,options:Dictionary={})->bool:
	if active() or _finishing or not is_instance_valid(game) or not game.is_inside_tree():
		return false
	_callback=done
	_counter=0
	_last.clear()
	var population:Dictionary={}
	var friday=game.get("friday")
	if friday!=null and friday.get("population")!=null and friday.population.get("people") is Dictionary:
		population=friday.population.people
	ride=Ride.new(options,population,bool(game.hud.reduced))
	if ride.mode=="unavailable":
		_callback=Callable()
		_last={"active":false,"state":"unavailable"}
		ride=null
		return false
	keys=Controls.new()
	keys.touch=bool(game.hud.touch)
	keys.pad=not keys.touch and not Input.get_connected_joypads().is_empty()
	var light:Node3D=game.world.get("_sun") if is_instance_valid(game.get("world")) else null
	var sound=game.get("sound")
	_previous={"camera":game.get_viewport().get_camera_3d(),"sun":light,"sun_visible":light.visible if light else false,
		"panel":str(game.panel),"hud":game.hud.visible,"mouse":Input.mouse_mode,
		"ambience":bool(sound.get("greenlight")) if is_instance_valid(sound) else false}
	game.mode="minibus"
	game.panel="minibus"
	if light:
		light.hide()
	if is_instance_valid(sound):
		sound.hush()
		sound.ambience(false)
	game.hud.clear_overlay()
	game.hud.hide()
	if keys.touch and is_instance_valid(game.get("tactile")):
		game.tactile._clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	arena=Stage.new()
	game.add_child(arena)
	arena.build(ride,game.screen_quality==0)
	layer=CanvasLayer.new()
	layer.name="MinibusTicket"
	layer.layer=118
	game.add_child(layer)
	hud=HUD.new()
	layer.add_child(hud)
	hud.build(arena,ride,keys)
	score=Score.new()
	arena.add_child(score)
	score.setup(game)
	_dispatch()
	_present(.0)
	return true


func _dispatch()->void:
	if not active():
		return
	for item:Dictionary in ride.events:
		var value:String=item.value
		match item.event:
			"screen":
				keys.reset()
				arena.cast.active_guest=arena.cast.guests[ride.selected]
			"voice":
				score.voice(value,arena.cast.speaker(value))
			"cue":
				score.cue(value)
				arena.react(value)
				if value in ["punch","puff","bonk","photo","croak"] and game.has_method("_rumble") and not ride.reduced:
					game.call("_rumble",.125,.065)
			"paused":
				keys.reset()
				score.hold(ride.paused)
			"memory":
				arena.cast.react("memory")
				score.cue("ding")
			"toast":
				hud.show_note(value)
			"finish":
				_finish()
				return
	ride.events.clear()


func input(event:InputEvent)->bool:
	if not active():
		return false
	var code:=keys.read(event,hud)
	if code.is_empty():
		return true
	if code=="drop":
		ride.command("act")
		ride.command("act",false)
	else:
		ride.command(code,keys.pressed())
	_dispatch()
	if active():
		_present(.0)
	return true


func _present(dt:float)->void:
	if not active():
		return
	var elapsed:=.0 if ride.paused else dt
	if not ride.paused:
		arena.pose(ride,elapsed)
	score.tick(ride,arena.road.speed,elapsed)
	hud.present(elapsed,score.caption)


func step(delta:float)->void:
	if not active() or not is_finite(delta) or delta<.0:
		return
	var dt:=minf(.16,delta)
	_counter+=1
	ride.step(dt,keys.axis(),keys.point)
	_dispatch()
	_present(dt)


func focus_lost()->void:
	if not active():
		return
	keys.reset()
	ride.pause(true)
	_dispatch()
	hud.present(.0,score.caption)


func _finish()->void:
	if not active() or _finishing:
		return
	_finishing=true
	var callback:=_callback
	var receipt:=ride.receipt.duplicate(true)
	stop()
	_last=receipt.duplicate(true)
	_finishing=false
	if callback.is_valid():
		callback.call(receipt)


func stop()->void:
	if not ride:
		return
	_callback=Callable()
	keys.reset()
	if is_instance_valid(score):
		score.retire()
	if is_instance_valid(game):
		var former:Camera3D=_previous.get("camera")
		if is_instance_valid(former) and former.is_inside_tree():
			former.make_current()
		var sun:Node3D=_previous.get("sun")
		if is_instance_valid(sun):
			sun.visible=bool(_previous.get("sun_visible",true))
		if is_instance_valid(game.get("sound")):
			game.sound.hush()
			if _previous.get("ambience",false):
				game.sound.ambience(true)
		game.mode="modal"
		game.panel=str(_previous.get("panel",""))
		game.hud.visible=bool(_previous.get("hud",true))
		game.reset_camera=true
		Input.mouse_mode=int(_previous.get("mouse",Input.MOUSE_MODE_VISIBLE))
	for node in [layer,arena]:
		if is_instance_valid(node):
			node.hide()
			if node.get_parent():
				node.get_parent().remove_child(node)
			node.queue_free()
	_previous.clear()
	layer=null
	hud=null
	score=null
	arena=null
	ride=null
	keys=null


func report()->Dictionary:
	if not active():
		return _last.duplicate(true) if not _last.is_empty() else {"active":false,"state":"idle"}
	var data:=ride.report()
	data.touch=keys.touch
	data.gamepad=keys.pad
	data.voice=score.last
	data.sounds=score.produced
	data.actors=arena.cast.riders.size()
	data.contacts=[arena.cast.hip_gap,arena.cast.foot_gap,arena.cast.driver_gap,arena.cast.pin_gap]
	data.road=arena.road.travel
	data.picture=arena.picture.fired
	data.developed=arena.picture.image!=null
	data.frames=_counter
	data.buttons={}
	for id:String in hud.buttons:
		var r:Rect2=hud.buttons[id]
		data.buttons[id]=[r.position.x,r.position.y,r.size.x,r.size.y]
	return data
