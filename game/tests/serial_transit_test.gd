extends "res://tests/serial_play_test.gd"

const Travel := preload("res://core/regional_transport.gd")
const Routine := preload("res://sim/routine.gd")
const ORIGIN := "brod_rail_station"
const ARRIVAL := "zavodskoe_rail_station"


func _run_episode() -> void:
	var train = world.transport
	var stop: Vector3 = world.regions.stop(ORIGIN)
	world.regions.follow(stop, true)
	game.player.global_position = stop
	story.absolute_minute += 1460.
	story._step_clock()
	await physics_frame
	await physics_frame
	_sites[ORIGIN] = stop
	_input_action("act")
	_check(game.panel == "regional_travel", "Расписание на платформе")
	if game.panel != "regional_travel":
		return
	_press(game.hud.choices.size() - 2)
	var water_before := float(story.hygiene.body.water)
	var cash := int(serial.rules.cash())
	_check(game.panel == "regional_buffet", "Открыт буфет")
	_press(0)
	_check(serial.rules.cash() == cash - Travel.WATER_PRICE, "Вода оплачена")
	_check(is_equal_approx(story.hygiene.body.water, water_before + 960.), "Запас воды пополнен")
	_press(game.hud.choices.size() - 1)
	_press(0)
	var ticket: Dictionary = train.tickets.stage("hero", story.absolute_minute)
	_check(not ticket.is_empty() and ticket.trip.to == ARRIVAL, "Билет на поезд")
	if ticket.is_empty():
		return
	if ticket.phase == "waiting":
		_press(0)
	_press(0)
	_check(train.riding() and not game.player.visual.visible, "Сели в поезд")
	var until := int(ticket.trip.arrive)
	var old_time := int(story.absolute_minute)
	_input_action("transport")
	_check(game.panel == "regional_passenger" and train.riding(), "Открыто окно поезда")
	_press(1)
	var food := int(story.week.state.food_minutes)
	_press(game.hud.choices.size() - 2)
	_check(int(story.week.state.food_minutes) > food, "Перекус в вагоне")
	_check(serial.rules.cash() == cash - Travel.WATER_PRICE - Travel.SANDWICH_PRICE - 75, "Стоимость проезда и буфета списана ровно раз")
	_press(game.hud.choices.size() - 1)
	_press(game.hud.choices.size() - 1)
	_check(train.riding() and int(story.absolute_minute) == old_time, "Можно ехать в реальном времени")
	_input_action("transport")
	_press(0)
	_check(int(story.absolute_minute) == until and story.read_minute == until, "Транспорт и мир синхронизированы")
	_check(train.riding() and train.displayed_phase == "arrived", "Двери открыты только после прибытия")
	await physics_frame
	await physics_frame
	_input_action("transport")
	_check(not train.riding() and game.player.visual.visible, "Герой вышел из вагона")
	_check(train.tickets.arrived_at("hero", ARRIVAL, "train"), "В журнале осталась поездка")
	_sites[ARRIVAL] = game.player.position
	var after := int(serial.rules.cash())
	train._serve(ORIGIN, str(ticket.trip.id), "water")
	train._arrive(str(ticket.trip.id))
	_check(serial.rules.cash() == after and int(story.absolute_minute) == until, "Старые кнопки недействительны")
	serial.rules.ledger.transfer("hero", "station", after, "travel_test")
	story.absolute_minute += Routine.FULL_WATER - 160.
	story._step_clock()
	train.panel(ARRIVAL)
	_press(game.hud.choices.size() - 2)
	_press(0)
	_check(story.hygiene.body.water >= 960 and serial.rules.cash() == 0, "Вода для пассажира без денег")
	print("В пути · посадка, буфет, сон, расписание, высадка, устаревшие кнопки и кулер")


func _input_action(name: String) -> void:
	game._refresh_context()
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	game._unhandled_input(event)

