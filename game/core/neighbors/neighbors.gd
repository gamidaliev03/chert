extends RefCounted

## Entry point shared by campaign, ordinary street interaction and
## touch. Economy, time and the exit from the outer story are owned by
## the caller. On a normal exit we return one immutable visit summary.
const Facades := preload("res://world/neighbors/facades.gd")
const Hills := preload("res://core/neighbors/hills.gd")
const Directory := preload("res://world/neighbors/directory.gd")
const Stage := preload("res://world/neighbors/stage.gd")
const Run := preload("res://core/neighbors/run.gd")
const Household := preload("res://core/neighbors/household.gd")
const Keys := preload("res://core/neighbors/keys.gd")
const Overlay := preload("res://core/neighbors/overlay.gd")
const Track := preload("res://core/neighbors/track.gd")
const Plan := preload("res://core/neighbors/plan.gd")

var game
var book := Directory.new()
var run: Run
var keys: Keys
var stage: Stage
var display: Overlay
var track: Track
var walk: Hills
var facades: Facades
var paused := false
var last := {}
var _camera: Camera3D
var _sun: DirectionalLight3D
var _done := Callable()
var _before := {}
var _publish_in := .0
var _street_wait := .0
var _options := {}
var _gate := {}
var _approach := .0


func _init(owner) -> void:
	game = owner


func _land():
	if game.friday==null:
		return null
	var current = game.friday.region
	if is_instance_valid(current) and is_instance_valid(current.regions):
		return current.regions
	return game.friday.landscape


func _minute() -> int:
	if game.friday.active:
		return int(game.friday.absolute_minute)
	return maxi(0,1440*(int(game.dinner.state.get("day",1))-1)+int(game.minutes))


func nearest(at: Vector3) -> Dictionary:
	if active() or game.friday==null or not at.is_finite():
		return {}
	var land = _land()
	if not book.ensure(land):
		return {}
	var near := book.nearest(at,land.get_world_3d())
	return near.duplicate() if not near.is_empty() else {}


func profile(id: String) -> Dictionary:
	if game.friday!=null and game.friday.population!=null and game.friday.population.people.has(id):
		return game.friday.population.current_profile(id)
	var data: Variant = game.infamy.book.story.get("neighbors",{})
	if data is Dictionary and data.get("cast") is Dictionary and data.cast.get(id) is Dictionary:
		return data.cast[id].duplicate()
	return {}


func street(dt: float) -> void:
	if active() or not is_instance_valid(game.player):
		return
	_street_wait -= dt
	if _street_wait>.0 or game.friday==null:
		return
	_street_wait = .167
	var land = _land()
	if not book.ensure(land):
		if is_instance_valid(facades):
			facades.hide()
		return
	if not is_instance_valid(facades) or facades.get_parent()!=land:
		if is_instance_valid(facades):
			facades.hide()
			facades.queue_free()
		facades = Facades.new()
		facades.name = "WindowLights"
		land.add_child(facades)
	facades.show()
	facades.street(land,book,game.player.global_position,_minute(),game.friday.street_people)


func active() -> bool:
	return run!=null or walk!=null


func start(done: Callable,context: Dictionary = {}) -> void:
	if active():
		return
	var data := context.duplicate()
	if data.is_empty():
		data = nearest(game.player.global_position)
	if data.is_empty() or not data.has("id"):
		return
	if book.ensure(_land()) and book.houses.has(data.id):
		data.merge(book.houses[data.id])
	if int(data.get("floors",0))<=0 and data.id!="hill_gate":
		return
	_done = done
	_camera = game.get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		_camera = game.camera
	if is_instance_valid(game.world):
		_sun = game.world._sun
	_before = {"sun":_sun.visible if is_instance_valid(_sun) else false,
		"ambient":game.sound.greenlight,"hud":game.hud.hud.visible,
		"notice":game.hud.notice.get_parent().visible,"marker":game.hud.marker.visible,
		"hero":game.player.visible if is_instance_valid(game.player) else false}
	if is_instance_valid(_sun):
		_sun.hide()
	game.sound.hush()
	game.sound.ambience(false)
	game.dialogue.stop(game)
	if is_instance_valid(game.player):
		game.player.stop()
		game.player.hide()
	game.hud.clear_overlay()
	game.hud.hud.hide()
	game.hud.notice.get_parent().hide()
	game.hud.marker.hide()
	if game.hud.touch and is_instance_valid(game.tactile):
		game.tactile._clear()
	game.qa_choices.clear()
	game.mode = "tenement"
	game.panel = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	paused = false
	_options = {"pick":bool(data.get("pick",false)),"busy_hands":bool(data.get("busy_hands",false)),
		"reserved":data.get("reserved",[])}
	keys = Keys.new()
	if game.hud.touch:
		keys.method = "touch"
	elif not Input.get_connected_joypads().is_empty():
		keys.method = "pad"
	_approach = .0
	if data.id=="hill_gate":
		_promenade()
	else:
		_open(data)
	_publish()


