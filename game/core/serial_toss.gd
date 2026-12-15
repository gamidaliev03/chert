extends Node3D

const Toss := preload("res://sim/serial_toss.gd")
const Quay := preload("res://core/serial_quay.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Reach := preload("res://core/interaction_reach.gd")
const KEY := "serial/quay"
const NAME := "Круговая порука"

var world
var game
var play
var run: Toss
var eye: Camera3D
var scoreboard: CanvasLayer
var hud: Coach
var goals: Array[Node3D] = []
var hoop: MeshInstance3D
var droplets: Array[Node3D] = []
var splash := Vector3.ZERO
var yaw := 0.
var start_at := Vector3.ZERO
var glow: ShaderMaterial
var night := false
var _built := false
var _old_aim := .0
var _release_at := Vector3.ZERO
var _handle: Node3D


class Coach extends Control:
	const FONT := preload("res://ui/fonts/GolosText.ttf")
	const PAPER := Color("#ffefc7")
	const INK := Color("#0c262cf1")
	const ORANGE := Color("#ff6844")
	const GOLD := Color("#ffb740")
	const MINT := Color("#9ce7d0")
	var session
	var rules: Toss
	var accent := [MINT, ORANGE, GOLD]

	func _draw() -> void:
		if rules.stage.is_empty():
			return
		var unit := clampf(minf(size.x / 1160., size.y / 664.), .64, 1.30)
		var c := size / unit
		draw_set_transform(Vector2.ZERO, 0., Vector2.ONE*unit)
		for i in 3:
			var at := _project(rules.buoy(i, rules.clock) + Vector3.UP*1.56) / unit
			draw_circle(at, 19., INK, true, -1., true)
			draw_arc(at, 17., 0., TAU, 32, accent[i], 2., true)
			_label(str(i+1), at + Vector2(-12., 6.6), 18, PAPER, 24.)
		if rules.stage == "aim":
			var best := -1
			var endpoint := rules.guide_point(1.)
			for i in 3:
				var target := rules.buoy(i, rules.clock + rules.guide_time())
				var distance := Vector2(target.x - endpoint.x, target.z - endpoint.z).length()
				if distance < Toss.OPEN:
					best = i
					break
			var tint := MINT if best >= 0 else PAPER
			for i in range(2, 26):
				var u := float(i) / 26.
				var dot := _project(rules.guide_point(u)) / unit
				draw_circle(dot, 2.25, INK)
				draw_circle(dot, 1.58, tint)
			var aim := _project(endpoint) / unit
			draw_arc(aim, 10.5, 0., TAU, 32, INK, 5., true)
			draw_arc(aim, 10.5, 0., TAU, 32, tint, 2.4, true)
			draw_circle(aim, 2.6, tint)
		var left := Rect2(24, 23, 266, 74)
		draw_rect(left, INK)
		draw_rect(Rect2(24, 23, 5, 74), ORANGE)
		_label("КРУГОВАЯ ПОРУКА", Vector2(45, 51), 19, PAPER)
		_label("Бросок %d из 3" % mini(3, rules.shots.size() + (1 if rules.stage in ["aim", "flight"] else 0)), Vector2(45, 79), 17, MINT)
		for j in 3:
			var point := Vector2(202. + 26.*j, 73.)
			var ink := PAPER
			if rules.shots.size() > j:
				var k := int(rules.shots[j])
				ink = Color("#627174") if k < 0 else accent[k]
			draw_arc(point, 7., 0., TAU, 24, ink, 4., true)
		draw_rect(Rect2(c.x - 230., 23., 206., 74.), INK)
		_label("ОЧКИ   %02d" % rules.score, Vector2(c.x-214., 51.), 20, GOLD)
		_label("РЕКОРД   %02d" % rules.book.best, Vector2(c.x-214., 79.), 16, PAPER)
		var center := c.x * .5
		var width := minf(700., c.x-34.)
		var line_at := Vector2(center - width*.5, c.y-82.)
		draw_rect(Rect2(center-width*.5,c.y-123.,width,103.), INK)
		var instruction := "A / D или мышь  ·  цель         Пробел  ·  сила         Esc  ·  уйти"
		var text := "Удерживай пробел или кнопку мыши и отпусти для броска"
		var shade := PAPER
		if rules.stage == "flight":
			text = "Летит!"
			shade = GOLD
		elif rules.stage in ["hit", "splash"]:
			text = rules.line
			shade = MINT if rules.hit >= 0 else GOLD
		elif rules.pulling:
			text = "Отпускай, когда прицел станет зелёным"
			shade = MINT
		_label(text, line_at + Vector2(0,-12.), 18, shade, width)
		var bar := Rect2(center - width*.42, c.y-80., width*.84, 14.)
		draw_rect(bar, Color("#36525a"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x*rules.force,14.)), ORANGE)
		for i in 3:
			var u: float = [.281,.565,.864][i]
			draw_rect(Rect2(bar.position.x + u*bar.size.x-2.,bar.position.y-2.,4.,18.), accent[i])
		_label(instruction, Vector2(line_at.x, c.y-38.), 15, PAPER, width)

	func _project(local: Vector3) -> Vector2:
		return session.eye.unproject_position(session.to_global(local))

	func _label(text: String, at: Vector2, px: int, ink: Color, width := -1.) -> void:
		draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER if width>0. else HORIZONTAL_ALIGNMENT_LEFT, width, px, ink)


