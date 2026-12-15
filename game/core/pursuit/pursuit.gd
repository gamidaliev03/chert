extends RefCounted
## Host boundary. Only the caller settles a campaign outcome. The run owns
## no player position, inventory, money, persistent score or save data.
const Race:=preload("race.gd")
const Arena:=preload("arena.gd")
const Controls:=preload("controls.gd")
const Dash:=preload("dash.gd")
const Mixer:=preload("mixer.gd")
const COUNTDOWN:=1.37
var game
var race:Race
var arena:Arena
var inputs:=Controls.new()
var dash:Dash
var mixer:Mixer
var layer:CanvasLayer
var mode:="idle"
var paused:=false
var countdown:=.0
var elapsed:=.0
var _done:=Callable()
var _prior:Dictionary={}
var _last:Dictionary={}
var _after:=.0
var _initial:=true
var _start_line:=""
var _previous_gate:=-1


func _init(owner) -> void:
	game=owner


func active() -> bool:
	return mode!="idle" and is_instance_valid(arena)


func start(done:Callable,options:Dictionary={}) -> bool:
	if active() or not is_instance_valid(game) or not game.is_inside_tree():
		return false
	_done=done
	_last.clear()
	race=Race.new(options)
	inputs=Controls.new()
	inputs.touch=bool(game.hud.touch)
	inputs.pad=not inputs.touch and not Input.get_connected_joypads().is_empty()
	var native_sun:Node3D=game.world.get("_sun") if is_instance_valid(game.world) else null
	_prior={"panel":str(game.panel),"mouse":Input.mouse_mode,"hud":game.hud.visible,
		"camera":game.get_viewport().get_camera_3d(),"sun":native_sun,
		"day":native_sun.visible if native_sun else false,"audio":bool(game.sound.greenlight)}
	game.mode="pursuit"
	game.panel="pursuit"
	game.sound.hush()
	game.sound.ambience(false)
	game.hud.clear_overlay()
	game.hud.hide()
	if inputs.touch and is_instance_valid(game.tactile):
		game.tactile._clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if native_sun:
		native_sun.hide()
	arena=Arena.new()
	game.add_child(arena)
	arena.build(race,bool(game.hud.reduced),game.screen_quality==0)
	layer=CanvasLayer.new()
	layer.name="PlanInterception"
	layer.layer=118
	game.add_child(layer)
	dash=Dash.new()
	layer.add_child(dash)
	dash.prepare(race,inputs)
	mixer=Mixer.new()
	arena.add_child(mixer)
	mixer.setup(game)
	paused=false
	_initial=true
	elapsed=.0
	countdown=.0
	_after=.0
	mode="ready"
	_start_line="pursuit_cash" if race.reason=="mall" else "pursuit_patrol" if race.reason=="traffic" else "pursuit_sport"
	mixer.say(_start_line)
	_present(.0)
	return true


func input(event:InputEvent) -> bool:
	if not active():
		return false
	var menu:=paused or mode=="result" or mode=="ready"
	var command:=inputs.read(event,dash,menu)
	if paused or mode=="result":
		if command=="gas" and event is InputEventKey:
			command="up"
		elif command=="brake" and event is InputEventKey:
			command="down"
	if command=="":
		if event is InputEventAction and event.pressed:
			if event.action in ["pause","ui_cancel"]:
				command="pause"
			elif event.action in ["interact","ui_accept"]:
				command="accept"
		if command=="":
			return true
	if command in ["pause","back"]:
		if mode=="result":
			_complete(race.state)
		elif mode in ["won","lost"]:
			mode="result"
			_present(.0)
		else:
			_pause(not paused)
		return true
	if command in ["up","down","left","right","next"] and menu:
		dash.move(-1 if command in ["up","left"] else 1)
		return true
	if mode=="ready" and not paused and command=="gas":
		_begin()
		return true
	if command=="accept":
		if mode in ["won","lost"]:
			mode="result"
			_present(.0)
			return true
		command=dash.command()
	match command:
		"start":
			if mode=="ready" and not paused:
				_begin()
		"resume":
			_pause(false)
		"retry","replay","again":
			if paused or mode=="result":
				_restart(command!="retry")
		"finish","accept_loss":
			if mode=="result":
				_complete(race.state)
		"leave":
			if paused or mode=="ready":
				_complete("left")
		"camera":
			if mode=="running" and not paused:
				arena.lens.cycle()
		"auto":
			if not paused:
				inputs.auto_gas=not inputs.auto_gas
	return true


func _begin() -> void:
	mode="countdown"
	countdown=COUNTDOWN
	_previous_gate=2
	mixer.cue("count")
	if _initial:
		mixer.say("pursuit_start")
		_initial=false
	_present(.0)


func _pause(on:bool) -> void:
	if paused==on:
		return
	paused=on
	inputs.clear()
	arena.lens.rear=false
	mixer.hold(on)
	_present(.0)


func _restart(all:bool) -> void:
	inputs.clear()
	mixer.reset()
	race.retry(all)
	arena.reset()
	paused=false
	_after=.0
	dash.notice_time=.0
	dash.impact=.0
	dash.boost_flash=.0
	_begin()


func focus_lost() -> void:
	if not active():
		return
	inputs.clear()
	if mode!="result":
		_pause(true)


