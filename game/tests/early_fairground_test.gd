extends SceneTree

const Main := preload("res://core/main.tscn")
const Slot := preload("res://core/slot.gd")

class MemorySlot extends Slot:
	var record: Dictionary = {}
	func load_latest() -> Dictionary:
		return record
	func write(data: Dictionary) -> bool:
		record = JSON.parse_string(JSON.stringify(data))
		revision += 1
		return true

var failures := 0
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var memory := MemorySlot.new()
	_setup(memory)
	game._begin(true)
	var story = game.friday
	_check(story.room == "home" and story.region == null and story.campaign.progress.employed, "Чистая партия в квартире, увольнения не было")
	game._phone()
	_check(_choose("Старая ярмарка · сценический реквизит"), "Адрес прилавка доступен в Чёртофоне из квартиры")
	_check(story.conflict.state.fairground_pin, "Адрес записан в сохранение")
	var start: int = story.campaign.ledger.balance("hero")
	story.conflict.buy_prop("stage_popper")
	_check(story.campaign.ledger.balance("hero") == start, "Из квартиры купить реквизит нельзя")
	await story._change_room("home", false)
	var counter: Vector3 = story.conflict.prop_counter()
	_check(counter.is_finite() and story.marker().at == counter, "Маркер после выхода указывает на физическое место")
	game.player.position = counter + Vector3(-1.35, .07, -.32)
	story.landscape.follow(counter, true)
	await physics_frame
	await physics_frame
	story.conflict.update(0.0)
	var booth: Node3D = story.conflict.prop_booth
	_check(is_instance_valid(booth) and booth.get_parent() == story.landscape, "Продавец и физический прилавок существуют до региона")
	game._refresh_context()
	_check(game.context == "early_prop_counter", "Подсказка действия появляется у прилавка")
	game._act()
	_check(game.panel == "fairground_props" and _choose("Гастролёр"), "Покупка проходит через обычное действие прилавка")
	_check(story.campaign.ledger.balance("hero") == start - 240 and story.conflict.state.charges == 3, "240 ₽ списаны, выданы три хлопка")
	_check(story.campaign.progress.employed and story.campaign.progress.intro == "active" and story.region == null, "Работа и пролог продолжаются")
	_check(not story.conflict.state.fairground_pin and story.marker().name == "Подстанция скорой", "После покупки возвращена основная цель")
	game._act()
	_check(not _has("Гастролёр") and _has("Театральная арматура"), "Заряженный предмет повторно не продаётся")
	await _dispose()
	_setup(memory)
	game._resume()
	story = game.friday
	_check(story.conflict.state.charges == 3 and story.campaign.ledger.balance("hero") == start - 240, "Покупка осталась после перезапуска")
	_check(story.region == null and story.campaign.progress.employed and story.campaign.progress.intro == "active", "До увольнения и после загрузки включена пятница")
	await _dispose()
	if failures == 0:
		print("Ранняя ярмарка: адрес из квартиры, физический прилавок до увольнения, касса и восстановление.")
	quit(failures)


func _setup(memory: MemorySlot) -> void:
	game = Main.instantiate()
	game.slot = memory
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)


func _dispose() -> void:
	game.sound.ambience(false)
	for audio: AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await create_timer(.35).timeout


func _has(text: String) -> bool:
	return game.hud.choices.any(func(button: Button) -> bool: return button.text.contains(text))


func _choose(text: String) -> bool:
	for button: Button in game.hud.choices:
		if button.text.contains(text):
			button.pressed.emit()
			return true
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
