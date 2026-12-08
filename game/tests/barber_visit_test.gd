extends SceneTree


# A private slot keeps the regression independent from the player's campaign.
class TestSlot:
	extends "res://core/slot.gd"
	var payload := ""

	func write(data: Dictionary) -> bool:
		payload = JSON.stringify(data)
		revision += 1
		return true

	func load_latest() -> Dictionary:
		return {} if payload.is_empty() else JSON.parse_string(payload)


var game
var failures := 0
var pth := OS.get_environment("BARBER_OUT")


func _initialize():
	call_deferred("run")


func check(value: bool, label: String):
	print("PASS " if value else "FAIL ", label)
	if not value:
		failures += 1


func enter_panel():
	game._refresh_context()
	game._act()


func choose(i: int):
	game.hud.choices[i].pressed.emit()


func shot(label: String):
	if pth.is_empty() or DisplayServer.get_name() == "headless":
		return
	game._follow_camera(.2)
	game._refresh_readout(1.)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pth + "/" + label + ".png")


func run():
	root.size = Vector2i(1050, 640)
	game = load("res://core/main.tscn").instantiate()
	game.slot = TestSlot.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._begin(true)
	game.friday.campaign.progress.intro = "passed"
	game.friday.intro_shown = true
	game.friday.room = ""
	game.friday.started = true
	game.friday.absolute_minute = 720.
	game.friday.hygiene.body.vital_minute = 720
	game.friday._sync_world()
	game.friday._start_region()
	game.friday.advance(0.)
	var world = game.friday.region
	var origin: Vector3 = world.regions.site("trade_yar")
	game.player.position = origin + Vector3(0, .06, 4.20)
	game.player.heading = 0.
	game.dinner.state.card = 5700
	game._save()
	if not pth.is_empty():
		FileAccess.open(pth + "/checkpoint.json", FileAccess.WRITE).store_string(
			JSON.stringify(game.saved)
		)
	world.regions.follow(game.player.position, true)
	for i in 5:
		await physics_frame
	world.trade.update()
	var b = world.trade.barber
	var id: String = b.clerk
	check(
		b.station != null and b.employee != null and b.employee.get_meta("resident_id") == id,
		"real barber at " + str(origin) + " " + id
	)
	if b.station == null:
		quit(2)
		return
	for action: String in ["move_forward", "move_left"]:
		Input.action_press(action)
		for i in 160:
			await physics_frame
			Input.action_press(action)
			game.player.walk(1. / 60.)
			var local: Vector3 = game.player.position - origin
			if (
				(action == "move_forward" and local.z < .55)
				or (action == "move_left" and local.x < -1.25)
			):
				break
		Input.action_release(action)
		game.player.stop()
		print("WALK ", action, game.player.position - origin)
	world.trade.update()
	game._refresh_context()
	check(game.context == b.PREFIX, "walk inside and reach chair " + game.context)
	if game.context != b.PREFIX:
		quit(3)
		return
	enter_panel()
	check(game.panel == "barber", "real dialogue")
	choose(0)
	check(b.is_sitting() and b.station.view != null, "seat and mirror")
	var ledger = game.friday.campaign.ledger
	var initial: int = ledger.balance("hero")
	var clerk_money: int = ledger.balance(id)
	var total_cash: int = game.dinner.state.cash
	var total_card: int = game.dinner.state.card
	game.dinner.state.cash = 0
	game.dinner.state.card = 0
	enter_panel()
	choose(0)
	check(
		b.state.cut == "original" and b.state.revision == 0 and ledger.balance(id) == clerk_money,
		"insufficient funds preserve appearance and wallet"
	)
	game.dinner.state.cash = total_cash
	game.dinner.state.card = total_card
	var witness: int = game.friday.population.observe("qa_old_promise", "trade_yar", 710, [id], {})
	for cut: String in ["buzz", "polka"]:
		enter_panel()
		choose(0)
		check(b.state.cut == cut and not b.state.cap, "bought " + cut)
		var new_hair = game.player.visual.find_child("SalonHair", true, false)
		check(
			(
				new_hair != null
				and new_hair.visible
				and not game.player.visual.find_child("Cap_hero", true, false).visible
			),
			"visible haircut " + cut
		)
		var revision = int(b.state.revision)
		b._cut(cut, revision - 1)
		check(b.state.revision == revision, "no double billing")
		await shot(cut)
	check(
		ledger.balance("hero") == initial - 1000 and ledger.balance(id) == clerk_money + 1000,
		"transferred two payments to citizen"
	)
	enter_panel()
	choose(1)
	check(b.state.cap, "wear cap")
	game.saved = game.slot.load_latest()
	game._resume()
	world = game.friday.region
	world.regions.follow(game.player.position, true)
	for i in 5:
		await physics_frame
	world.trade.update()
	b = world.trade.barber
	check(
		b.is_sitting() and b.state.cut == "polka" and b.state.cap and b.clerk == id,
		"seat, style, cap and resident ID survive reload"
	)
	check(game.friday.campaign.ledger.balance("hero") == initial - 1000, "money survives reload")
	check(
		game.friday.population.state.region_memories[id].any(
			func(m): return int(m.event) == witness
		),
		"earlier witness memory survives outfit and reload"
	)
	enter_panel()
	choose(1)
	await shot("mirror")
	enter_panel()
	choose(3)
	check(not game.player.seated and not b.state.seat, "stand in passable aisle")
	game.friday.absolute_minute = 1200.
	world.trade.update()
	check(not b.is_open() and not is_instance_valid(b.employee), "worker goes off duty at closing")
	enter_panel()
	check(
		game.panel == "barber" and game.hud.choices.size() == 1, "closed salon only offers to leave"
	)
	print("BARBER_DONE failures ", failures)
	game.queue_free()
	for i in 4:
		await process_frame
	quit(failures)
