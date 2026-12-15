extends "res://tests/serial_test.gd"

const Tour := preload("res://sim/serial_tour.gd")


func _initialize() -> void:
	var run := start(true)
	var early := Tour.new(run, Mayor.new(run.state))
	check(not early.choose("brod"), "Нет поручений газеты до проводов")
	city(run, true)
	for id in ["depot", "fish", "music"]:
		trip(run, id, true)
	play(run, "front")
	play(run, "escort")
	while run.data.phase == "reckoning":
		play(run, str(run.menu().rows[0][0]))
	play(run, "pay")
	play(run, "pay")
	play(run, "together")
	play(run, "horn")
	var order := Tour.NEWS.keys()
	_tour(restored(run.state), order)
	order.reverse()
	_tour(restored(run.state), order)
	order.erase("bereg")
	order.append("bereg")
	_tour(restored(run.state), order)
	_honest(restored(run.state))
	_repeat_contract(restored(run.state))
	if failures == 0:
		print("За мой счёт · 20 выпусков, три порядка объезда, 20/20 через местные отказы и мэрию")
	quit(failures)


func _press(tour: Tour, verb: String) -> bool:
	var key := tour.run.stamp()
	var scene := tour.target()
	if scene.is_empty() or scene.get("public", false):
		check(false, "Нет сцены у газеты " + verb + str(scene))
		return false
	var people: Array = scene.people
	for id in people:
		check(tour.population.people.has(id), id)
	if verb == "trick":
		check(not tour.act(key, verb, [people[0]]), "Очевидцы должны быть рядом")
	var accepted := tour.act(key, verb, people)
	check(accepted, tour.town() + "  " + verb + " " + str(tour.menu()) + " " + str(scene))
	check(not tour.act(key, verb, people), "Устаревший выбор")
	return accepted


func _tour(run: Serial, order: Array) -> void:
	var tour := Tour.new(run, Mayor.new(run.state))
	var rep := tour.rep
	check(tour.mayor.offer().invitation and tour.mayor.offer().needed_seconds == 0.0, "Письмо вместо ожидания")
	for index in order.size():
		var id: String = order[index]
		check(tour.choose(id), "Старт " + id)
		if not _press(tour, "take"):
			return
		var actor := str(tour.target().speaker)
		if not _press(tour, "trick"):
			return
		check(not rep.local_requirements_met(id), "Один проступок не засчитывается")
		if not _press(tour, "keep"):
			return
		var debt: String = tour.data.jobs[id].debt
		check(run.ledger.amount_due(debt, run.now()) == Tour.PRICE, "Физически полученная вещь стоит денег")
		check(rep.count() == index, "Для отказа нужен личный визит")
		if index == 8:
			run = restored(run.state)
			tour = Tour.new(run, Mayor.new(run.state))
			rep = tour.rep
			check(tour.data.jobs[id].group[1] == actor, "Корреспондент прежний после загрузки")
		if not _press(tour, "credit"):
			return
		check(rep.local_requirements_met(id), "Два вида проступков, три круга, личный отказ")
		if id == "bereg":
			check(rep.count() == index, "Кунис не засчитывается до заседания")
			if not _mayor(tour):
				return
			if not rep.data.qualified.has(id):
				check(index == 19, "Последний отказ после выступления")
				if not _press(tour, "credit"):
					return
		check(rep.count() == index + 1, "Закрашено " + id)
		check(run.ledger.repay(debt, "hero", Tour.PRICE, run.now()) == Tour.PRICE, "Можно отдать владельцу")
		check(rep.count() == index + 1, "Люди помнят отказ после выплаты")
	check(rep.won() and rep.count() == 20, "Все двадцать действительно прошли")
	check(rep.win_scene().settlement == order.back() and rep.win_scene().site == Tour.SITE, "Последний отказ от реального места")
	check(run.campaign.apply("resume_free_play"), "После титула можно продолжить")
	check(run.data.result.id == "together" and run.data.history.size() == 15, "После титула исход прежний")
	check(tour.data.articles.size() == 20, "Двадцать выпусков")


func _mayor(tour: Tour) -> bool:
	var office := tour.mayor
	for i in 5:
		var dest := str(tour.target().site)
		if not Mayor.FACTORY_GATES.has(dest):
			check(false, "Не найдена проходная " + dest)
			return false
		check(office.visit_brewery(Mayor.FACTORY_GATES[dest]), "Обойти завод " + dest)
	check(tour.target().site == "kunis_hall" and office.accept_deal(), "Заключить сделку")
	for i in 5:
		var dest := str(tour.target().site)
		if not Mayor.FACTORY_GATES.has(dest):
			check(false, "Нет накладной " + dest)
			return false
		check(office.verify_brewery(Mayor.FACTORY_GATES[dest]), "Принять накладную " + dest)
	var ok: bool = tour.target().site == "kunis_hall" and office.resolve("betray")
	check(ok, "Собрание в мэрии")
	return ok


func _honest(run: Serial) -> void:
	var tour := Tour.new(run, Mayor.new(run.state))
	var before := run.cash()
	for id: String in Tour.NEWS:
		tour.choose(id)
		for verb in ["take", "play_" + Tour.NEWS[id][1], "return"]:
			if not _press(tour, verb):
				return
		check(tour.data.jobs[id].paid, "Вознаграждение за честный выпуск")
	check(run.cash() == before + Tour.REWARD * Tour.NEWS.size(), "Конечный фонд редакции")
	check(tour.rep.count() == 0, "Репутация не выдана за количество работ")
	var earned := run.cash()
	for verb in ["take", "play_print", "return"]:
		if not _press(tour, verb):
			return
	check(run.cash() == earned, "Не платят за один и тот же выпуск дважды")
	for verb in ["take", "play_print", "keep", "take", "trick", "return", "credit"]:
		if not _press(tour, verb):
			return
	check(tour.rep.count() == 1, "После честного пути можно испортить репутацию")


func _repeat_contract(run: Serial) -> void:
	var office := Mayor.new(run.state)
	var tour := Tour.new(run, office)
	tour.choose("bereg")
	for verb in ["take", "trick", "keep", "credit"]:
		if not _press(tour, verb):
			return
	for id: String in Mayor.BREWERIES:
		office.visit_brewery(id)
	for cycle in 4:
		var due := office.payroll_shortfall()
		var before := run.cash()
		if cycle < 2:
			check(due == 0 and not office.contribute_wages(), "Казна ещё полная")
		else:
			check(due > 0 and not office.accept_deal(), "Нельзя создать деньги из воздуха")
			check(office.contribute_wages() and not office.contribute_wages(), "Единственный взнос")
			check(run.cash() == before - due, "Списана точная разница на зарплаты")
		check(office.accept_deal(), "Есть фонд для %d-го договора" % (cycle + 1))
		for id: String in Mayor.BREWERIES:
			office.verify_brewery(id)
		if cycle < 2:
			check(not office.resolve("waive") and office.resolve("honor"), "Честная работа с гонораром")
		elif cycle == 2:
			check(not office.resolve("honor") and office.resolve("waive"), "Закрыть зарплаты без гонорара")
			check(run.cash() == before - due, "Гонорар не выплачен при нулевой кассе")
		else:
			check(office.resolve("betray") and office.reputation.data.qualified.has("bereg"), "Честные договоры не блокируют Кунис")
		run.campaign.advance(run.now() + 2881)

