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
const Mayor := preload("res://sim/mayor.gd")
const Freight := preload("res://sim/factory_freight.gd")
const Mall := preload("res://sim/mall_accounts.gd")
const GATE := "brewery_yar"
const SHOP := "mall_yar"
var game
var controller
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	check_market()
	game = Game.instantiate()
	game.slot = MemorySlot.new()
	game.sound.free()
	game.sound = SilentSound.new()
	root.add_child(game)
	var campaign := Campaign.new(game.dinner.state)
	campaign.progress.intro = "passed"
	game.saved = {
		"dinner": campaign.state, "hero": [-1221.0, 28.7, -1237.9], "minutes": 590.0,
		"friday": {"campaign_mode": true, "room": "", "absolute_minute": 2030.0, "left_home": true},
	}
	game._resume()
	controller = game.friday.region.freight
	check(controller.routes.size() == 5, "All five gates have linked physical corridors")
	var start: Transform3D = controller._pose(GATE, 0.0)
	var hero := start.origin + start.basis.x * 2.6
	var ground: float = game.friday.region.regions.height_at(hero.x, hero.z)
	game.player.global_position = Vector3(hero.x, ground + .06, hero.z)
	game.friday.region.regions.follow(game.player.global_position, true)
	await frames(14)
	check(game.context == "freight:dispatch/" + GATE, "Driver is available at the actual plant loading spot")
	if game.context != "freight:dispatch/" + GATE:
		print(game.context, " hero ",game.player.position, " gate ",start.origin, " info ",controller.telemetry())
		await done()
		return
	game._act()
	var sent := false
	for button in game.hud.choices:
		if button.visible and button.text.begins_with("Отправить груз и ехать"):
			button.pressed.emit()
			sent = true
			break
	check(sent and controller.riding() and not game.player.visible, "Sent a truck with a visible driver and took the passenger seat")
	if not sent or not controller.riding():
		await done()
		return
	check(controller.rules.available(SHOP) == 0, "The shop is empty before the moving truck reaches it")
	await frames(360)
	var mid: Vector3 = controller.vehicle().global_position
	check(mid.distance_to(start.origin) > 45.0, "Physical truck passed over 45 metres with the player inside")
	game._save()
	game.saved = game.slot.load_latest()
	game._resume()
	controller = game.friday.region.freight
	check(controller.riding() and controller.vehicle().global_position.distance_to(mid) < .03, "Truck and passenger restore in the same lane")
	for _frame in 1800:
		await physics_frame
		if controller.rules.book.active[GATE].arrived >= 0:
			break
	var trip: Dictionary = controller.rules.book.active[GATE]
	check(trip.arrived >= 0 and absf(float(trip.length)-float(trip.distance)) < .01, "Truck drove to the shop dock")
	print("Truck waybill: path %.2f m, actual %.2f m, arrival %d" % [trip.length, trip.distance, trip.arrived])
	game._act()
	await frames(10)
	check(not controller.riding() and game.player.visible, "Passengers leave the cab after the wheels stop")
	check(game.context == "freight:receive/" + GATE, "Delivery requires a real approach to the truck")
	game._act()
	check(controller.rules.available(SHOP) == 12 and not controller.rules.book.active.has(GATE), "Delivery updates the receiving shelf exactly once")
	if controller.rules.available(SHOP) != 12:
		print("DOCK ",game.player.position," ctx ",game.context," ",controller.telemetry())
		await done()
		return
	game._save()
	game.saved = game.slot.load_latest()
	game._resume()
	controller = game.friday.region.freight
	var mall := Mall.new(game.dinner.state, game.friday.population)
	check(mall.on_shelf("yar", "horse_beer", 2048) == 12, "The mall holds 12 delivered items after reload")
	var unit := mall.take("yar", "horse_beer", 2048)
	check(not unit.is_empty() and mall.on_shelf("yar", "horse_beer", 2048) == 11, "Basket reserves one physical item")
	check(mall.return_item(unit, 2048) and mall.on_shelf("yar", "horse_beer", 2048) == 12, "Returning to the shelf replaces the reservation")
	check(not mall.return_item(unit, 2048), "A returned item cannot be counted twice")
	unit = mall.take("yar", "horse_beer", 2048)
	var price: int = mall.book.items[unit].price
	var cash := mall.ledger.balance("hero")
	check(mall.checkout("yar", 2048) and mall.ledger.balance("hero") == cash - price, "Checkout uses the recorded basket price")
	check(mall.on_shelf("yar", "horse_beer", 2048) == 11, "Checkout does not debit the shelf a second time")
	await done()


func check_market() -> void:
	var mayor := Mayor.new({})
	mayor.register_outlet("liquor_shop", ["beer"])
	var freight := mayor.freight
	var factory := "pier_brewery"
	var start: int = mayor.state.stock[factory]
	var cash := mayor.ledger.balance("hero")
	check(not mayor.buy_regulated("liquor_shop", "beer"), "An empty retail shelf cannot debit the hero")
	check(freight.dispatch("brewery_east", 52.0, 530), "Signed the liquor outlet's loading ticket")
	check(not freight.dispatch("brewery_east", 52.0, 530), "The same outgoing stock cannot be loaded twice")
	check(int(mayor.state.stock[factory]) == start - 12, "Only the factory's outgoing load decreased")
	freight.move("brewery_east", 51.0, 7.0, 531)
	check(freight.receive("brewery_east", 531).is_empty(), "Cannot receive cargo before arrival")
	freight.move("brewery_east", 1.0, 0.0, 532)
	check(not freight.receive("brewery_east", 532).is_empty(), "Received retail cargo at arrival")
	check(freight.receive("brewery_east", 533).is_empty(), "No duplicate receipt")
	check(mayor.buy_regulated("liquor_shop", "beer") and mayor.ledger.balance("hero") == cash - 180, "Liquor outlet charges its recorded price")
	check(freight.available("liquor_shop") == 11 and int(mayor.state.stock[factory]) == start - 12, "Retail sale uses one delivered unit, not another factory unit")
	freight.brew(533, Mayor.BREWERIES)
	freight.brew(1973, Mayor.BREWERIES)
	freight.brew(1973, Mayor.BREWERIES)
	check(int(mayor.state.stock[factory]) == start and freight.available("liquor_shop") == 11, "A new shift replenishes only the factory and does so once")


func frames(count: int) -> void:
	for _frame in count:
		await physics_frame


func done() -> void:
	print("Factory freight: %d failed" % failures)
	game.queue_free()
	controller = null
	await process_frame
	await process_frame
	quit(1 if failures else 0)


func check(result: bool, message: String) -> void:
	print("PASS " if result else "FAIL ", message)
	failures += int(not result)