func setup(region, serial) -> void:
	world = region
	play = serial
	game = region.game
	name = "LiferingGame"
	run = Toss.new(serial.rules.ledger)
	world.regions.add_child(self)
	position = Quay.ORIGIN
	set_process_input(false)
	set_process(false)
	set_physics_process(false)
	visible = false


func _build() -> void:
	if _built:
		return
	_built = true
	glow = Finishes.frontage()
	hoop = MeshInstance3D.new()
	eye = Camera3D.new()
	scoreboard = CanvasLayer.new()
	hud = Coach.new()
	hoop.mesh = Quay.ring_mesh()
	Quay.rack(self, glow, hoop.mesh)
	add_child(hoop)
	hoop.hide()
	droplets = Quay.splash_mesh(self)
	for i in 3:
		var body := Quay.target(self, i, glow)
		body.position = run.buoy(i, 0.)
		goals.append(body)
	add_child(eye)
	eye.current = false
	eye.fov = 54.
	eye.position = Vector3(0., 2.55, -1.95)
	eye.look_at(to_global(Vector3(0., .9, 6.85)))
	add_child(scoreboard)
	scoreboard.layer = 32
	scoreboard.add_child(hud)
	hud.session = self
	hud.rules = run
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scoreboard.hide()


func update() -> void:
	var near: bool = world.friday.room == "" and game.player.global_position.distance_squared_to(Quay.ORIGIN) < 86.*86.
	if near:
		_build()
		var now_night: bool = game.minutes < 365 or game.minutes > 1200
		if now_night != night:
			night = now_night
			glow.set_shader_parameter("night", 1. if night else 0.)
	if visible != near:
		visible = near


func nearby(at: Vector3) -> bool:
	if at.distance_squared_to(Quay.ORIGIN) > 2.85 * 2.85:
		return false
	return at.z < Quay.ORIGIN.z + .4 and Reach.clear(game.get_world_3d(), at, Quay.ORIGIN)


func prompt() -> String:
	return "E   ·   Круговая порука   ·   рекорд %d" % run.book.best


func panel() -> void:
	_build()
	play.speaker = ""
	var text := "На буйках фамилии трёх поручителей. Михалыч обещает вытащить, если попадёшь. Пока обещал, все трое научились плавать."
	text += "\n\nТри броска. Ближний буёк даёт одно очко, дальний — три. За все три разных получишь ещё два."
	if not run.book.paid:
		text += "\nПервый результат от пяти очков — приз 750 ₽."
	else:
		text += "\nПриз уже у тебя. Рекорд на причале — %d." % int(run.book.best)
	game._open("serial_throw", "ЮЖНАЯ НАБЕРЕЖНАЯ   /   АТТРАКЦИОН", NAME, text, [
		["Взять спасательный круг", start],
		["Отойти от воды", game._close],
	])


func start() -> void:
	if not run.stage.is_empty() or not nearby(game.player.global_position):
		return
	_build()
	run.start()
	yaw = game.player.visual.rotation.y
	_old_aim = 0.
	_handle = game.player.visual.find_child("HeldProp", true, false)
	start_at = game.player.global_position
	game._close()
	game.mode = "serial_toss"
	game.player.stop()
	game.player.global_position = Quay.ORIGIN + Vector3.UP*.018
	game.player.visual.call("hold", "")
	game.hud.hud.hide()
	visible = true
	hoop.show()
	scoreboard.show()
	eye.make_current()
	set_process_input(true)
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh(0.)


