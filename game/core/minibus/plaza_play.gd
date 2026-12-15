extends RefCounted
## A temporary camera over the city itself. The city clock stops while this
## episode owns input. Closing it never changes the player's saved position.
const Round:=preload("res://sim/minibus/plaza_round.gd")
const Stage:=preload("plaza_stage.gd")
const HUD:=preload("plaza_hud.gd")
const Band:=preload("plaza_band.gd")
const Keys:=preload("controls.gd")
const SPOKEN:={"tea":"tea","concert":"keys","rematch":"ring"}
const ID:="clock_meet"
var game
var run:Round
var board:HUD
var keys:Keys
var band:Band
var scene:Stage
var layer:CanvasLayer
var _previous:={}
var _callback:=Callable()
var _last:={}
var _frames:=0
var _voice:=""


func _init(owner)->void:
	game=owner


func active()->bool:
	return run!=null and is_instance_valid(scene)


func start(done:Callable,options:Dictionary={})->bool:
	if active() or not is_instance_valid(game) or not game.is_inside_tree() or not options.has("card"):
		return false
	var card:Dictionary=options.card
	if not SPOKEN.has(card.get("kind")):
		return false
	_callback=done
	_frames=0
	_voice="_f" if card.woman else "_m"
	_last={}
	_previous={"camera":game.get_viewport().get_camera_3d(),"panel":str(game.panel),
		"player":game.player.visible,"hud":game.hud.visible,"mouse":Input.mouse_mode}
	game.mode=ID
	game.panel=ID
	game.player.stop()
	game.player.hide()
	game.sound.hush()
	game.hud.clear_overlay()
	game.hud.hide()
	game.hud.notice.get_parent().hide()
	keys=Keys.new()
	keys.touch=bool(game.hud.touch)
	keys.pad=not keys.touch and not Input.get_connected_joypads().is_empty()
	if keys.touch and is_instance_valid(game.get("tactile")):
		game.tactile._clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	run=Round.new(card,bool(options.get("easy",false)),bool(game.hud.reduced))
	scene=Stage.new()
	game.add_child(scene)
	scene.build(run,game.minutes/60.)
	layer=CanvasLayer.new()
	layer.name="Встреча"
	layer.layer=118
	game.add_child(layer)
	board=HUD.new()
	layer.add_child(board)
	board.build(scene,run,keys)
	band=Band.new()
	scene.add_child(band)
	band.prepare(game)
	_dispatch()
	band.voice(SPOKEN[card.kind]+_voice,scene.folks.active_guest)
	_update(.0)
	return true


func _dispatch()->void:
	if not active():
		return
	for info:Dictionary in run.events:
		var code:=str(info.code)
		scene.react(code,run)
		match code:
			"finish":
				var callback:=_callback
				var receipt:=run.result()
				stop()
				_last=receipt.duplicate(true)
				if callback.is_valid():
					callback.call(receipt)
				return
			"paused":
				keys.reset()
				band.hold(run.paused)
			"reset":
				keys.reset()
				band.hush()
			"won","lost":
				keys.reset()
				if code=="won":
					band.voice("bow"+_voice,scene.folks.active_guest)
			_:
				band.perform(code)
				if not run.reduced and code in ["puff","bonk","spill"] and game.has_method("_rumble"):
					game._rumble(.121,.074)
	run.events.clear()


func _update(dt:float)->void:
	if active():
		if not run.paused:
			scene.pose(run,dt)
			band.tempo(run,dt)
		board.refresh(band.caption)


func step(dt:float)->void:
	if not active() or not is_finite(dt) or dt<.0:
		return
	_frames+=1
	var delta:=minf(dt,.2)
	var steer:=keys.axis() if not is_finite(keys.point) else keys.point
	var moving:=keys.down("up") or keys.stick.y<-.383 or is_finite(keys.point)
	run.tick(delta,steer,moving)
	_dispatch()
	_update(delta)


func input(event:InputEvent)->bool:
	if not active():
		return false
	var code:=keys.read(event,board)
	if code=="":
		return true
	run.command(code,keys.pressed())
	_dispatch()
	_update(.0)
	return true


func focus_lost()->void:
	if not active():
		return
	keys.reset()
	run.suspend(true)
	_dispatch()
	board.refresh(band.caption)


func stop()->void:
	_callback=Callable()
	if run==null:
		return
	keys.reset()
	if is_instance_valid(band):
		band.retire()
	if is_instance_valid(game):
		var camera:Camera3D=_previous.get("camera")
		if is_instance_valid(camera) and camera.is_inside_tree():
			camera.make_current()
		game.mode="modal"
		game.panel=str(_previous.get("panel",""))
		game.player.visible=bool(_previous.get("player",true))
		game.hud.visible=bool(_previous.get("hud",true))
		game.reset_camera=true
		Input.mouse_mode=int(_previous.get("mouse",Input.MOUSE_MODE_VISIBLE))
	for node in [scene,layer]:
		if is_instance_valid(node):
			node.hide()
			if node.get_parent():
				node.get_parent().remove_child(node)
			node.queue_free()
	_previous.clear()
	run=null
	layer=null
	board=null
	band=null
	scene=null
	keys=null


func report()->Dictionary:
	if not active():
		return _last.duplicate(true) if not _last.is_empty() else {"active":false,"state":"idle"}
	var r:=run.report()
	r.name=run.card.name
	r.person=run.card.face
	r.seat=run.card.seat
	r.voice=band.last
	r.sounds=band.produced
	r.frames=_frames
	r.contacts=scene.contacts()
	r.touch=keys.touch
	r.pad=keys.pad
	r.buttons={}
	for code:String in board.buttons:
		var rect:Rect2=board.buttons[code]
		r.buttons[code]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	return r
