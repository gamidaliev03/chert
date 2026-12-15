extends RefCounted
const Shop:=preload("shop.gd")
const Tune:=preload("tune.gd")
const Meter:=preload("meter.gd")
var game
var tune:Tune
var shop:Shop
var meter:Meter
var layer:CanvasLayer
var _previous:={}
var _done:=Callable()
var _mouse:=-999
var _last_note:=0
var _sing:=.0


func _init(owner) -> void:
	game=owner


func active() -> bool:
	return tune!=null and is_instance_valid(shop)


func start(done:Callable,options:Dictionary={}) -> bool:
	if active() or int(options.get("cap",0))<=0:
		return false
	_done=done
	tune=Tune.new(options)
	var sun:Node3D=game.world.get("_sun")
	_previous={"sun":sun,"day":sun.visible,"camera":game.get_viewport().get_camera_3d(),"mouse":Input.mouse_mode,
		"hud":game.hud.visible,"sound":game.sound.greenlight,"mode":game.mode,"panel":game.panel}
	game.mode="pawn"
	game.panel="pawn"
	game.player.stop()
	game.hud.clear_overlay()
	game.hud.hide()
	game.tactile._clear()
	game.sound.hush()
	game.sound.ambience(false)
	sun.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	shop=Shop.new()
	game.add_child(shop)
	shop.build(options,bool(game.hud.reduced))
	layer=CanvasLayer.new()
	layer.layer=119
	game.add_child(layer)
	meter=Meter.new()
	layer.add_child(meter)
	meter.setup(tune,game.hud.touch)
	_last_note=roundi(tune.dial*18.)
	_sing=.0
	_mouse=-999
	game.sound.cue("latch",-15.)
	game.sound.dialogue("tv_more" if int(options.get("repeat",0))>0 else "tv_first",shop.lady)
	step(.0)
	return true


func _toggle() -> void:
	tune.aiming=-1.
	tune.press=false
	_mouse=-999
	tune.pause=not tune.pause
	game.sound.cue("flip",-20.)
	meter.queue_redraw()


func focus_lost() -> void:
	if active() and not tune.pause and tune.state!="exit":
		_toggle()


func _pointer(finger:int,p:Vector2,pressed:bool,drag:bool) -> void:
	if not pressed:
		if finger==_mouse:
			_mouse=-999
			tune.aiming=-1.
			tune.press=false
		return
	if not drag:
		if tune.pause:
			if meter.no.has_point(p):
				_cancel()
			elif meter.yes.has_point(p):
				_toggle()
			return
		if meter.stop.grow(10.).has_point(p):
			_toggle()
			return
		if tune.state=="offer":
			if meter.yes.has_point(p):
				tune.hit()
			elif meter.no.has_point(p):
				_cancel()
			return
		if not meter.target.grow(48.).has_point(p):
			return
		_mouse=finger
	if _mouse==finger and tune.state=="tune":
		tune.press=true
		tune.aiming=clampf((p.x-meter.target.position.x)/meter.target.size.x,.0,1.)


func input(event:InputEvent) -> bool:
	if not active() or tune.state=="exit":
		return false
	if event is InputEventScreenTouch:
		_pointer(event.index,event.position,event.pressed,false)
	elif event is InputEventScreenDrag:
		_pointer(event.index,event.position,true,true)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=-1:
		_pointer(-1,event.position,event.pressed,false)
	elif event is InputEventMouseMotion and _mouse==-1:
		_pointer(-1,event.position,true,true)
	elif event.is_pressed() and not event.is_echo():
		var secondary:bool=event.is_action_pressed("provoke") or event is InputEventJoypadButton and event.button_index==JOY_BUTTON_B
		var ok:bool=event.is_action_pressed("act") or event.is_action_pressed("jump") or (event is InputEventKey and event.keycode==KEY_ENTER)
		if event.is_action_pressed("pause"):
			_toggle()
		elif tune.pause:
			if secondary or event is InputEventKey and (event.physical_keycode==KEY_2 or event.keycode==KEY_2):
				_cancel()
			elif ok or event is InputEventKey and (event.physical_keycode==KEY_1 or event.keycode==KEY_1):
				_toggle()
		elif secondary and tune.state=="offer":
			_cancel()
		elif ok:
			tune.hit()
	return true


func step(dt:float) -> void:
	if not active() or tune.pause:
		return
	tune.wheel=Input.get_axis("move_left","move_right")
	var cue:=tune.tick(dt)
	if not tune.live:
		_finish()
		return
	_sing=maxf(.0,_sing-dt)
	if tune.state=="tune" and absi(_last_note-roundi(tune.dial*18.))>=2 and _sing<=.0:
		_last_note=roundi(tune.dial*18.)
		_sing=.13
		game.sound.cue("flip",-27.)
	match cue:
		"cash":
			shop.lady.gesture("give")
			game.sound.dialogue("tv_go",shop.lady)
			game.sound.cue("latch",-18.)
		"static":
			game.sound.cue("latch",-23.)
		"chime":
			shop.lady.gesture("nod")
			game.sound.cue("task",-17.)
			game.sound.dialogue(["tv_fish","tv_foot","tv_sunset"][tune.channel],shop.lady)
			game._rumble(.06,.05)
		"next":
			game.sound.cue("latch",-20.)
	shop.update(tune.elapsed,tune.dial,tune.quality(),tune.channel,tune.pulse,
		1.-smoothstep(.0,.82,tune.countdown) if tune.state=="exit" else .0,dt)
	meter.queue_redraw()


func _cancel() -> void:
	tune.finish()
	_finish()


func _finish() -> void:
	var result:=tune.result.duplicate(true)
	var fn:=_done
	stop()
	if fn.is_valid():
		fn.call(result)


func stop() -> void:
	if not active():
		_done=Callable()
		return
	game.sound.hush()
	shop.hide()
	shop.queue_free()
	layer.hide()
	layer.queue_free()
	if is_instance_valid(_previous.camera):
		_previous.camera.make_current()
	if is_instance_valid(_previous.sun):
		_previous.sun.visible=_previous.day
	game.hud.visible=_previous.hud
	game.mode=_previous.mode
	game.panel=_previous.panel
	if _previous.sound:
		game.sound.ambience(true)
	Input.mouse_mode=_previous.mouse
	_mouse=-999
	shop=null
	tune=null
	meter=null
	layer=null
	_done=Callable()
	_previous={}


func report() -> Dictionary:
	return tune.report() if active() else {}