func _input(event: InputEvent) -> void:
	if game.mode != "serial_toss":
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_end(false)
		return
	if event is InputEventMouseMotion and run.stage == "aim":
		var width := get_viewport().get_visible_rect().size.x
		var theta: float = (event.position.x / maxf(width,1.) - .5) * 1.47
		run.yaw = clampf(theta, -Toss.LIMIT, Toss.LIMIT)
		get_viewport().set_input_as_handled()
		return
	var mouse: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("jump") or event.is_action_pressed("act") or (mouse and event.pressed):
		get_viewport().set_input_as_handled()
		if run.pull():
			game.sound.effect("brod_choose")
	elif event.is_action_released("jump") or event.is_action_released("act") or (mouse and not event.pressed):
		get_viewport().set_input_as_handled()
		if run.release():
			_release_at = hoop.position
			game.player.visual.call("gesture","give")
			game.sound.effect("brod_swoop")


func _process(delta: float) -> void:
	if game.mode != "serial_toss":
		return
	var before := run.stage
	var brushed := run.touched
	if before == "aim":
		run.yaw = clampf(run.yaw + Input.get_axis("move_left","move_right") * minf(.07, delta) * .53, -Toss.LIMIT, Toss.LIMIT)
	run.tick(delta)
	if run.touched != brushed and run.touched >= 0:
		game.sound.effect("brod_bonk")
	if before != run.stage:
		match run.stage:
			"splash":
				game.sound.effect("brod_wet0")
				splash = run.position
			"hit":
				game.sound.effect("brod_earn")
			"over":
				_end(true)
				return
	_refresh(delta)


func _refresh(delta: float) -> void:
	for i in goals.size():
		var buoy := goals[i]
		buoy.position = run.buoy(i,run.clock)
		buoy.rotation.z = .022 * sin(1.7*run.clock + i)
		buoy.rotation.x = .016 * cos(1.1*run.clock + i)
	if run.stage == "aim":
		_old_aim = lerp_angle(_old_aim, run.yaw, minf(1., delta*15.))
		game.player.visual.rotation.y = PI - _old_aim
		game.player.visual.call("pose", 0., false, delta)
		var pull := run.force if run.pulling else .0
		hoop.rotation = Vector3(.15 + pull*.19, -_old_aim, .57+pull*.38)
		var hand := to_local(_handle.global_position) if is_instance_valid(_handle) else Vector3(-.30,1.19,.45)
		hoop.position = hand - hoop.basis.x * .45
	else:
		game.player.visual.call("pose", 0., false, delta)
		hoop.position = _release_at.lerp(run.position, smoothstep(0.,.09,run.flight))
		var roll := sin(run.flight*4.2)*.089
		hoop.rotation = Vector3(roll if run.stage=="flight" else .03, run.spin, lerpf(.72,.08,smoothstep(0.,.13,run.flight)) if run.stage=="flight" else 0.)
	var splash_now := run.stage == "splash" and run.linger < .76
	for i in droplets.size():
		var drop := droplets[i]
		drop.visible = splash_now
		if not splash_now:
			continue
		var t := run.linger
		var a := i*TAU/float(droplets.size())
		var speed := 1.2 + .75*sin(i*6.74)
		var height := (2.3+1.23*cos(i*4.2))*t-Toss.G*.5*t*t
		if height < .0:
			drop.hide()
			continue
		drop.position = splash + Vector3(cos(a)*speed*t,height,sin(a)*speed*t)
		drop.scale = Vector3.ONE*maxf(.08, (1.-t*1.25)*(.68+.24*sin(i*5.)))
	hud.queue_redraw()


func _end(complete: bool) -> void:
	if run.stage.is_empty():
		return
	set_process_input(false)
	set_process(false)
	run.stop()
	for item in droplets:
		item.hide()
	hoop.hide()
	scoreboard.hide()
	game.camera.make_current()
	game.reset_camera = true
	game.player.global_position = start_at
	game.player.visual.rotation.y = yaw
	game.player.stop()
	game.hud.hud.show()
	game._close()
	game._save()
	if not complete:
		return
	game.sound.effect("brod_win" if run.score >= 5 else "brod_flip")
	var text := "Михалыч кивает. «Спасать тебя пока что дешевле на берегу»."
	if run.score >= 5:
		text = "Михалыч вытаскивает мокрые банкноты. «Кто первый попал, тот потом и сушит»." if run.prize > 0 else "«Тебя за кругами пошли, вернёшься с целым флотом»."
	if run.prize > 0:
		text += "\nПриз 750 ₽ у тебя. Второй раз деньги не выдают."
	if run.record:
		text += "\nНовый рекорд причала!"
	var label := "ОЧКИ %d   /   РЕКОРД %d" % [run.score, run.book.best]
	game._open("serial_throw", "КРУГОВАЯ ПОРУКА", label, text, [
		["Ещё три броска", start],
		["Вернуться на пристань", game._close],
	])

