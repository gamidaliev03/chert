extends SceneTree

class MemorySlot extends "res://core/slot.gd":
	var checkpoint := {}

	func load_latest() -> Dictionary:
		return checkpoint.duplicate(true)

	func write(data: Dictionary) -> bool:
		checkpoint = JSON.parse_string(JSON.stringify(data))
		revision += 1
		return true

class SilentSound extends "res://audio/sound.gd":
	func _play(_player: AudioStreamPlayer, _id: String, _level: float, _report := true) -> void:
		pass

const Game := preload("res://core/main.tscn")
const Campaign := preload("res://sim/campaign.gd")
const Population := preload("res://sim/population.gd")
const FirstWeek := preload("res://sim/first_week.gd")
var game
var fixture: Dictionary
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	game = Game.instantiate()
	game.slot = MemorySlot.new()
	game.sound.free()
	game.sound = SilentSound.new()
	root.add_child(game)
	var campaign := Campaign.new(game.dinner.state)
	campaign.progress.intro = "passed"
	var week := FirstWeek.new(campaign, Population.new(campaign.state))
	week.act("fairground", "take_magnet")
	week.state.items.bag.holder = "hero"
	week.state.vehicle = "leased"
	fixture = {
		"dinner": campaign.state.duplicate(true), "hero": [-9.18, .04, 65.35], "heading": 0.0, "minutes": 780.0,
		"friday": {"campaign_mode": true, "room": "", "absolute_minute": 2220.0, "left_home": true}
	}
	for paid in [true, false]:
		game.saved = fixture.duplicate(true)
		game._resume()
		await frames(10)
		await walk(Vector3(-9.18, 0, 60.98), .22)
		check(game.context == "store", "Walked to the original bread shop")
		game._act()
		check(choose("Положить пакет"), "Took the legacy groceries package through the regular panel")
		check(game.friday.week.groceries_at_checkout(), "Picked package remains at checkout until payment or walking out")
		var cash: int = game.friday.campaign.ledger.balance("hero")
		if paid:
			game.saved = game.slot.load_latest()
			game._resume()
			await frames(12)
			check(game.friday.week.groceries_at_checkout(), "In-shop reload preserves the pending package")
			game._act()
			check(choose("Оплатить продукты"), "Pay at the counter with the package in the bag")
			check(game.friday.campaign.ledger.balance("hero") == cash - 340, "Exact receipt: 340 roubles")
			check(game.friday.week.state.items.groceries.status == "bought", "Ownership was transferred")
		else:
			var keeper: Node3D = game.friday.region.actions.shop.keeper
			check(is_instance_valid(keeper) and keeper.is_visible_in_tree(), "The shop keeper is physically present when the customer leaves")
			await walk(Vector3(-9.18, 0, 64.65), .22)
			check(game.friday.week.state.items.groceries.status == "taken_unpaid", "Crossing the painted boundary on foot records departure")
			check(game.friday.campaign.ledger.balance("hero") == cash, "Walking out processes no payment")
			game.saved = game.slot.load_latest()
			game._resume()
			await frames(12)
			var record: Dictionary = game.friday.week.state.get("groceries_seen", {})
			check(record.get("by") == FirstWeek.STORE_WITNESS, "The sighted departure and the keeper's identity survive reload")
			var all: Array = game.dinner.state.region_events
			var entries := all.filter(func(event: Dictionary) -> bool: return event.kind == "shop_unpaid_goods")
			check(entries.size() == 1, "No duplicate observation after reloading")
		check(not game.friday.week.act("store", "buy_goods", "groceries"), "No second payment or second copy")
		check(game.friday.week.act("groceries", "sell_goods", "groceries"), "The receiving desk uses the same groceries package")
		check(not game.friday.week.act("groceries", "sell_goods", "groceries"), "No duplicate sale")
	print("First-week checkout: %d failed" % failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)


func choose(prefix: String) -> bool:
	for button in game.hud.choices:
		if button.visible and button.text.begins_with(prefix):
			button.pressed.emit()
			return true
	return false


func walk(target: Vector3, radius: float) -> void:
	Input.action_press("move_forward")
	for _frame in 125:
		var shift: Vector3 = target - game.player.global_position
		if Vector2(shift.x, shift.z).length() <= radius:
			break
		game.player.heading = atan2(-shift.x, -shift.z)
		await frames(1)
	Input.action_release("move_forward")
	await frames(11)


func frames(count: int) -> void:
	for _frame in count:
		await physics_frame


func check(result: bool, message: String) -> void:
	print("PASS " if result else "FAIL ", message)
	failures += int(not result)
