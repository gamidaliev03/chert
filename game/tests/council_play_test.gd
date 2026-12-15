extends SceneTree

# Synthetic city entry using the production HUD, models, audio and episode
# controller. This test never opens or writes an application save slot.
const Guide := preload("res://tests/council_test.gd")
const Episodes := preload("res://core/episodes.gd")
const Encounter := preload("res://core/council/council.gd")

class Mobility:
	extends RefCounted
	func drop(_player) -> void:
		pass

class TestBlock:
	extends Node3D
	var _sun := DirectionalLight3D.new()
	func _ready() -> void:
		add_child(_sun)


class Entrance:
	extends Node3D
	var world := TestBlock.new()
	var scooter := Mobility.new()
	var input_buffer := .0
	var driving := false
	var infamy := preload("res://sim/infamy.gd").new({})
	var friday = null
	var hud := preload("res://ui/hud.gd").new()
	var camera := Camera3D.new()
	var sound := preload("res://audio/sound.gd").new()
	var dialogue := preload("res://core/conversation_camera.gd").new()
	var player: Node
	var tactile: Control
	var mode := "play"
	var panel := ""
	var qa := false
	var reset_camera := false
	var qa_choices := []
	var results := []
	var snapshots := 0

	func _ready() -> void:
		add_child(world)
		add_child(camera)
		camera.position = Vector3(.5,3.,5.)
		camera.make_current()
		add_child(hud)
		add_child(sound)
		hud.notice.get_parent().hide()
		hud.marker.hide()

	func done(result: Dictionary) -> void:
		results.append(result)

	func _publish_qa() -> void:
		snapshots += 1


var checks := 0
var failures := 0
var host: Entrance
var bridge: Episodes
var play: Encounter

