extends "res://tests/serial_play_test.gd"

const Tour := preload("res://sim/serial_tour.gd")


func _run_episode() -> void:
	await super._run_episode()
	if failures != 0:
		return
	_landmarks()
	_connections()
	var towns := Tour.NEWS.keys()
	towns.erase("bereg")
	towns.append("bereg")
	for page in 4:
		serial.town_journal(page)
		for offset in 5:
			serial._edition(Tour.NEWS.keys()[page * 5 + offset], page)
	for i in towns.size():
		var id: String = towns[i]
		serial.select_town(id)
		for verb in ["take", "trick", "keep", "credit"]:
			if not await _act(verb):
				return
		_check(game.panel == "serial_refusal", "Очный отказ " + id)
		if id == "bereg":
			_press(0)
			if not await _assembly():
				return
			if not await _act("credit"):
				return
		else:
			game._close()
		_check(story.campaign.reputation.count() == i + 1, "Выдан отказ " + id)
	_check(game.panel == "reputation_final", "Конец 20/20")
	_check(story.campaign.reputation.won(), "Двадцать поселений через реальных людей")
	_check(story.campaign.reputation.win_scene().settlement == "bereg", "Личный отказ после собрания")
	_press(0)
	_check(story.campaign.progress.ending == "" and game.mode == "play", "После титула мир открыт")
	serial._articles()
	serial._relations()
	serial.journal()
	game._close()
	print("За мой счёт · пройдены все 20 поселений с тремя очевидцами, пять проходных и два заседания")


func _landmarks() -> void:
	var nav = serial.nav
	var begin: Vector3 = game.player.global_position
	for id in ["kickpark", "ferris"]:
		var at: Vector3 = world._address_point(id)
		_check(world.BROD_MAP.has(id) and at.is_finite() and at.distance_to(world.PLACES[id][1]) < 1.6,
			"На карте есть подход к " + id)
	for stop: String in nav.RETURN_GATE:
		var gate: String = nav.RETURN_GATE[stop]
		var door: Vector3 = nav.waypoint(gate)
		var scene := {"site": gate, "name": gate, "public": true, "stop": stop}
		game.player.global_position = door + Vector3(float(nav.GATE_BEND[gate]), 0, -15.)
		var bend: Vector3 = nav.marker(scene, true).at
		_check(bend.distance_to(door) > 10., "Путь огибает завод " + gate)
		game.player.global_position = bend
		_check(nav.marker(scene, true).at == door, "Поворот ведёт к воротам " + gate)
		game.player.global_position = door
		var next := {"site": "kunis_hall", "name": "Мэрия", "public": true, "stop": "bereg_station"}
		_check(nav.marker(next, true).at == bend, "Выход за проходную " + gate)
	game.player.global_position = begin


func _assembly() -> bool:
	for round_id in 2:
		for i in 5:
			await _visit()
			if not str(game.context).begins_with("brewery_"):
				_check(false, "Не найдена проходная " + str(serial._scene()))
				return false
			game._act()
			_check(game.panel == "brewery", "Доступна проходная")
			game._close()
		await _visit()
		if game.context != "kunis_hall":
			_check(false, "Мэрия недоступна " + str(serial._scene()) + " " + game.context)
			return false
		game._act()
		_check(game.panel == "mayor", "Мэрия открыта")
		_press(round_id)
		game._close()
	_check(world.mayor.state.betrayed and world.mayor.state.office_holder == "hero", "Мэрский кабинет у Артёма")
	return true


func _connections() -> void:
	var nav = serial.nav
	var begin: Vector3 = game.player.global_position
	var goals := []
	for id: String in Tour.NEWS:
		goals.append({"site": "town.%s.stop" % id, "stop": id + "_station"})
	var landing: Vector3 = nav.waypoint("island_landing")
	_check(landing.distance_to(nav.stops.advokatura_pier) < 16., "Адвокат встречает у трапа парома")
	goals.append({"site": "island_landing", "stop": "advokatura_pier"})
	goals.append({"site": "banquet_desk", "stop": "brod_pier"})
	goals.append({"site": "platform", "stop": "zavodskoe_rail_station"})
	for start: String in nav.stops:
		for scene: Dictionary in goals:
			game.player.global_position = nav.stops[start]
			var destination: Vector3 = nav.waypoint(scene.site)
			var visited := {}
			while true:
				var hop: Dictionary = nav.next_stop(scene, true)
				if hop.is_empty():
					var left := destination.distance_to(game.player.global_position)
					_check(left < 500, "Нет пути %s → %s, ещё %d м" % [start, scene.stop, int(left)])
					break
				var key := str(hop.from) + "/" + str(hop.to)
				if visited.has(key):
					_check(false, "Маршрут зациклен " + start + " → " + str(scene.stop))
					break
				visited[key] = true
				_check(nav.target_hop(scene, str(hop.from)) == str(hop.to), "На остановке дают нужный билет")
				var offer: Dictionary = nav.tickets.next_trip(str(hop.from), str(hop.to), int(story.absolute_minute))
				_check(not offer.is_empty(), "Нет рейса " + key)
				game.player.global_position = nav.stops[hop.to]
	game.player.global_position = begin
	print("За мой счёт · %d маршрутов между остановками, пристанями и вокзалами" % (nav.stops.size() * goals.size()))

