extends RefCounted

# A self-contained encounter. The calling story is the sole owner of money,
# debt, relationships and saves. We deliver one result only after releasing
# the temporary camera, scene, controls, music and speech.
const Run := preload("res://core/collectors/run.gd")
const Stage := preload("res://core/collectors/stage.gd")
const Desk := preload("res://core/collectors/desk.gd")
const Keys := preload("res://core/collectors/desk_keys.gd")
const Track := preload("res://core/collectors/track.gd")
const Effects := preload("res://core/collectors/slips.gd")
var game
var run: Run
var stage: Stage
var display: Desk
var keys: Keys
var track: Track
var effects: Effects
var paused := false
var last := {}
var _done := Callable()
var _camera: Camera3D
var _sun: DirectionalLight3D
var _before := {}
var _publish_in := .0


func _init(owner) -> void:
	game = owner


func active() -> bool:
	return run!=null


func start(done: Callable, context: Dictionary = {}) -> void:
	if active():
		return
	_done = done
	_camera = game.get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		_camera = game.camera
	if is_instance_valid(game.world):
		_sun = game.world._sun
	_before = {
		"sun":_sun.visible if is_instance_valid(_sun) else false,
		"ambient":game.sound.greenlight,
		"hud":game.hud.hud.visible,
		"notice":game.hud.notice.get_parent().visible,
		"marker":game.hud.marker.visible
	}
	if is_instance_valid(_sun):
		_sun.hide()
	game.sound.hush()
	game.sound.ambience(false)
	game.dialogue.stop(game)
	if is_instance_valid(game.player):
		game.player.stop()
	game.hud.clear_overlay()
	game.hud.hud.hide()
	game.hud.notice.get_parent().hide()
	game.hud.marker.hide()
	if game.hud.touch and is_instance_valid(game.tactile):
		game.tactile._clear()
	game.qa_choices.clear()
	game.mode = "collectors"
	game.panel = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	paused = false
	run = Run.new(context)
	keys = Keys.new()
	if game.hud.touch:
		keys.method = "touch"
	elif not Input.get_connected_joypads().is_empty():
		keys.method = "pad"
	stage = Stage.new()
	stage.position = Vector3(.0,.0,-22000.)
	game.add_child(stage)
	stage.build(run,game.hud.reduced,maxi(0,int(context.get("amount",0))),not game.hud.touch)
	effects = Effects.new(stage)
	track = Track.new()
	stage.add_child(track)
	track.start(game.sound)
	display = Desk.new()
	game.hud.root.add_child(display)
	display.prepare(run,stage,keys,context)
	_events()
	_publish()


func stop() -> void:
	if not active():
		return
	_done = Callable()
	paused = false
	track.stop()
	if is_instance_valid(_camera):
		_camera.make_current()
	if is_instance_valid(_sun):
		_sun.visible = _before.sun
	game.sound.ambience(_before.ambient)
	game.hud.hud.visible = _before.hud
	game.hud.notice.get_parent().visible = _before.notice
	game.hud.marker.visible = _before.marker
	display.hide()
	display.queue_free()
	stage.hide()
	stage.queue_free()
	keys.reset()
	stage = null
	run = null
	effects = null
	display = null
	keys = null
	track = null
	_camera = null
	_sun = null
	game.reset_camera = true
	game.mode = "modal"


func _finish(outcome: String) -> void:
	if not active():
		return
	last = run.result(outcome)
	var callback := _done
	stop()
	if callback.is_valid():
		callback.call(last.duplicate())
	_publish()


func focus_lost() -> void:
	if active() and not paused:
		hold(true)


func hold(value: bool) -> void:
	if not active() or paused==value:
		return
	paused = value
	keys.reset()
	run.clear_input()
	display.paused = value
	display.index = 0
	track.hold(value)
	display.queue_redraw()
	_publish()


func _retry() -> void:
	if not active():
		return
	hold(false)
	keys.reset()
	run.retry()
	display.index = 0
	track.hush()
	display.quiet()
	_events()
	stage.pose(run,.0)
	display.queue_redraw()
	_publish()


func _option(row: int) -> void:
	if paused:
		match row:
			0:
				hold(false)
			1:
				_retry()
			2:
				_finish("left")
	elif run.state=="down":
		if row==0:
			_retry()
		elif row==1:
			_finish("lost")


func input(event: InputEvent) -> void:
	if not active():
		return
	var menu := display.menu()
	var code := keys.map(event,menu.size(),run.state in Desk.DRAMA)
	if code.is_empty():
		return
	if code in ["back","pause"]:
		hold(not paused)
		return
	if menu.size()>0:
		match code:
			"left","up","right","down":
				display.index = posmod(display.index+(-1 if code in ["left","up"] else 1),menu.size())
				display.queue_redraw()
			"attack","act":
				_option(display.index)
			"row0","row1","row2":
				var row := code.right(1).to_int()
				if row<menu.size():
					_option(row)
			"dash":
				if paused and keys.method=="pad":
					hold(false)
		return
	run.press(code)
	_events()
	if not run.active:
		_finish("won")


func _events() -> void:
	for ev in run.drain():
		stage.react(run,ev)
		effects.trigger(ev)
		display.event(ev)
		track.react(ev)
		match str(ev.kind):
			"phase":
				_publish_in = .0
				if ev.state=="fight" and display.line_id in ["lekha","open","hello","boss"]:
					display.quiet()
					track.hush()
			"voice":
				var words := track.say(ev.line,stage.face(ev.actor,run))
				display.talk(ev.line,ev.actor,words)


func step(delta: float) -> void:
	if not active():
		return
	if not paused:
		var dt := clampf(delta,.0,.2)
		run.tick(dt,keys.motion(),keys.held("attack"),keys.held("guard"),keys.held("act"))
		_events()
		if not run.active:
			_finish("won")
			return
		if run.state=="down" and run.age>=2.43 and keys.held("attack"):
			# Endless holds may recover on the current block, never concede.
			run.retry()
			display.index = 0
			_events()
		stage.pose(run,dt)
		effects.step(run,dt)
		track.step(dt,run.state)
		display.step(dt)
	_publish_in -= delta
	if _publish_in<=.0:
		_publish()


func _publish() -> void:
	_publish_in = .12
	if is_instance_valid(game) and game.qa:
		game._publish_qa()


func report() -> Dictionary:
	var view := {"active":active(),"state":"","paused":paused,"last":last}
	if not active():
		return view
	var cast := []
	for actor in run.people:
		cast.append(actor.print_state())
	var goal := run.target()
	view.state = run.state
	view.merge({"stage":run.stage,"age":snappedf(run.age,.01),"seconds":snappedf(run.elapsed,.01),
		"hero":run.hero.print_state(),"boss":run.boss.print_state() if run.boss else {},
		"actors":cast,"case":[run.case_p.x,run.case_p.y],"target":[goal.x,goal.y],
		"holding":run.grip,"briefcase":run.briefcase,"drops":run.drops,"receipts":run.count(),
		"score":run.total_score(),"combo":run.combo,"max_combo":run.longest,
		"hits":run.hits,"blocks":run.blocks,"dashes":run.dashes,"dodges":run.dodges,
		"retries":run.retries,"easy":run.easy,"hard":run.hard,"line":display.line_id,
		"option":display.index,"menu":display.menu().size(),"controls":keys.report(),
		"fx":effects.emitted,"sounds":track.played,"music":track.music.playing,
		"distance":snappedf(run.hero.p.distance_to(goal),.01)})
	return view
