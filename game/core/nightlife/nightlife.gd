extends RefCounted
## Venue controller. Only one set and camera are mounted at a time. The
## episode owns no world resources, clock, save slot, debts or relationships.
const Book:=preload("book.gd")
const Turn:=preload("turn.gd")
const Room:=preload("room.gd")
const Controls:=preload("controls.gd")
const Hud:=preload("hud.gd")
const Band:=preload("band.gd")
const Rally:=preload("commotion.gd")
const Show:=preload("rhythm.gd")
const Vinyl:=preload("vinyl.gd")
const Pool:=preload("billiards.gd")
const Casino:=preload("house.gd")
const GAMES:={
	"show":[Show,preload("revue.gd")],
	"billiards":[Pool,preload("billiard_room.gd")],
	"casino":[Casino,preload("casino_room.gd")],
	"vinyl":[Vinyl,preload("record_room.gd")],
	"food":[preload("meal.gd"),preload("diner.gd")],
	"company":[preload("after.gd"),preload("refuge.gd")],
	"cinema":[preload("cinema.gd"),preload("theatre_room.gd")],
	"bar":[preload("bar.gd"),preload("barroom.gd")],
	"commotion":[Rally,preload("floor_show.gd")]
}
var game
var book:Book
var turn:Turn
var arena:Room
var layer:CanvasLayer
var hud:Hud
var inputs:Controls
var music:Band
var paused:=false
var _previous:Dictionary={}
var _done:=Callable()
var _last:Dictionary={}
var _reduced:=false
var _low:=false
var _finishing:=false
var _generation:=0
var _cursor:=0


func _init(owner) -> void:
	game=owner


func active() -> bool:
	return book!=null and turn!=null and is_instance_valid(arena)


func start(done:Callable,options:Dictionary={}) -> bool:
	if book!=null or not is_instance_valid(game) or not game.is_inside_tree():
		return false
	_generation+=1
	_finishing=false
	paused=false
	_cursor=0
	_last.clear()
	_done=done
	book=Book.new(options)
	if book.first!="sleepover" and not book.rooms.has("bar"):
		book.rooms.append("bar")
	inputs=Controls.new()
	inputs.touch=bool(game.hud.touch)
	inputs.pad=not inputs.touch and not Input.get_connected_joypads().is_empty()
	_reduced=bool(game.hud.reduced)
	_low=game.get("screen_quality")==0
	var sun:Node3D=game.world.get("_sun") if is_instance_valid(game.get("world")) else null
	var audio=game.get("sound")
	_previous={"sun":sun,"day":sun.visible if sun else false,"camera":game.get_viewport().get_camera_3d(),
		"audio":bool(audio.get("greenlight")) if is_instance_valid(audio) else false,
		"panel":str(game.panel),"hud":game.hud.visible,"mouse":Input.mouse_mode}
	game.mode="nightlife"
	game.panel="nightlife"
	if is_instance_valid(audio):
		audio.hush()
		audio.ambience(false)
	game.hud.clear_overlay()
	game.hud.hide()
	if inputs.touch and is_instance_valid(game.get("tactile")):
		game.tactile._clear()
	if sun:
		sun.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	layer=CanvasLayer.new()
	layer.name="AfterHoursMenu"
	layer.layer=118
	game.add_child(layer)
	hud=Hud.new()
	layer.add_child(hud)
	hud.build(inputs)
	music=Band.new()
	layer.add_child(music)
	music.setup(game)
	_mount(book.first,false)
	return active()


func _detach(node:Node) -> void:
	if not is_instance_valid(node):
		return
	if node is Node3D or node is CanvasLayer:
		node.hide()
	var parent:=node.get_parent()
	if is_instance_valid(parent):
		parent.remove_child(node)
	node.queue_free()


func _mount(id:String,incident:bool) -> void:
	if arena:
		_detach(arena)
	inputs.reset()
	music.second("")
	var slot:="commotion" if incident else Book.Listings.zone(id)
	var pair:Array=GAMES[slot]
	turn=pair[0].new(book,id)
	turn.open()
	arena=pair[1].new()
	game.add_child(arena)
	arena.build(turn,_low,_reduced)
	hud.enter(turn)
	_dispatch()
	_present(.0)


func _change(id:String,incident:=false) -> void:
	if not active() or turn is Rally or _finishing:
		return
	if incident:
		if book.disturbance.started:
			return
		id=turn.id
	elif id==turn.id or id not in book.rooms:
		return
	if not turn.separate():
		return
	# A roulette wheel already in motion cannot be canceled. Closing a
	# pending poker hand is a fold unless a showdown has already started.
	_dispatch()
	if not active():
		return
	if paused:
		_pause(false)
	_mount(id,incident)


func _neighbour(delta:int) -> void:
	if turn is Rally or book.rooms.size()<2:
		return
	var next:=posmod(book.rooms.find(turn.id)+delta,book.rooms.size())
	_change(book.rooms[next])


func _pause(on:bool) -> void:
	if not active() or _finishing:
		return
	if paused and not on and turn is Show:
		turn.rejoin()
	paused=on
	_cursor=0
	inputs.reset()
	music.hold(on)
	hud.present(.0,on,_cursor)


func focus_lost() -> void:
	_pause(true)


func _paused_code(code:String) -> void:
	if code in ["pause","resume","third"]:
		_pause(false)
	elif code=="exit":
		_finish()
	elif code in ["left","up","right","down"]:
		_cursor=posmod(_cursor+(1 if code in ["right","down"] else -1),hud.menu().size())
		hud.present(.0,true,_cursor)
	elif code=="accept":
		_paused_code(hud.menu()[_cursor])
	elif code in ["previous","next"]:
		_neighbour(-1 if code=="previous" else 1)


