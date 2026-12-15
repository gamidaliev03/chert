extends RefCounted
## Isolated third-person chapter. Checkpoints belong to the current
## court case only. The host settles time and reputation after stop().
const Chapter:=preload("chapter.gd")
const Stage:=preload("stage.gd")
const Controls:=preload("controls.gd")
const Hud:=preload("hud.gd")
const Orchestra:=preload("score.gd")
const History:=preload("history.gd")
const SAVE:="zone_session"
var game
var chapter:Chapter
var arena:Stage
var layer:CanvasLayer
var hud:Hud
var score:Orchestra
var inputs:Controls
var _done:=Callable()
var _previous:Dictionary={}
var _last:Dictionary={}
var _story:Dictionary={}
var _persistent:=false
var _saves:=0


func _init(owner) -> void:
	game=owner


func active() -> bool:
	return chapter!=null and is_instance_valid(arena)


func _new_case(options:Dictionary) -> void:
	var rep=game.get("infamy")
	var data:=options.duplicate(true)
	var names:Dictionary=data.get("names",{}) if data.get("names",{}) is Dictionary else {}
	var friday=game.get("friday")
	if friday!=null and friday.get("population")!=null and friday.population.get("people") is Dictionary:
		for key:String in ["witnesses","crew"]:
			for id:Variant in data.get(key,[]):
				if id is String and friday.population.people.has(id):
					names[id]=str(friday.population.people[id].get("name",id))
	data.names=names
	_persistent=not data.get("reason","")=="practice" and rep!=null and rep.get("book") is Dictionary
	_story={}
	var file:=""
	if _persistent:
		_story=rep.book.get_or_add("story",{})
		file=str(_story.get("court",{}).get("current",{}).get("key",""))
		file=str(data.get("case_key",file))
		if not data.has("memories"):
			data.memories=History.for_yard(rep,names)
	chapter=Chapter.new(data,_story.get(SAVE),file)


func start(done:Callable,options:Dictionary={}) -> bool:
	if active() or not is_instance_valid(game) or not game.is_inside_tree():
		return false
	_last.clear()
	_saves=0
	_done=done
	_new_case(options)
	inputs=Controls.new()
	inputs.touch=bool(game.hud.touch)
	inputs.pad=not inputs.touch and not Input.get_connected_joypads().is_empty()
	var sun:Node3D=game.world.get("_sun") if is_instance_valid(game.get("world")) else null
	var audio=game.get("sound")
	_previous={"sun":sun,"day":sun.visible if sun else false,"camera":game.get_viewport().get_camera_3d(),
		"audio":bool(audio.get("greenlight")) if is_instance_valid(audio) else false,
		"panel":str(game.panel),"hud":game.hud.visible,"mouse":Input.mouse_mode}
	game.mode="zone"
	game.panel="zone"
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
	arena=Stage.new()
	game.add_child(arena)
	arena.build(chapter,bool(game.hud.reduced),game.screen_quality==0)
	layer=CanvasLayer.new()
	layer.name="PrisonChapter"
	layer.layer=118
	game.add_child(layer)
	hud=Hud.new()
	layer.add_child(hud)
	hud.build(arena,chapter,inputs)
	score=Orchestra.new()
	arena.add_child(score)
	score.setup(game)
	_dispatch()
	_present(.0)
	return true


func _checkpoint() -> void:
	if not _persistent or not active():
		return
	_story[SAVE]=chapter.snapshot()
	_saves+=1
	if game.has_method("_save"):
		game.call("_save")


func _dispatch() -> void:
	if not active():
		return
	var pending:=false
	for item:Dictionary in chapter.events:
		var value:String=item.value
		match item.event:
			"screen":
				inputs.reset()
			"save":
				pending=true
			"voice":
				score.voice(value,arena.cast.speaking(chapter,value))
			"hush":
				score.hush()
			"cue":
				score.cue(value)
				arena.effect(chapter,value)
				if value in ["smash","seal","point"] and game.has_method("_rumble") and not arena.reduced:
					game.call("_rumble",.116,.061)
			"toast":
				hud.toast(value)
			"paused":
				inputs.reset()
				score.hold(value=="on")
			"finish":
				_finish(value)
				return
	chapter.events.clear()
	if pending:
		_checkpoint()


func _present(dt:float) -> void:
	if not active():
		return
	var elapsed:=.0 if chapter.paused else dt
	if not chapter.paused:
		arena.update(chapter,elapsed)
	score.advance(chapter,elapsed)
	hud.present(elapsed,score.caption)


func input(event:InputEvent) -> bool:
	if not active():
		return false
	var code:=inputs.read(event,hud)
	if not code.is_empty():
		if code in ["up","down","left","right"]:
			hud.pointer=Vector2(-1.,-1.)
		chapter.command(code)
		_dispatch()
		if active():
			hud.present(.0,score.caption)
	return true


func step(delta:float) -> void:
	if not active() or delta<.0 or not is_finite(delta):
		return
	var dt:=minf(.184,delta)
	chapter.turn(inputs.turn(dt))
	chapter.step(dt,inputs.movement(),inputs.down("run"),inputs.down("accept"))
	_dispatch()
	_present(dt)


func focus_lost() -> void:
	if not active():
		return
	inputs.reset()
	chapter.pause(true)
	_dispatch()
	hud.present(.0,score.caption)


func _finish(outcome:String) -> void:
	if not active():
		return
	var summary:=chapter.book.result()
	summary.outcome=outcome
	summary.won=outcome=="won"
	summary.active=false
	summary.state=outcome
	if outcome=="left":
		_checkpoint()
	elif _persistent:
		# The callback releases the same case and performs the final save.
		# Erasing and writing now would expose a half-released case on disk.
		_story.erase(SAVE)
	var callback:=_done
	stop()
	_last=summary.duplicate(true)
	if callback.is_valid():
		callback.call(summary)


func stop() -> void:
	if not chapter:
		return
	_done=Callable()
	inputs.reset()
	if is_instance_valid(score):
		score.retire()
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
	for node in [layer,arena]:
		if is_instance_valid(node):
			node.hide()
			if node.get_parent():
				node.get_parent().remove_child(node)
			node.queue_free()
	layer=null
	hud=null
	arena=null
	score=null
	inputs=null
	chapter=null
	_previous.clear()
	_story={}
	_persistent=false


func report() -> Dictionary:
	if not active():
		return _last.duplicate(true) if not _last.is_empty() else {"active":false,"state":"idle"}
	var info:=chapter.report()
	info.saves=_saves
	info.actors=arena.cast.roster.size()+arena.cast.diners.size()+arena.cast.walkers.size()
	info.reactions=arena.cast.reactions
	info.touch=inputs.touch
	info.gamepad=inputs.pad
	info.voice=score.last
	info.memories=chapter.book.memories.keys()
	info.buttons={}
	for id:String in hud.buttons:
		var area:Rect2=hud.buttons[id]
		info.buttons[id]=[area.position.x,area.position.y,area.size.x,area.size.y]
	return info

