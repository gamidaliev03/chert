extends "res://tests/serial_play_test.gd"

# Exercise intersections between separate systems with the real menus and
# an in-memory, JSON-backed slot. No changes to the user's saved game.
func _run_episode() -> void:
	game._phone()
	if not _choose("История Артёма"):
		return
	_check(game.panel == "campaign_journal", "Открылся полный журнал после пятницы")
	game._close()
	await _ticket()
	if failures:
		return
	await super._run_episode()
	if failures:
		return
	await _editions()
	if failures:
		return
	await _recovery()
	print("Сюжет · журнал, пересадка, второй выпуск, смена редактора, больница и сброс")


func _choose(label: String) -> bool:
	for i in game.hud.choices.size():
		if label in str(game.hud.choices[i].text):
			_press(i)
			return true
	_check(false, "Нет кнопки «%s» в %s" % [label, game.panel])
	return false


func _ticket() -> void:
	var start: Vector3 = world.regions.stop("brod_station")
	world.regions.follow(start, true)
	game.player.global_position = start
	game.player.stop()
	await physics_frame
	await physics_frame
	var cash: int = serial.rules.cash()
	var tickets = world.transport.tickets
	_check(tickets.buy("hero", "brod_station", "yar_station", serial.rules.now()), "Зарезервирован билет")
	var held: Dictionary = serial.nav.reserved()
	var correct := {"site": "fish_market", "stop": "yar_station"}
	var changed := {"site": "greenhouse", "stop": "sad_station"}
	_check(serial.nav.next_stop(correct, true).get("purchased", false), "Сохраняется нужный билет")
	_check(serial.nav.next_stop(changed, true).get("to", "") == "bereg_station", "При новой цели маршрут не ведёт к прежней")
	_check(not serial.nav.next_stop(changed, true).has("purchased"), "Старый билет не годится для новой цели")
	_check(serial.rules.cash() == cash - int(held.paid), "Есть списание за билет")
	serial.journal()
	if not _choose("Сдать билет"):
		return
	serial._return_ticket(str(held.id))
	_check(serial.nav.reserved().is_empty() and serial.rules.cash() == cash, "Однократный возврат билета из журнала")
	game._close()


func _editions() -> void:
	serial.select_town("gorki")
	var job: Dictionary = serial.tour.data.jobs.gorki
	var initial: Array = job.group.duplicate()
	# The district has more than four adult residents. Unavailable staff
	# must not reappear, nor should they make an edition impossible.
	var cases: Dictionary = game.dinner.state.incidents.casualties
	cases[initial[0]] = {"status": "deceased"}
	cases[initial[1]] = {"status": "unconscious", "recovery_at": serial.rules.now() + 90}
	var scene: Dictionary = serial._scene()
	_check(scene.speaker != initial[0] and job.group[1] != initial[1], "Редакция нашла двух сменщиков")
	_check(job.group[2] == initial[2] and job.group[3] == initial[3], "Остались доступные местные")
	var before: int = serial.rules.cash()
	for step in ["take", "play_print", "return"]:
		if not await _act(step):
			return
	_check(game.panel == "serial_published", "После честного номера понятно, что делать дальше")
	_check(serial.rules.cash() == before + serial.tour.REWARD, "За честный выпуск заплатили один раз")
	if not _choose("Следующий выпуск"):
		return
	_check(game.panel == "serial_edition", "Предложен новый выпуск")
	game._close()
	for step in ["take", "trick", "keep"]:
		if not await _act(step):
			return
	var old_editor := str(job.group[0])
	var bill := str(job.debt)
	cases[old_editor] = {"status": "deceased"}
	if not await _act("credit"):
		return
	_check(game.panel == "serial_refusal" and story.campaign.reputation.count() == 1, "Новая смена знает об отказе редакции")
	_check(job.group[0] != old_editor and str(job.debt) == bill, "Новый сотрудник не меняет старую расписку")
	var chosen: Array = job.group.duplicate()
	game.saved = game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	world = story.region
	serial = world.serial
	_check(serial.tour.data.jobs.gorki.group == chosen, "Редакция сохранилась")
	serial.select_town("gorki")
	_check(game.panel == "serial_edition", "Завершённое дело ведёт к вырезке")
	game._close()


func _critical() -> void:
	story.hygiene.hurt(100)
	story.hygiene.body.acute_mortal = true
	story.advance(.01)
	_check(game.panel == "hero_crisis", "Доступна экстренная помощь")


func _recovery() -> void:
	serial.select_town("yar")
	if not await _act("take"):
		return
	var stamp: String = serial.rules.stamp()
	var identity := str(game.dinner.state.run_id)
	_critical()
	_press(1)
	_press(0)
	_press(0)
	_check(story.room == "hospital" and game.panel == "medical_observation", "Героя доставили в больницу")
	_check(story.hygiene.body.hp > 0 and serial.rules.stamp() == stamp, "Лечение сохранило задание")
	_press(0)
	await story._change_room("hospital", false)
	game.saved = game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	world = story.region
	serial = world.serial
	_check(serial.tour.town() == "yar" and serial.rules.stamp() == stamp, "Выпуск на месте после лечения")
	_critical()
	_press(1)
	_press(1)
	_check(game.panel == "death_final" and story.conflict.hero_dead(), "Только подтверждение завершает жизнь героя")
	game.saved = game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	_check(game.panel == "death_final", "Смерть сохранилась")
	if not _choose("Начать новую игру") or not _choose("Новая игра"):
		return
	_check(game.mode == "opening" and game.dinner.state.run_id != identity, "После подтверждения началась новая партия")
	_check(not game.dinner.state.has("serial") and not story.conflict.hero_dead(), "Начало без чужих заданий и смерти")
	game.intro.finish()
