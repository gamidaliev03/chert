extends RefCounted
## Entry point for Episodes. The six scenes share one control surface and a
## single settlement boundary. No timer, save or transfer runs in the stage.
const Journal := preload("res://sim/council/journal.gd")
const Session := preload("res://sim/council/session.gd")
const Tableau := preload("res://core/council/tableau.gd")
const Desk := preload("res://core/council/display.gd")
const Keys := preload("res://core/council/controls.gd")
const Band := preload("res://core/council/band.gd")
const SCENES := {
	"chair":preload("res://core/council/fair.gd"),
	"roofs":preload("res://core/council/housing.gd"),
	"flash":preload("res://core/council/studio.gd"),
	"race":preload("res://core/council/hall.gd"),
	"shift":preload("res://core/council/model.gd"),
	"square":preload("res://core/council/protest.gd")
}
var game
var run: Session
var stage: Tableau
var keys: Keys
var track: Band
var display: Desk
var paused := false
var last := {}
var _done := Callable()
var _sun: DirectionalLight3D
var _camera: Camera3D
var _before := {}
var _publish_in := .0
var _skip_lock := .0


func _init(owner) -> void:
	game = owner


static func status(rep) -> Dictionary:
	return Journal.status(rep)


func active() -> bool:
	return run!=null


func start(done: Callable, options: Dictionary = {}) -> void:
	if active():
		return
	var census = game.friday.population if game.friday!=null else null
	var plan := Journal.plan(game.infamy,options,census)
	if plan.is_empty():
		return
	_done = done
	_camera = game.get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		_camera = game.camera
	if is_instance_valid(game.world):
		_sun = game.world._sun
	_before = {"sun":_sun.visible if is_instance_valid(_sun) else false,
		"ambient":game.sound.greenlight,"hud":game.hud.hud.visible,"notice":game.hud.notice.get_parent().visible,
		"marker":game.hud.marker.visible}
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
	game.mode = "council"
	game.panel = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	paused = false
	_skip_lock = .0
	keys = Keys.new()
	if game.hud.touch:
		keys.method = "touch"
	elif not Input.get_connected_joypads().is_empty():
		keys.method = "pad"
	run = Session.new(plan)
	stage = SCENES[run.key].new()
	stage.position = Vector3(.0,.0,-26000.)
	game.add_child(stage)
	var attire: Dictionary = game.infamy.state if game.infamy!=null else {}
	stage.build(run,game.hud.reduced,game.hud.touch,attire)
	track = Band.new()
	stage.add_child(track)
	track.start_board(game.sound,run.key)
	display = Desk.new()
	game.hud.root.add_child(display)
	display.prepare(run,stage,keys)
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
	display = null
	keys = null
	track = null
	_camera = null
	_sun = null
	game.reset_camera = true
	game.mode = "modal"


func _finish() -> void:
	if not active():
		return
	var plan := run.plan
	var stats := run.result()
	var callback := _done
	stop()
	last = Journal.apply(game.infamy,plan,stats)
	if callback.is_valid():
		callback.call(last.duplicate(true))
	_publish()


func _leave() -> void:
	if not active():
		return
	run.leave()
	_finish()


func focus_lost() -> void:
	if active() and not paused:
		hold(true)


func hold(value: bool) -> void:
	if not active() or paused==value:
		return
	paused = value
	keys.reset()
	run.clear()
	display.paused = value
	display.index = 0
	track.hold(value)
	display.queue_redraw()
	_publish()


func _retry() -> void:
	hold(false)
	keys.reset()
	_skip_lock = .0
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
		if row==0:
			hold(false)
		elif row==1 and run.state!="ending":
			_retry()
		else:
			_leave()
	elif run.state=="down":
		if row==0:
			_retry()
		elif row==1:
			_leave()


func input(event: InputEvent) -> void:
	if not active():
		return
	var menu := display.menu()
	var code := keys.map(event,menu.size(),run.state in ["opening","ending"])
	if not keys.primary():
		_skip_lock = .0
	if code.is_empty():
		return
	if code in ["back","pause"]:
		hold(not paused)
		return
	if not menu.is_empty():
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
	if code in ["attack","act","guard","dash"]:
		var main := code in ["attack","act"]
		# The skip tap cannot drop a roof or take the first picture.
		if main and run.state=="opening":
			_skip_lock = .321
		run.press("main" if main else "side")
		_events()
		if run.done:
			_finish()


func _events() -> void:
	for cue: Dictionary in run.take_events():
		stage.react(run,cue)
		track.cue(cue)
		display.event(cue)
		match str(cue.kind):
			"phase":
				_publish_in = .0
				if cue.text=="live":
					display.quiet()
					track.hush()
			"voice":
				var words := track.say(cue.text,stage.face(cue.id))
				display.talk(cue.id,words)


func step(delta: float) -> void:
	if not active():
		return
	if not paused:
		var dt := clampf(delta,.0,.2)
		if run.state=="live":
			_skip_lock = maxf(.0,_skip_lock-dt)
		run.tick(dt,keys.motion(),keys.primary() and _skip_lock<=.0,keys.secondary())
		_events()
		if run.done:
			_finish()
			return
		stage.pose(run,dt)
		track.mix_board(dt,run)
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
	var a := run.act
	view.state = run.state
	view.merge({"key":run.key,"title":run.title,"chapter":run.plan.number,"age":run.phase,"seconds":run.seconds,
		"frames":run.clock,"tries":run.retry_count,"score":a.score,"stars":a.stars,"rounds":a.rounds,
		"good":a.good,"private":a.greedy,"errors":a.errors,"practice":run.plan.practice,
		"ready":run.plan.ready,"eligible":run.plan.ready,"people":run.plan.protesters,
		"easy":a.easy,"hard":a.hard,"data":a.snapshot(),"input":keys.report(),"stage":stage.summary(),
		"caption":display.line if display.remaining>.0 else "","speech":track.line_log.slice(-12),
		"effects":track.played,"music":track.music.playing,"ambient":track.bed.playing,
		"menu":display.menu(),"selected":display.index})
	return view

