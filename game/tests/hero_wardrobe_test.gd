extends SceneTree

const Wardrobe := preload("res://sim/hero_wardrobe.gd")
const Look := preload("res://art/barber/hero_groom.gd")
const Pockets := preload("res://ui/pockets.gd")
const Main := preload("res://core/main.tscn")


class MemorySlot extends "res://core/slot.gd":
	var payload := ""

	func write(data: Dictionary) -> bool:
		payload = JSON.stringify(data)
		revision += 1
		return true

	func load_latest() -> Dictionary:
		return {} if payload.is_empty() else JSON.parse_string(payload)


var failures := 0
var game


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _click(text: String) -> void:
	for button: Button in game.hud.choices:
		if text in button.text:
			button.pressed.emit()
			return
	_check(false, "Нет кнопки «%s»" % text)


func _run() -> void:
	var old := {"horse_malls": {"outfit": "shirt", "wardrobe": {"cap": true}}}
	_check(Wardrobe.worn(old.horse_malls) == {"top": "shirt"}, "Пропала прежняя одежда")
	_check(not Wardrobe.change(old, "socks"), "Доступна чужая покупка")
	Wardrobe.change(old, "cap")
	_check(Wardrobe.worn(old.horse_malls) == {"top": "shirt", "cap": "cap"}, "Кепка заменила верх")
	game = Main.instantiate()
	game.slot = MemorySlot.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._begin(true)
	var actor: Node3D = game.player.visual
	var body := actor.find_child("ArtyomBody", true, false) as MeshInstance3D
	var original := body.get_active_material(1)
	game.friday.campaign.progress.intro = "passed"
	game.friday.started = true
	game.friday.intro_shown = true
	game.friday.absolute_minute = 720.
	game.friday.hygiene.body.vital_minute = 720
	game.friday._sync_world()
	game.friday._start_region()
	var accounts: Pockets.Mall = game.friday.region.malls.accounts
	var initial := accounts.ledger.balance("hero")
	var bought := []
	for sku: String in Wardrobe.SLOT:
		bought.append(accounts.take("brod", sku, 720))
	var cost := accounts.bill("brod")
	_check(cost > 0 and accounts.checkout("brod", 720), "Нет оплаты одежды")
	for id: String in bought:
		Pockets.detail(game, id)
		_click("Надеть")
		_check(accounts.offer(id) == 0 and not accounts.consume(id, 720), "Повторная выдача покупки")
	_check(Wardrobe.owned(accounts.book).size() == 6, "Не все вещи попали в гардероб")
	var outfit := {"top": "shirt", "cap": "cap", "neck": "scarf", "feet": "socks"}
	Pockets.display(game)
	_click("Гардероб")
	_click("Надеть · Олимпийка")
	_check(Wardrobe.worn(accounts.book).top == "jacket", "Нельзя вернуться к прежней покупке")
	_click("Надеть · Рубашка")
	_check(game.panel == "wardrobe" and Wardrobe.worn(accounts.book) == outfit, "Сбились независимые слоты")
	_check(body.get_active_material(1) != original, "Не сменилась ткань")
	_click("Снять · Шарф")
	_check(not Wardrobe.worn(accounts.book).has("neck"), "Не снимается шарф")
	_click("Надеть · Шарф")
	_click("К кошельку")
	_click("Убрать вещи")
	var expected := initial - cost
	_check(accounts.ledger.balance("hero") == expected, "Повторное списание за примерки")
	game._save()
	game.saved = game.slot.load_latest()
	game._resume()
	_check(Wardrobe.worn(game.dinner.state.horse_malls) == outfit, "Не вернулся комплект после загрузки")
	_check(actor.get_meta("mall_outfit", {}) == outfit, "На теле остался другой комплект")
	for name in ["Cap", "Chest", "ShinL", "ShinR"]:
		var joint := actor.find_child(name + "_hero", true, false)
		var garment := joint.get_node_or_null("Garment") as Node3D
		_check(garment != null and garment.visible, "Нет аксессуара на узле " + name)
	Look.apply(actor, {"cut": "polka", "cap": false})
	_check(not actor.find_child("Cap_hero", true, false).visible, "Кепка перекрывает причёску")
	Look.apply(actor, {"cut": "polka", "cap": true})
	game.intro.start(game, true)
	_check(game.mode == "opening", "Не запустилась сцена на кухне")
	if game.mode == "opening":
		for i in 40:
			game.intro.step(1.0 / 60)
		game.intro.finish()
		_check(actor.get_meta("mall_outfit", {}) == outfit, "Пропал гардероб во вступлении")
	Pockets.wardrobe(game)
	_click("Привычная одежда")
	_check(body.get_active_material(1) == original and Wardrobe.worn(game.dinner.state.horse_malls).is_empty(), "Не вернулась олимпийка «Луч»")
	_check(Wardrobe.owned(game.dinner.state.horse_malls).size() == 6, "Вещи пропали после переодевания")
	game.queue_free()
	for i in 4:
		await process_frame
	print("Гардероб · 6 вещей, 4 слота, покупки, салон, загрузка, кухня. Ошибок ", failures)
	quit(int(failures > 0))
