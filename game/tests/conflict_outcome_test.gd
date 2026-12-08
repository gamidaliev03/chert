extends SceneTree

const Main := preload("res://core/main.tscn")
const Slot := preload("res://core/slot.gd")
const Incidents := preload("res://sim/incidents.gd")

class TestSlot extends Slot:
	var stored: Dictionary = {}

	func write(data: Dictionary) -> bool:
		stored = JSON.parse_string(JSON.stringify(data))
		revision += 1
		return true

	func load_latest() -> Dictionary:
		return stored.duplicate(true)


var failures := 0
var game
var slot := TestSlot.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_load(false)
	await physics_frame
	await physics_frame
	var fallen := _start_fight("sample_resident")
	_check(game.friday.conflict.active(), "Пролог поддерживает обычную ссору")
	var conflict = game.friday.conflict
	for hit in 3:
		conflict.state.active.wait = 1.18
		conflict.state.active.recover = 0.0
		conflict.answer()
	var patient: Dictionary = conflict.incidents.casualty("sample_resident")
	_check(patient.get("status") == "unconscious" and int(patient.get("hp", -1)) == 10, "После трёх отпоров возникает состояние без сознания")
	_check(conflict.bodies.has("sample_resident") and not fallen.visible, "Лежащий силуэт заменяет стоящего жителя")
	conflict.answer()
	_check(game.panel == "fight_unconscious", "E открывает выбор рядом с пострадавшим")
	conflict._confirm_fatal()
	_check(game.panel == "fight_confirm_fatal", "Для гибели требуется отдельное подтверждение")
	conflict._commit_fatal()
	_check(conflict.incidents.casualty("sample_resident").status == "deceased", "Подтверждение сохраняет необратимую гибель")

	await _dispose()
	_load(true)
	await physics_frame
	await physics_frame
	conflict = game.friday.conflict
	var revived = game._actor("mikhail", game.friday, game.player.position + Vector3.RIGHT, 0.0)
	revived.set_meta("resident_id", "sample_resident")
	conflict.update(0.0)
	_check(conflict.incidents.casualty("sample_resident").status == "deceased" and not revived.visible, "Повторное создание жителя после загрузки не возвращает его стоячим")
	_check(conflict.bodies.has("sample_resident") and absf(conflict.bodies.sample_resident.rotation.x - PI / 2.0) < .01,
		"После загрузки сохранены положение и лежащий силуэт")

	_start_fight("other_resident")
	game.friday.hygiene.hurt(100.0)
	game.friday.advance(0.0)
	_check(game.panel == "hero_crisis" and conflict.hero_collapse_pending(), "Нулевое здоровье в ссоре даёт выбор")
	_check(game.friday.room == "home" and not conflict.hero_dead(), "Потеря сознания героя сохраняет жизнь до выбора")
	conflict._hero_emergency()
	_check(game.friday.room == "hospital" and game.friday.hygiene.body.hp > 0.0 and not conflict.hero_collapse_pending(),
		"Вызов помощи сохраняет обратимое лечение")
	game._close()
	game.friday.hygiene.body.acute_mortal = true
	game.friday.hygiene.hurt(100)
	game.friday.advance(0.0)
	_check(game.panel == "hero_crisis" and conflict.hero_collapse_pending(), "Острое событие проверяется отдельно от NPC")
	conflict._confirm_hero_death()
	conflict._end_hero_life()
	_check(game.panel == "death_final" and conflict.hero_dead(), "Окончательное подтверждение завершает партию")

	await _dispose()
	_load(true)
	game.friday.advance(0.0)
	_check(game.friday.conflict.hero_dead() and game.panel == "death_final", "Загрузка завершённой партии возвращает экран гибели")
	await _dispose()
	_load(false)
	await _serve_sentence()
	await _dispose()
	if failures == 0:
		print("Conflict outcome: unconscious pose, fatal reload, prologue, hospitalization, hero death and physical prison exit passed.")
	quit(failures)


func _start_fight(id: String) -> Node3D:
	var at: Vector3 = game.player.position + Vector3.RIGHT * .70
	var actor: Node3D = game._actor("mikhail", game.friday, at, 0.0)
	actor.set_meta("resident_id", id)
	game.friday.conflict.begin(id, "test_room", at, true, actor)
	return actor


func _serve_sentence() -> void:
	var friday = game.friday
	var conflict = friday.conflict
	var prior_time := int(Time.get_unix_time_from_system()) - Incidents.SENTENCE_SECONDS - 1
	for number in range(40):
		var model := Incidents.new({"population_seed": 89})
		var scene := "prison-%d" % number
		model.fall_unconscious("guest", scene, 10, 930)
		var event := model.finish_fatal("guest", scene, [{"id": "lida", "identity": "hero"}], {"site": "club"}, 931)
		model.file_statement(event.id, "lida", 940)
		model.identify(event.id, "officer", "hero", 950)
		model.begin_detention(event.id, "officer", "hero", 955)
		model.advance(1075, 20, prior_time)
		if not model.data.prison.is_empty():
			game.dinner.state.incidents = model.data
			conflict.incidents.data = model.data
			break
	_check(conflict.serving_sentence(), "Дело после двадцатого поселения может привести к сроку")
	if not conflict.serving_sentence():
		return
	var case_id := str(conflict.incidents.data.active)
	friday.room = "custody"
	friday.campaign.progress.intro = "passed"
	friday.intro_shown = true
	friday.absolute_minute = 1075.0
	friday.rooms.custody_released(false)
	game.player.position = friday.rooms.point("custody", "gate")
	_check(friday.target(game.player.position) == "custody_gate", "Во время срока дверь закрыта")
	conflict.show_prison_result()
	_check(not conflict.serving_sentence() and friday.room == "custody" and int(friday.absolute_minute) == 3955,
		"Реальный срок переводит игровые часы вперёд на двое суток и оставляет героя у выхода")
	_check(conflict.incidents.case_record(case_id).status == "served" and game.friday.hygiene.body.hp > 0.0,
		"Сохранена та же партия и отбытый приговор")
	game.player.position = friday.rooms.exit("custody")
	_check(friday.target(game.player.position) == "leave_room" and friday.rooms._custody_gate.position.x > 1.0,
		"Из камеры доступен открытый проход к двери")
	friday.interact("leave_room")
	await create_timer(.42).timeout
	_check(friday.room.is_empty(), "После срока из здания можно выйти через дверь")


func _load(resume: bool) -> void:
	game = Main.instantiate()
	game.slot = slot
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	if resume:
		game._resume()
	else:
		game._begin(true)


func _dispose() -> void:
	game.sound.ambience(false)
	game.hud.clear_overlay()
	game.queue_free()
	await process_frame
	await create_timer(.12).timeout


func _check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)