func step(delta:float) -> void:
	if not active() or not is_finite(delta) or delta<.0:
		return
	var dt:=minf(.18,delta)
	if paused:
		_present(.0)
		return
	elapsed+=dt
	if mode=="countdown":
		countdown=maxf(.0,countdown-dt)
		if countdown<.72 and _previous_gate==2:
			_previous_gate=1
			mixer.cue("count")
		if countdown<=.0:
			mixer.cue("start")
			mode="running"
	elif mode=="running":
		arena.lens.rear=inputs.down("rear")
		race.advance(dt,inputs.gas(),inputs.turn(),inputs.down("drift"),inputs.horn(),inputs.boost())
		for message in race.events:
			_event(message)
		if race.state!="running":
			mode=race.state
			_after=.0
			arena.lens.rear=false
			inputs.clear()
	elif mode in ["won","lost"]:
		_after+=dt
		if _after>=(2.14 if race.state=="won" else 3.17):
			mode="result"
	arena.advance(mode,dt)
	mixer.step(race,mode,dt)
	_present(dt)


func _event(message:Dictionary) -> void:
	arena.react(message)
	var command:String=message.event
	if command=="voice":
		mixer.say(message.line,race.state!="running")
		return
	mixer.cue(command)
	match command:
		"signal":
			dash.announce(Race.FRIEND_NAMES[message.index]+" машет в ответ!  +295")
		"check":
			dash.announce("Участок "+str(message.index+1)+"    /    "+Race.Road.TITLES[message.index])
		"route":
			dash.announce("По мосту" if message.route=="bridge" else "Через причал")
		"hit":
			dash.impact=.0 if arena.reduced else 1.
			dash.announce("Удар   +2 с",Dash.RED,.861)
			if game.has_method("_rumble"):
				game._rumble(clampf(message.force*.037,.136,.346),.093)
		"boost":
			dash.boost_flash=.0 if arena.reduced else 1.
			dash.announce("Рывок!",Dash.GOLD,.87)
		"drift":
			dash.announce("Занос   +"+str(message.score),Dash.GOLD,.826)


func _present(dt:float) -> void:
	dash.mirror=arena.mirror.image()
	dash.visible_target=false
	var friend:=race.signal_target()
	if friend>=0 and mode=="running" and not arena.lens.rear:
		var road:=race.road
		var s:float=Race.Road.FRIENDS[friend]
		var side:=road.side_at(friend,race.hero.s,race.hero.x)
		var position:=arena.to_global(road.pos(s,side*(road.width(s)+1.076),2.664))
		var camera:=arena.lens.camera
		if not camera.is_position_behind(position):
			dash.visible_target=true
			dash.target=camera.unproject_position(position)
	dash.present(mode,paused,dt,countdown,mixer.subtitle,arena.lens.rear)


func _complete(outcome:String) -> void:
	if not active():
		return
	var result:=race.report()
	result.state=outcome
	result.outcome=outcome
	result.won=outcome=="won"
	if not result.won:
		result.stars=0
	var callback:=_done
	stop()
	_last=result.duplicate(true)
	_last.active=false
	if callback.is_valid():
		callback.call(result)


func stop() -> void:
	if mode=="idle":
		return
	mode="idle"
	paused=false
	inputs.clear()
	_done=Callable()
	if is_instance_valid(mixer):
		mixer.retire()
	if is_instance_valid(game):
		game.sound.hush()
		if bool(_prior.get("audio",false)):
			game.sound.ambience(true)
		game.mode="modal"
		game.panel=str(_prior.get("panel",""))
		game.hud.visible=bool(_prior.get("hud",true))
		game.reset_camera=true
		var sun:Node3D=_prior.get("sun")
		if is_instance_valid(sun):
			sun.visible=bool(_prior.get("day",true))
		var camera:Camera3D=_prior.get("camera")
		if is_instance_valid(camera) and camera.is_inside_tree():
			camera.make_current()
		Input.mouse_mode=int(_prior.get("mouse",Input.MOUSE_MODE_VISIBLE))
	for node in [layer,arena]:
		if is_instance_valid(node):
			node.hide()
			if node.get_parent():
				node.get_parent().remove_child(node)
			node.queue_free()
	layer=null
	arena=null
	dash=null
	mixer=null
	race=null
	_prior.clear()


func report() -> Dictionary:
	if not active():
		return _last.duplicate(true) if not _last.is_empty() else {"active":false,"state":"idle"}
	var out:=race.report()
	out.active=true
	out.race_state=race.state
	out.state="paused" if paused else mode
	out.mode=mode
	out.bystanders=arena.people.seen
	out.reactions=arena.people.reactions
	out.cheers=arena.people.cheers
	out.paused=paused
	out.camera=arena.lens.index
	out.rear=arena.lens.rear
	out.countdown=countdown
	out.touch=inputs.touch
	out.gamepad=inputs.pad
	out.auto_gas=inputs.auto_gas
	out.selection=dash.command()
	out.controls=dash.menu()
	out.voice=mixer.last_line
	out.buttons={}
	for id:String in dash.buttons:
		var rect:Rect2=dash.buttons[id]
		out.buttons[id]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	return out