func _promenade() -> void:
	walk = Hills.new()
	var field := Hills.Field.new()
	field.name = "MarketHeights"
	field.position = Vector3(.0,1360.,.0)
	game.add_child(field)
	field.prepare(_minute())
	game.hud.root.add_child(walk)
	walk.link(field,keys,book,_gate)
	display = walk
	track = Track.new()
	field.add_child(track)
	track.start(game.sound,Hills.Hours.night(_minute())>.57)


func _to_door() -> void:
	if walk.field.chosen.is_empty():
		return
	var data := walk.field.chosen.duplicate()
	data.merge(_options,true)
	_approach = walk.field.elapsed
	_release()
	keys.reset()
	keys.primary_rect = Rect2()
	keys.second_rect = Rect2()
	_open(data)
	_publish()


func _open(data: Dictionary) -> void:
	var population = game.friday.population
	if population==null and is_instance_valid(_land()):
		population = _land()._population
	var family := Household.new(data,game.infamy,population,game.friday.street_people,_minute()+mini(45,int(_approach/4.)))
	run = Run.new(family)
	stage = Stage.new()
	stage.name = "Neighbors"
	# Vertical separation keeps joint transforms in a high-precision range
	# while the walking scenery and its simulation remain undisturbed.
	stage.position = Vector3(.0,1360.,.0)
	game.add_child(stage)
	stage.build(run,game.hud.reduced,game.hud.touch)
	track = Track.new()
	stage.add_child(track)
	track.start(game.sound,run.darkness>.57)
	display = Overlay.new()
	game.hud.root.add_child(display)
	display.prepare(run,stage,keys)
	_events()


func _release() -> void:
	if is_instance_valid(walk):
		walk.remember()
		walk.field.hide()
		walk.field.queue_free()
		walk = null
	if is_instance_valid(track):
		track.stop()
	if is_instance_valid(display):
		display.hide()
		display.queue_free()
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
	run = null
	stage = null
	display = null
	track = null


func stop() -> void:
	if not active():
		return
	_done = Callable()
	paused = false
	_release()
	if is_instance_valid(_camera):
		_camera.make_current()
	if is_instance_valid(_sun):
		_sun.visible = _before.sun
	if is_instance_valid(game.player):
		game.player.visible = _before.hero
	game.sound.ambience(_before.ambient)
	game.hud.hud.visible = _before.hud
	game.hud.notice.get_parent().visible = _before.notice
	game.hud.marker.visible = _before.marker
	keys.reset()
	keys = null
	_camera = null
	_sun = null
	game.reset_camera = true
	game.mode = "modal"


func _finish() -> void:
	if not active():
		return
	if walk:
		last = {"id":"hill_gate","home_id":"","settlement":"brod","address":"Рынок",
			"outcome":"left","won":false,"score":0,"stars":0,"floors":0,"knocks":0,
			"completed":0,"earned":0,"spent":0,"seconds":walk.field.elapsed,
			"minutes":walk.field.minutes(),"claims":[],"repairs":[],"repayments":[],"favors":[],
			"loot":{},"caught":false,"tv_event":{},"noise":.0,"disturbance":0}
	else:
		last = run.result()
		last.seconds += _approach
		last.minutes += mini(45,int(_approach/4.))
	var callback := _done
	stop()
	if callback.is_valid():
		callback.call(last.duplicate(true))
	_publish()


func focus_lost() -> void:
	if active() and not paused:
		hold(true)


func hold(value: bool) -> void:
	if not active() or paused==value:
		return
	paused = value
	keys.reset()
	if walk:
		walk.field.to_door = {}
	else:
		run.release()
		run.route.clear()
		run.auto_action = {}
	display.paused = value
	display.index = 0
	display.queue_redraw()
	track.hold(value)
	_publish()


func _menu(action: String) -> void:
	match action:
		"up","down","left","right":
			display.index = 1-display.index
			display.queue_redraw()
		"act","row0","row1":
			var row := display.index if action=="act" else int(action.right(1))
			if row==0:
				hold(false)
			elif row==1:
				_finish()


