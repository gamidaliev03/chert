extends SceneTree

const Encounter := preload("res://core/collectors/collectors.gd")

# Isolated entry with the production HUD, camera and voice system. It cannot
# reach a player slot, boot flow, quest, money, autosave or preferences.
class TestBlock:
	extends Node3D
	var _sun := DirectionalLight3D.new()
	func _ready() -> void:
		add_child(_sun)


class Entrance:
	extends Node3D
	var world := TestBlock.new()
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


static func send_key(dept: Encounter, code: Key, pressed := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = pressed
	dept.input(ev)


static func tap(dept: Encounter, finger: int, at: Vector2, pressed := true) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = at
	ev.pressed = pressed
	dept.input(ev)


static func button(dept: Encounter, code: JoyButton, down := true) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = code
	ev.pressed = down
	dept.input(ev)


var errors := 0


func expect(rule: bool, message: String) -> void:
	if not rule:
		push_error(message)
		errors += 1


func _initialize() -> void:
	test.call_deferred()


func test() -> void:
	var door := Entrance.new()
	root.add_child(door)
	await process_frame
	door.sound.ambience(true)
	var entry_sun := door.world._sun.visible
	door.qa = true
	var initial := door.get_child_count()
	var front := door.hud.root.get_child_count()
	var initial_camera := door.camera.global_transform
	var game := Encounter.new(door)
	game.start(door.done,{"reason":"lekha","amount":19800})
	game.start(door.done)
	expect(game.active() and door.mode=="collectors","The story hands control to a single game.")
	expect(door.sound.last_clip=="line_dept_lekha","The caller depends on the underlying debt.")
	expect(not door.hud.hud.visible and not door.world._sun.visible,"The ordinary street retires during combat.")
	expect(game.stage.camera==root.get_camera_3d() and not door.sound.greenlight,"The encounter has its own camera and sound.")
	expect(game.track.music.stream!=null and game.track.music.stream.loop,"Music is present and looped.")
	for clip in game.track.clips:
		expect(game.track.clips[clip]!=null,"No Foley for "+clip)
	for suffix in ["open","lekha","hello","team","ticket","cart","boss","charge","bounce","case","copy","turn","leave","loss"]:
		var id := "dept_"+str(suffix)
		expect(game.track.LINES.has(id) and ResourceLoader.exists("res://audio/clips/line_"+id+".ogg"),"Voice asset "+id)
	for i in 6:
		game.step(.1)
	send_key(game,KEY_SPACE)
	send_key(game,KEY_D)
	game.step(.08)
	expect(game.run.state=="fight" and game.keys.motion().x>.9,"Skip and movement respond to physical keys.")
	game.focus_lost()
	var before := JSON.stringify(game.report())
	for i in 10:
		game.step(.2)
	expect(before==JSON.stringify(game.report()),"Losing focus freezes both director and player.")
	expect(not game.keys.held("attack") and game.keys.motion()==Vector2.ZERO,"No latched attack or movement across focus loss.")
	expect(game.paused and game.track.paused and not door.sound.is_processing(),"Music, Foley and lips pause.")
	send_key(game,KEY_ESCAPE)
	expect(not game.paused and door.sound.is_processing(),"Resume restores the sound process.")
	send_key(game,KEY_SHIFT)
	game.step(.05)
	send_key(game,KEY_SHIFT,false)
	expect(game.run.dashes==1 and game.run.hero.move=="dash","Keyboard dash.")
	send_key(game,KEY_ESCAPE)
	send_key(game,KEY_DOWN)
	send_key(game,KEY_ENTER)
	expect(not game.paused and game.run.retries==1 and game.run.stage==1,"Choosing retry stays on the current block.")
	var pressure := 0.
	for i in range(413):
		game.step(.152)
		pressure += .152
		if game.display.menu().size()==2:
			break
	expect(game.display.menu().size()==2 and pressure>.7,"Concede appears after the fall, not on an accidental contact.")
	send_key(game,KEY_2)
	expect(not game.active() and door.results.size()==1 and door.results[0].outcome=="lost","Exactly one loss callback.")
	game.stop()
	expect(root.get_camera_3d()==door.camera and initial_camera==door.camera.global_transform and door.world._sun.visible==entry_sun,"Restore the camera and light after a loss.")
	expect(door.mode=="modal" and door.sound.greenlight and door.hud.hud.visible,"The calling game resumes in its modal.")
	await process_frame
	expect(door.get_child_count()==initial and door.hud.root.get_child_count()==front,"No lingering HUD, actors or music players.")
	door.sound.ambience(false)
	door.world._sun.hide()
	door.hud.touch = true
	game.start(door.done,{"reason":"practice","easy":true})
	expect(game.keys.method=="touch","Use the active device immediately.")
	for dims: Vector2 in [Vector2(1280.,720.),Vector2(1280.,2342.),Vector2(1760.,720.)]:
		game.keys.layout(dims)
		for key: String in game.keys.buttons:
			expect(Rect2(Vector2.ZERO,dims).has_point(game.keys.buttons[key]),"Touch target outside the canvas "+key)
	game.keys.layout(game.display.size)
	for i in 4:
		game.step(.12)
	tap(game,3,game.keys.buttons.attack)
	tap(game,4,game.keys.buttons.stick)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = game.keys.center+Vector2(74.,.0)*game.keys.ui
	game.input(drag)
	game.step(.11)
	expect(game.keys.held("attack") and game.keys.motion().x>.8,"Two fingers can walk and hold a series.")
	tap(game,5,game.keys.buttons.guard)
	game.step(.15)
	expect(game.run.hero.move=="guard","A third finger may guard without cancelling movement.")
	for index in [4,5]:
		tap(game,index,Vector2.ZERO,false)
	expect(game.keys.held("attack") and game.keys.motion()==Vector2.ZERO,"Lifting the stick does not release the arcade button.")
	tap(game,2,game.keys.buttons.pause)
	expect(game.paused and not game.keys.held("attack"),"Touch pause clears held sources.")
	tap(game,4,game.keys.option_rect(0,3).get_center())
	expect(not game.paused,"Touch menu resumes in place.")
	tap(game,0,game.keys.buttons.attack)
	var reached_voice := false
	var full := false
	var sparks := 0
	var swings := 0
	var steps := 0
	var near := false
	var seen := {}
	for i in 1800:
		if not game.active():
			break
		seen[game.run.state] = true
		var body := game.stage.cast[0]
		var from_point := game.run.hero.location()
		var palm := body.palm(0)
		game.step(1./20.)
		if not game.active():
			break
		if game.run.hero.location().distance_to(from_point)>.04:
			steps += 1
		if body.palm(0).distance_to(palm)>.031:
			swings += 1
		if game.run.state=="printing":
			full = full or game.stage.street.stamp.visible
			reached_voice = reached_voice or door.sound.last_clip=="line_dept_turn"
		if game.run.state=="carry":
			near = near or game.stage.to_global(game.stage.briefcase.position).distance_to(body.palm(1))<.02
		sparks = game.effects.emitted
	expect(not game.active() and door.results.size()==2 and door.results[1].won,"A complete touch route awards one result.")
	expect(full and reached_voice and seen.has("director") and seen.has("grab"),"The physical ending and voice reversal are present.")
	expect(near and sparks>440 and swings>120 and steps>110,"A carried case, joint motion and effects were rendered.")
	expect(not door.sound.greenlight and not door.world._sun.visible,"An initially dormant city remains dormant.")
	expect(door.snapshots>8,"Browser observations do not stall the encounter.")
	await process_frame
	door.hud.touch = false
	game.start(door.done)
	for i in 6:
		game.step(.11)
	button(game,JOY_BUTTON_X)
	game.step(.03)
	button(game,JOY_BUTTON_LEFT_SHOULDER)
	game.step(.14)
	expect(game.keys.method=="pad" and game.run.hero.move=="guard","Controller series and guard.")
	button(game,JOY_BUTTON_LEFT_SHOULDER,false)
	button(game,JOY_BUTTON_B)
	game.step(.08)
	expect(game.run.dashes==1,"Controller dash.")
	button(game,JOY_BUTTON_START)
	button(game,JOY_BUTTON_DPAD_UP)
	button(game,JOY_BUTTON_A)
	expect(not game.active() and door.results.size()==3 and door.results[2].outcome=="left","Controller can leave without replaying a reward.")
	await process_frame
	game.start(door.done)
	game.focus_lost()
	game.stop()
	expect(door.results.size()==3 and not game.active() and door.sound.is_processing(),"Stopping from pause emits no extra result.")
	await process_frame
	expect(door.get_child_count()==initial and door.hud.root.get_child_count()==front,"Clean re-entry over four starts.")
	door.queue_free()
	await create_timer(.39).timeout
	print("Collectors stage · ",errors," failures")
	quit(0 if errors==0 else 1)