func _handle(code:String) -> void:
	if not active() or _finishing:
		return
	if paused:
		_paused_code(code)
		return
	match code:
		"pause":_pause(true)
		"exit":_finish()
		"confetti":_change(turn.id,true)
		"previous","next":
			if turn.phase!="play":
				_neighbour(-1 if code=="previous" else 1)
		"bar":
			if turn.phase!="play":
				_change("bar")
		"@stage":
			turn.point(arena.interaction(inputs.point),inputs.drag,inputs.release)
		"@power":
			if turn is Pool and turn.phase=="play":
				turn.power=hud.power_at(inputs.point)
		_:
			if code.begins_with("room_") and turn.phase!="play":
				_change(code.trim_prefix("room_"))
			else:
				turn.command(code)


func input(event:InputEvent) -> bool:
	if not active() or _finishing:
		return false
	var token:=_generation
	var code:=inputs.read(event,hud)
	if code!="":
		_handle(code)
		if token!=_generation:
			return true
		_dispatch()
	if active() and token==_generation:
		hud.present(.0,paused,_cursor)
	return true


func step(delta:float) -> void:
	if not active() or _finishing or not is_finite(delta) or delta<.0:
		return
	var token:=_generation
	var dt:=minf(.189,delta) if not paused else .0
	if dt>.0:
		if turn is Show and not turn is Rally and turn.phase=="play":
			dt=minf(.189,music.follow(dt,turn.time,turn.playing<.0))
		var motion:=inputs.movement()
		var previous:=turn.phase
		var left:=dt
		while left>.00001:
			var step_time:=minf(left,.025)
			turn.advance(step_time,motion,inputs.held)
			left-=step_time
			if turn.phase!=previous:
				break
		_dispatch()
	if active() and token==_generation:
		_present(dt)


func _dispatch() -> void:
	while active() and not book.pending.is_empty():
		var e:Dictionary=book.pending.pop_front()
		match str(e.type):
			"cue":
				music.cue(e.key,e.pitch,e.gain)
			"music":
				music.theme(e.key,e.bpm,e.reset)
			"second":
				music.second(e.key)
			"trick","bump","done":
				if e.type=="done":
					inputs.reset()
					arena.effect(str(e.key))
				if game.has_method("_rumble") and not _reduced:
					game.call("_rumble",.122 if e.type=="bump" else .064,.069)
			"confetti":
				_change(turn.id,true)
				return
			"leave":
				_finish()
				return


func _present(dt:float) -> void:
	if not active():
		return
	if not paused:
		arena.update(turn,dt)
		if turn is Vinyl:
			music.mix(dt,turn.phase=="play",turn.motor,1.,turn.cross,turn.side)
		else:
			music.mix(dt,turn.phase=="play",1.,turn.sound_mix if turn is Show else 1.)
	hud.present(dt,paused,_cursor)


func _finish() -> void:
	if not active() or _finishing:
		return
	_finishing=true
	if not turn.separate():
		_finishing=false
		return
	var summary:=book.receipt(turn.id)
	var callback:=_done
	stop()
	_last=summary.duplicate(true)
	if callback.is_valid():
		callback.call(summary)


func stop() -> void:
	if not book:
		return
	if turn is Casino and turn.phase=="play" and not _finishing:
		turn.separate()
	_generation+=1
	_finishing=true
	_done=Callable()
	if inputs:
		inputs.reset()
	if is_instance_valid(music):
		music.retire()
	if is_instance_valid(game):
		var previous:Camera3D=_previous.get("camera")
		if is_instance_valid(previous) and previous.is_inside_tree():
			previous.make_current()
		var sun:Node3D=_previous.get("sun")
		if is_instance_valid(sun):
			sun.visible=bool(_previous.get("day",true))
		if is_instance_valid(game.get("sound")):
			game.sound.hush()
			if _previous.get("audio",false):
				game.sound.ambience(true)
		game.mode="modal"
		game.panel=str(_previous.get("panel",""))
		game.hud.visible=bool(_previous.get("hud",true))
		game.reset_camera=true
		Input.mouse_mode=int(_previous.get("mouse",Input.MOUSE_MODE_VISIBLE))
	_detach(layer)
	_detach(arena)
	arena=null
	turn=null
	hud=null
	inputs=null
	layer=null
	music=null
	book=null
	_previous.clear()
	paused=false


func report() -> Dictionary:
	if not active():
		return _last.duplicate(true) if _last else {"active":false,"state":"idle"}
	var data:=turn.report()
	data.merge({"active":true,"state":"paused" if paused else turn.phase,"paused":paused,"title":book.title,
		"venue":book.venue,"place":book.place,"kind":book.kind,"host":book.host,"host_model":book.host_model,
		"actors":arena.people(),"touch":inputs.touch,"gamepad":inputs.pad,"music":music.selected,
		"sound":music.last,"notes":music.notes,"rooms":book.rooms.duplicate(),"balance":book.balance,
		"money":book.payout-book.spent,"spent":book.spent,"payout":book.payout,"rounds":book.rounds,
		"disturbance":book.disturbance.duplicate(true),"bar":book.bar.duplicate(true)},true)
	data.buttons={}
	for key:String in hud.buttons:
		var area:Rect2=hud.buttons[key]
		data.buttons[key]=[area.position.x,area.position.y,area.size.x,area.size.y]
	return data