func input(event: InputEvent) -> void:
	if not active():
		return
	var code := keys.map(event,display.menu().size())
	if code.is_empty():
		if run and not keys.held("alt"):
			run.release()
		return
	if code=="pause":
		hold(not paused)
		return
	if paused:
		_menu(code)
		return
	if walk:
		walk.handle(code,event)
		_to_door()
		return
	match code:
		"act":
			run.press()
		"guide":
			display.guide = 3.61
		"point":
			var selected := display.target_at(keys.point)
			if not selected.is_empty():
				run.route_to(selected)
			elif run.state=="favor":
				run.press()
			elif event is InputEventScreenTouch:
				keys.drag_start("t"+str(event.index))
			elif keys.method=="touch":
				keys.drag_start("m1")
			else:
				run.press()
	_events()
	if run.done:
		_finish()


func _events() -> void:
	for ev: Dictionary in run.drain():
		stage.react(run,ev)
		display.event(ev)
		track.react(ev)
		if ev.kind=="voice":
			var line := track.say(ev.line,stage.cast.get(int(ev.flat)))
			display.talk(ev.line,ev.flat,line)


func step(delta: float) -> void:
	if not active():
		return
	if not paused:
		var dt := clampf(delta,.0,.20)
		if walk:
			if walk.field.simulate(dt,keys.motion(),keys.held("fast")):
				track.react({"kind":"foot","heavy":false,"stairs":false})
			track.step(dt,null)
			display.queue_redraw()
			_to_door()
		else:
			_inside(dt)
	_publish_in -= delta
	if _publish_in<=.0:
		_publish()


func _inside(dt:float) -> void:
	run.tick(dt,keys.motion(),keys.held("fast"),keys.held("alt"))
	stage.pose(run,dt)
	_events()
	if run.done:
		_finish()
		return
	track.step(dt,run)
	display.step(dt)


func _publish() -> void:
	_publish_in = .157
	if is_instance_valid(game) and game.qa:
		game._publish_qa()


func report() -> Dictionary:
	var view := {"active":active(),"paused":paused,"last":last,"state":""}
	if not active():
		return view
	if walk:
		var hill := walk.field
		var near := hill.toward()
		view.merge({"state":"hill","id":"hill_gate","course":hill.road.id,
			"meters":hill.spot.y,"width":hill.spot.x,"seconds":hill.elapsed,
			"address":near.address,"target":near.id,"doors":hill.entries.size(),
			"controls":keys.report(),"menu":display.menu().size(),"option":display.index},true)
		return view
	var actors := []
	for i: int in stage.cast:
		var body = stage.cast[i]
		if body.visible:
			actors.append({"id":body.owner_id,"flat":i+1,
				"position":[body.position.x,body.position.y,body.position.z]})
	var targets := []
	for entry: Dictionary in display.targets:
		targets.append({"kind":entry.spot.kind,"flat":entry.spot.flat+1,
			"at":[roundi(entry.at.x),roundi(entry.at.y)]})
	var status := []
	for i in run.home.door_set.size():
		var face: Dictionary = run.home.data(i)
		status.append({"flat":i+1,"id":face.id,"name":face.name,"away":face.away,
			"task":face.task,"opened":bool(run.opened[i]),"visits":run.home.visits(i),
			"debt":run.home.debt(i),"rapport":run.home.rapport(i),"noise":run.home.noise(i)})
	view.state = run.state
	view.merge({"id":run.place.id,"address":run.place.address,"floor":run.level+1,
		"floors":run.floors,"room":run.room()+1,"residents":status,"actors":actors,
		"seconds":run.elapsed,"minutes":run.shared_minutes,"knocks":run.knock_num,
		"position":[run.position.x,run.position.y,run.position.z],"flight":run.flight,
		"favor":run.favor.report() if run.favor else {},"completed":run.passed,
		"score":run.points,"cargo":run.carrying(),"cash":run.home.available(),
		"target":run.primary().get("kind",""),"alt":run.secondary().get("kind",""),
		"earned":run.home.earned,"spent":run.home.spent,"noise":run.noise,
		"caught":run.caught,"seen":run.saw,"pick":run.pick,"busy_hands":run.busy_hands,
		"goal":run.cargo.goal+1 if run.cargo else 0,"targets":targets,"hold":run.hold,
		"controls":keys.report(),"sounds":track.played,"speech":track.speech,
		"line":display.line_id,"menu":display.menu().size(),"option":display.index})
	return view