static func send_key(scene: Encounter, code: Key, pressed := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = pressed
	scene.input(ev)


static func tap(scene: Encounter, finger: int, at: Vector2, pressed := true) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = at
	ev.pressed = pressed
	scene.input(ev)


static func button(scene: Encounter, code: JoyButton, down := true) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = code
	ev.pressed = down
	scene.input(ev)

var inputs := {}
var method := "pad"


func _key(job: Encounter, key: Key, active: bool) -> void:
	if active!=inputs.get(key,false):
		send_key(job,key,active)
		inputs[key]=active


func _pad(job: Encounter, key: JoyButton, active: bool) -> void:
	if active!=inputs.get(key,false):
		button(job,key,active)
		inputs[key]=active


func _tap(job: Encounter, finger: int, p: Vector2, active: bool) -> void:
	if active!=inputs.get(finger,false):
		tap(job,finger,p,active)
		inputs[finger]=active


func _axis(job: Encounter, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis=axis
	ev.axis_value=value
	job.input(ev)


func send(job: Encounter, keys: Array) -> void:
	var motion: Vector2 = keys[0]
	var primary: bool = keys[1]
	var secondary: bool = keys[2]
	if method=="keys":
		_key(job,KEY_W,motion.y<-.213)
		_key(job,KEY_S,motion.y>.213)
		_key(job,KEY_A,motion.x<-.213)
		_key(job,KEY_D,motion.x>.213)
		_key(job,KEY_SPACE,primary)
		_key(job,KEY_SHIFT,secondary)
		return
	var axis := motion.normalized()*(motion.length()*.781+.15)
	if method=="touch":
		var control := job.keys
		var pressed := motion.length()>.05
		_tap(job,1,control.buttons.stick,pressed)
		if pressed:
			var ev := InputEventScreenDrag.new()
			ev.index=1
			ev.position=control.center+axis*65.*control.ui
			job.input(ev)
		_tap(job,2,control.buttons.main,primary)
		_tap(job,3,control.buttons.side,secondary)
	else:
		_axis(job,JOY_AXIS_LEFT_X,axis.x)
		_axis(job,JOY_AXIS_LEFT_Y,axis.y)
		_pad(job,JOY_BUTTON_A,primary)
		_pad(job,JOY_BUTTON_B,secondary)


func autopilot(job: Encounter, private_mode: bool) -> void:
	if job.run.state!="live":
		return
	var a := job.run.act
	var data := Guide.controls(job.run,private_mode)
	if job.run.key=="race" and a.age<.273:
		data[1] = false
	send(job,data)

func _initialize() -> void:
	series.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		push_error(label)
		failures += 1


func _fixture(rep, registry = null) -> void:
	host.infamy = rep
	host.friday = {"population":registry if registry!=null else Guide.Population.new(host.infamy.state)}
	host.mode = "play"
	host.hud.hud.show()
	host.hud.marker.show()
	host.world._sun.show()
	host.sound.ambience(true)
	host.qa = true


func _open(options := {}) -> bool:
	var began := bridge.open("council",host.done,options)
	_check(began,"Open council "+str(options))
	if not began:
		return false
	_check(play.active() and host.mode=="council" and bridge.active(),"Scene owns player focus")
	_check(root.get_camera_3d()==play.stage.camera and not host.world._sun.visible,"Episode camera and light")
	_check(not host.hud.hud.visible and not host.hud.marker.visible and not host.sound.greenlight,"Temporary street pause")
	_check(not bridge.open("council",host.done,options),"Only one city hall at once")
	_check(play.stage.actor._id=="hero" and play.stage.deputy!=null,"The two actual players are present")
	_check(not JSON.stringify(bridge.report()).is_empty(),"Queryable during a session")
	return true


func _reset_done(count: int) -> void:
	_check(not bridge.active() and not play.active(),"Controller released")
	_check(host.results.size()==count,"Callback exactly once")
	_check(root.get_camera_3d()==host.camera,"Restored camera")
	_check(host.reset_camera and host.world._sun.visible and host.hud.hud.visible and host.hud.marker.visible,"Restored scene and HUD")
	_check(host.sound.greenlight and host.sound.is_processing(),"Restored ambience")
	_check(host.mode=="modal","Callback has control")
	bridge.step(.023)
	_check(host.results.size()==count,"Idle frame cannot re-commit")


func _practice() -> void:
	var state := host.infamy.state.duplicate(true)
	_check(not bridge.open("council",host.done,{"key":"square"}),"Cannot skip four offices")
	if not _open({"key":"flash","practice":true}):
		return
	var before := host.results.size()
	for i in 6:
		bridge.step(.116)
	_check(not play.track.line_log.is_empty() and play.display.remaining>.0,"First speaker and subtitle")
	bridge.focus_lost()
	_check(not host.sound.is_processing() and (not host.sound.groups.Voice.playing or host.sound.groups.Voice.stream_paused),"Voice pauses with the actor")
	play.hold(false)
	send_key(play,KEY_SPACE)
	bridge.step(.12)
	_check(play.run.state=="live" and not play.run.act.started,"Skip tap cannot expose a friend")
	send_key(play,KEY_SPACE,false)
	send_key(play,KEY_A)
	bridge.step(.134)
	var clock := play.run.clock
	var place: Vector3 = play.stage.actor.position
	bridge.focus_lost()
	_check(play.keys.motion().is_zero_approx() and play.paused and play.track.paused,"Focus loss clears movement")
	_check(not host.sound.is_processing(),"Lip processing paused while outside the window")
	for i in 8:
		bridge.step(.2)
	_check(is_equal_approx(clock,play.run.clock) and play.stage.actor.position==place,"No movement while paused")
	button(play,JOY_BUTTON_START)
	button(play,JOY_BUTTON_START,false)
	_check(not play.paused and host.sound.is_processing(),"Gamepad start resumes")
	var keymap := play.keys
	keymap.layout(Vector2(633.,1197.))
	tap(play,3,keymap.buttons.stick,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = keymap.center+Vector2.RIGHT*91.
	bridge.input(drag)
	tap(play,5,keymap.buttons.main,true)
	tap(play,6,keymap.buttons.side,true)
	tap(play,6,keymap.buttons.side,false)
	_check(keymap.motion().x>.95 and keymap.primary() and not keymap.secondary(),"Independent movement and trigger fingers")
	tap(play,5,keymap.buttons.main,false)
	tap(play,3,keymap.buttons.stick,false)
	_check(keymap.motion().is_zero_approx() and not keymap.primary(),"No latched touch")
	tap(play,7,keymap.buttons.pause,true)
	tap(play,7,keymap.buttons.pause,false)
	_check(play.paused,"Touch pause")
	tap(play,8,keymap.option_rect(2,3).get_center(),true)
	_reset_done(before+1)
	_check(host.results.back().practice and host.results.back().outcome=="left","Practice exit flags")
	_check(host.infamy.state==state,"Practice left the city alone")
	if not _open({"key":"race","practice":true}):
		return
	bridge.stop()
	_reset_done(before+1)
	_check(host.infamy.state==state,"Programmatic stop is silent")


func _traffic() -> void:
	for offer: String in ["cash","tv"]:
		var rep := Guide.Rep.new({"minute":1111})
		var file := Guide.television(rep,offer)
		_fixture(rep,file.census)
		if not _open({"key":"square","practice":true}):
			return
		var scene = play.stage
		var police: StagePlayer = scene.face(file.id)
		_check(police!=null and scene.face(file.owner)!=null,"Real owner and officer both arrived")
		var item := "tv/2/71" if offer=="tv" else "cash"
		_check(police._prop_kind==item and police._prop.get_child_count()>0,"Officer brought "+item)
		var updates := bridge.report()
		_check(file.id in updates.data.stage.plaza and file.owner in updates.data.stage.plaza,"They count as separate protesters")
		for i in 160:
			bridge.step(1./12.)
		var words: Array = play.track.line_log
		_check("hall_tv" in words,"Owner can speak")
		_check(("hall_guardtv" if offer=="tv" else "hall_patrol") in words,"Specific patrol speech")
		var attendees := host.results.size()
		bridge.stop()
		_reset_done(attendees)
		await process_frame


const StagePlayer := preload("res://core/council/player.gd")


# Run each contact check against the rendered rig, after breathing, lean,
# animation and prop motion. The world origin of the episode is far from
# town and Godot uses single precision, so allow eight millimeters here.
func _separation(job: Encounter) -> float:
	var scene = job.stage
	var p: StagePlayer = scene.actor
	var goals := []
	match job.run.key:
		"chair":
			var seat = scene.pram
			for side in [-1.,1.]:
				goals.append(seat.body.to_global(seat.GRIP+Vector3.RIGHT*side*.227))
		"roofs":
			for stick: Node3D in scene.sticks:
				goals.append(stick.to_global(scene.GRIP))
		"flash":
			for side in [-1.,1.]:
				goals.append(scene.lens.to_global(scene.HANDLE*Vector3(side,1.,1.)))
		"shift":
			goals = [scene.button.to_global(scene.PRESS),scene.knob.to_global(scene.GRIP)]
		"race":
			var seat = scene.racers[0]
			var gap := .0
			for i in 2:
				var height: float = p._feet[i].global_position.y-seat.global_position.y
				gap = maxf(gap,p.Stride.ANKLE-height)
			if job.run.state=="ending" and job.run.phase>1.:
				var hand: Vector3 = scene.stamp.to_global(Vector3.UP*.412)
				gap = maxf(gap,hand.distance_to(p.palm()))
			return gap
		"square":
			var gap := .0
			var evidence = scene.props
			if evidence.arm.is_visible_in_tree():
				gap = evidence.arm.global_position.distance_to(p.palm())
			if evidence.mic.is_visible_in_tree():
				gap = evidence.mic.global_position.distance_to(p.palm())
			if scene.last_key.visible:
				var where: Vector3 = scene.last_key.global_position
				var to: StagePlayer = scene.town.mother
				var nearest := minf(where.distance_to(p.palm()),where.distance_to(to.palm(0)))
				gap = maxf(gap,nearest-.06)
			var audience: Array[Vector3] = []
			for row: Dictionary in scene.town.entries:
				var feet: Vector3 = row.person.position
				feet.y = .0
				var dais: Vector3 = scene.throne.position
				dais.y = .0
				if feet.distance_squared_to(dais)<1.49*1.49:
					return INF
				for other: Vector3 in audience:
					if feet.distance_squared_to(other)<.731*.731:
						return INF
				audience.append(feet)
				var signboard: Node3D = row.board
				if signboard==null or not signboard.visible:
					continue
				var contact := signboard.to_global(Vector3.FORWARD*.05)
				gap = maxf(gap,contact.distance_to(row.person.palm()))
			return gap
	var gap := .0
	for i in goals.size():
		if not p.palm(i).is_finite():
			return INF
		gap = maxf(gap,p.palm(i).distance_to(goals[i]))
	return gap


func _follow(private_route: bool, device: String, full: bool) -> void:
	method=device
	var route := Guide.Journal.STEPS if full else ["square"]
	var rep := Guide.district() if full else Guide.complete("square",private_route,false)
	_fixture(rep)
	for key: String in route:
		inputs.clear()
		host.hud.touch = method=="touch"
		var former := host.results.size()
		if not _open():
			return
		_check(play.run.key==key,"Live entry follows "+key)
		if device=="touch":
			play.keys.layout(Vector2(716.,1280.))
		var kept := play.stage
		var placed := false
		var acted := false
		var awaiting := true
		var wave := -1
		var effect := false
		var drift := .0
		for i in 2960:
			if not bridge.active():
				break
			var story := play.run
			if story.state=="down":
				push_error(method+" lost "+key+" "+JSON.stringify(story.act.snapshot()))
				failures += 1
				bridge.stop()
				break
			if story.state=="opening" and story.phase>.517:
				if method=="pad":
					button(play,JOY_BUTTON_A)
					button(play,JOY_BUTTON_A,false)
				elif method=="touch":
					tap(play,9,play.keys.size*.5)
					tap(play,9,play.keys.size*.5,false)
				else:
					send_key(play,KEY_ENTER)
					send_key(play,KEY_ENTER,false)
			autopilot(play,private_route)
			if play.active():
				bridge.step(1./27.)
			if not play.active():
				break
			acted = acted or story.act.started
			placed = placed or play.stage.actor.position.is_finite() and play.stage.actor.visible
			effect = effect or play.track.played>0
			drift = maxf(drift,_separation(play))
			if awaiting and acted:
				awaiting = false
				_check(play.keys.method==method,"Device was exercised "+method)
			if story.key=="square" and story.state=="live" and story.act.wave!=wave:
				wave=story.act.wave
				var council := play.report()
				_check(council.stage.plaza==story.plan.protesters,"Only personal protesters "+str(wave))
				_check(council.stage.citizens>=story.plan.public.size(),"All attendees appear on stage")
			if i%117==0:
				await process_frame
		_reset_done(former+1)
		if not host.results.size()>former:
			break
		var receipt: Dictionary = host.results.back()
		_check(receipt.key==key and receipt.won and receipt.changed and receipt.minutes>0,"Completed "+key)
		_check(acted and placed and effect,"Actual movement and effects in "+key)
		_check(drift<.008,"Hand and foot contacts in "+key+" (worst drift "+str(drift)+" m)")
		_check(kept.is_queued_for_deletion() and not kept.visible,"No duplicate stage survives settlement")
		if key=="square":
			_check(wave==3 and receipt.rounds==3,"Saw all four physical phases")
			_check(receipt.crowned==full,"Attendance and prior choices gate the title")
			_check(receipt.ending==("crown" if full else ("parade" if private_route else "returned")),"Appropriate ending")
		print("Council ",method," ",key," ",receipt.stars," stars, ",receipt.score," points ",receipt.ending)
		await process_frame


func series() -> void:
	host = Entrance.new()
	root.add_child(host)
	await process_frame
	bridge = Episodes.new(host)
	if not bridge.scenes.has("council"):
		bridge.scenes.council = Encounter.new(host)
	play = bridge.scenes.council
	_fixture(Guide.Rep.new({}))
	_practice()
	await process_frame
	await _traffic()
	await _follow(true,"keys",true)
	await _follow(false,"touch",false)
	await _follow(true,"pad",false)
	_check(host.snapshots>12,"Episode publishes QA snapshots")
	if bridge.active():
		bridge.stop()
	print("Council stage: ",checks," checks, ",failures," failures")
	host.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		await create_timer(.72).timeout
	quit(failures)

