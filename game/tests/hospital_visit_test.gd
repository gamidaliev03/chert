extends SceneTree

const Main := preload("res://core/main.tscn")
const Slot := preload("res://core/slot.gd")
const Roster := preload("res://sim/hospital_roster.gd")

class TestSlot extends Slot:
	var stored: Dictionary
	func write(data: Dictionary) -> bool:
		stored = data.duplicate(true)
		revision += 1
		return true
	func load_latest() -> Dictionary:
		return stored

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game := Main.instantiate()
	var slot := TestSlot.new()
	game.slot = slot
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	var friday = game.friday
	friday.started = true
	friday.hygiene.hurt(59)
	friday.room = ""
	game.player.position = friday.rooms.door("hospital") + Vector3.BACK * .8
	_check(friday.target(game.player.position) == "door_hospital", "Уличная дверь больницы доступна")
	friday.interact("door_hospital")
	await create_timer(.45).timeout
	friday.hospital.update()
	_check(friday.room == "hospital" and friday.hospital.staff.has(Roster.doctor(int(friday.absolute_minute))), "Дежурный на месте")
	game.player.position = friday.rooms.point("hospital", "registration")
	game._refresh_context()
	game._act()
	_check(game.panel == "hospital_desk", "Кнопка действия открывает стойку")
	friday.hospital._register()
	game.player.position = friday.rooms.point("hospital", "doctor") + Vector3.LEFT * 1.15
	game._refresh_context()
	game._act()
	_check(game.panel == "hospital_doctor", "Место осмотра отвечает")
	var now: int = int(friday.absolute_minute)
	friday.hospital._examine()
	_check(friday.hygiene.body.hp == 76 and int(friday.absolute_minute) == now + 15, "Осмотр восстанавливает здоровье за 15 минут")
	friday.hospital._observation()
	game._close()
	game._save()
	game.sound.ambience(false)
	await create_timer(.15).timeout
	game.queue_free()
	await process_frame
	game = Main.instantiate()
	game.slot = slot
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._resume()
	friday = game.friday
	friday.hospital._observation()
	var visit: Dictionary = friday.hospital.state.visits[0]
	var charges := 0
	for receipt: Dictionary in game.dinner.state.transfers:
		if receipt.purpose == "hospital_observation_1":
			charges += 1
	_check(visit.paid == 260 and charges == 1 and friday.hygiene.body.hp == 100, "Загрузка сохраняет квитанцию и блокирует повторное списание")
	_check(int(visit.memory) > 0 and friday.population.state.region_memories.has(visit.doctor), "Дежурный помнит осмотр")
	friday.interact("leave_room")
	await create_timer(.45).timeout
	_check(friday.room.is_empty() and int(visit.left) >= now, "Выход закрывает талон")
	friday.hygiene.hurt(100)
	friday.advance(.02)
	_check(friday.room == "hospital" and friday.hospital.state.visits.back().reason == "collapse" and friday.hygiene.body.hp > 0, "Потеря сознания приводит в приёмное отделение")
	game.sound.ambience(false)
	await create_timer(.2).timeout
	game.queue_free()
	await process_frame
	await create_timer(.2).timeout
	if failures == 0:
		print("Hospital: entrance, shift, visit, recovery, reload, single charge, discharge and emergency passed.")
	quit(failures)

func _check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)
