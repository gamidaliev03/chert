extends RefCounted

const Vehicle := preload("res://core/rotor_vehicle.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Solids := preload("res://world/prop_solids.gd")
const PILOT := "plyos.198"
const PREFIX := "rotor_"
const RENT := 1800
const LATE_FEE := 480
const LOAN_MINUTES := 240
const PAD_OFFSET := Vector3(20, 0, -22)
const PAD_HALF := 7.0
const PILOT_POST := Vector3(-5.55, 0, 4.55)

var district
var game
var story
var state: Dictionary
var site: Node3D
var vehicle: Vehicle
var pilot: Node3D
var paints := {}
var pad_at := Vector3.INF


func _init(world) -> void:
	district = world
	game = world.game
	story = world.friday
	state = game.dinner.state.get_or_add("rotor_play", {})
	state.get_or_add("contract", {})
	state.get_or_add("pose", {})
	state.get_or_add("riding", false)
	state.get_or_add("balance", 0)
	var yard: Vector3 = district.regions.site("employer_plyos")
	if not yard.is_finite():
		return
	_build(yard + PAD_OFFSET)
	vehicle = Vehicle.new()
	vehicle.name = "Mayak"
	site.add_child(vehicle)
	vehicle.restore(state.pose, pad_at + Vector3.UP * .07)
	if riding():
		_board_player()


func riding() -> bool:
	return is_instance_valid(vehicle) and bool(state.riding) and not state.contract.is_empty() and story.room.is_empty()


func retire() -> void:
	if is_instance_valid(vehicle):
		vehicle.collision_layer = 0
		vehicle.hide()


func update(delta: float) -> void:
	if not is_instance_valid(vehicle):
		return
	vehicle.animate(delta, riding())
	_sync_pilot()
	var contract: Dictionary = state.contract
	if not contract.is_empty() and not contract.overdue and _minute() >= int(contract.due):
		contract.overdue = true
		_remember("rotor_overdue", {"due": contract.due, "kind": contract.kind})
		game.hud.message("Пилот ждал вертолёт к сроку. Ключи пока у тебя.")
		game._save()
	if bool(state.riding) and not story.room.is_empty():
		state.riding = false
		vehicle.restore({}, pad_at + Vector3.UP * .07)
		state.pose = vehicle.snapshot()
		game.player.show()
		_remember("rotor_interrupted", {})
		game._save()


func step(delta: float) -> void:
	if not riding():
		return
	var demand := Vector3(Input.get_axis("move_right", "move_left"), Input.get_axis("run", "jump"),
		Input.get_axis("move_back", "move_forward"))
	var at := vehicle.global_position
	vehicle.pilot_step(delta, demand, district.regions.height_at(at.x, at.z))
	state.pose = vehicle.snapshot()
	if not state.contract.flew and altitude() > .85:
		state.contract.flew = true
	game.player.global_position = vehicle.global_position + Vector3.UP * .62
	game.player.heading = vehicle.rotation.y
	game.player.stop()


func camera_anchor() -> Vector3:
	return vehicle.global_position + Vector3(0, 1.72, -.42).rotated(Vector3.UP, vehicle.rotation.y)


func altitude() -> float:
	var at := vehicle.global_position
	return maxf(0.0, at.y - maxf(Vehicle.SEA, district.regions.height_at(at.x, at.z)))


func spot() -> String:
	if not is_instance_valid(vehicle) or not story.room.is_empty() or game.driving:
		return ""
	if riding():
		return "rotor_flying"
	var at: Vector3 = game.player.global_position
	var post := pad_at + PILOT_POST
	var space: World3D = game.get_world_3d()
	if is_instance_valid(pilot) and at.distance_squared_to(post) < 2.35 * 2.35 and Reach.clear(space, at, post):
		return "rotor_pilot"
	var parked := vehicle.global_position
	if state.contract.is_empty() or at.distance_squared_to(parked) >= 2.9 * 2.9:
		return ""
	if vehicle.stable() and Reach.clear(space, at, parked):
		return "rotor_board"
	return ""


func prompt(key: String) -> String:
	match key:
		"rotor_pilot":
			return "E · Дежурный пилот"
		"rotor_board":
			return "F / E · Сесть в «Маяк»"
		"rotor_flying":
			return "Пробел / Shift · высота %d м\nСтрелки · полёт     F · выход" % roundi(altitude())
	return ""


func interact(key: String) -> bool:
	if key != spot():
		return false
	if key == "rotor_pilot":
		_panel()
		return true
	return transport()


func transport() -> bool:
	if not riding() and (game.player.seated or district.in_transit() or story.conflict.active()):
		return false
	var key := spot()
	if key == "rotor_flying":
		if not vehicle.stable():
			game.hud.message("Сядь на ровное место и остановись. В воздухе дверь закрыта.")
			return true
		var exit := vehicle.safe_exit()
		if not exit.is_finite():
			game.hud.message("Возле двери нет места. Переставь вертолёт.")
			return true
		state.riding = false
		game.player.global_position = exit
		game.player.show()
		game.player.stop()
		game.reset_camera = true
		game.hud.message("Ключи можно вернуть пилоту." if _parked_at_home() else "«Маяк» остался на карте. Ключи у тебя.")
		game._save()
		return true
	if key != "rotor_board":
		return false
	state.riding = true
	_board_player()
	game.sound.effect("door")
	game.hud.message("Пробел — взлёт, Shift — снижение. Стрелки меняют курс и скорость.")
	game._save()
	return true


func marker() -> Dictionary:
	if not is_instance_valid(vehicle):
		return {}
	if state.contract.is_empty():
		return {"name": "Вертолётная площадка «Маяк»", "at": pad_at} if bool(state.get("tracked", false)) else {}
	if riding() or _parked_at_home():
		return {"name": "Вернуть «Маяк» к площадке" if riding() else "Вернуть ключ пилоту", "at": pad_at}
	return {"name": "Где остался «Маяк»", "at": vehicle.global_position}


func track() -> void:
	state.tracked = true
	game._close()
	game._save()


func telemetry() -> Dictionary:
	if not is_instance_valid(vehicle):
		return {}
	var at := vehicle.global_position
	return {"at": [at.x, at.y, at.z], "pad": [pad_at.x, pad_at.y, pad_at.z], "riding": riding(),
		"height": altitude(), "speed": vehicle.speed, "grounded": vehicle.on_ground(),
		"due": state.contract.get("due", 0), "overdue": state.contract.get("overdue", false),
		"kind": state.contract.get("kind", ""), "balance": state.balance}


func _board_player() -> void:
	game.player.hide()
	game.player.stop()
	game.player.global_position = vehicle.global_position + Vector3.UP * .62
	game.player.heading = vehicle.rotation.y
	game.reset_camera = true


func _panel() -> void:
	var resident: Dictionary = story.population.people[PILOT]
	var line := "Двухместный «Маяк» на площадке. Прокат на четыре игровых часа. Можно одолжить, если обещаешь сам привезти ключ и машину."
	var rows: Array = []
	var active: Dictionary = state.contract
	if not active.is_empty():
		line = "В журнале твоя подпись. Срок %s." % _clock(int(active.due))
		if active.overdue:
			line += " Уже просрочено. Я записал, что ключ не вернулся вовремя."
		if _parked_at_home():
			if active.overdue:
				rows.append(["Сдать ключи и оплатить просрочку · %d ₽" % LATE_FEE, _return_keys.bind(true)])
				rows.append(["Сдать ключи, записать долг", _return_keys.bind(false)])
			else:
				rows.append(["Сдать ключи и закрыть прокат", _return_keys.bind(false)])
		else:
			line += " Вертолёта на площадке нет. Его место отмечено, садись и привози обратно."
	elif int(state.balance) > 0:
		line = "Ты вернул ключ, но остался счёт за просрочку. Пока он открыт, новый полёт не запишу."
		rows.append(["Оплатить счёт · %d ₽" % int(state.balance), _pay_balance])
	elif _open():
		if state.has("last_return"):
			line += " Последний возврат у меня с подписью."
		rows.append(["Одолжить под обещание до %s" % _clock(_minute() + LOAN_MINUTES), _borrow.bind(false)])
		rows.append(["Взять напрокат · %d ₽" % RENT, _borrow.bind(true)])
	else:
		line = "Площадка открывается в 08:00. Ключи выдаю до 20:00."
	rows.append(["Отойти", game._close])
	game._open("rotor_shop", "ПЛОЩАДКА ПЕРЕВАЛА", str(resident.name), line, rows)


func _borrow(paid: bool) -> void:
	if spot() != "rotor_pilot" or not state.contract.is_empty() or int(state.balance) != 0 or not _open():
		return
	if paid and not story.campaign.ledger.transfer("hero", PILOT, RENT, "mayak_rent"):
		game.hud.message("Не хватает денег на прокат.")
		return
	var now := _minute()
	state.contract = {"kind": "rent" if paid else "promise", "since": now, "due": now + LOAN_MINUTES,
		"overdue": false, "flew": false}
	_remember("rotor_issued", {"kind": state.contract.kind, "due": state.contract.due})
	game._close()
	game.hud.message("Ключи у тебя. Подойди к кабине и нажми F.")
	game._save()


func _return_keys(pay_late: bool) -> void:
	if spot() != "rotor_pilot" or state.contract.is_empty() or not _parked_at_home():
		return
	var late: bool = state.contract.overdue
	if late and pay_late and not story.campaign.ledger.transfer("hero", PILOT, LATE_FEE, "mayak_late_fee"):
		game.hud.message("Просрочку сейчас нечем оплатить. Можно записать счёт.")
		return
	if late and not pay_late:
		state.balance = LATE_FEE
	state.last_return = {"minute": _minute(), "overdue": late, "flew": state.contract.flew}
	_remember("rotor_returned", state.last_return)
	state.contract = {}
	state.erase("tracked")
	game._close()
	game.hud.message("Пилот принял ключи и расписался в журнале.")
	game._save()


func _pay_balance() -> void:
	if spot() != "rotor_pilot" or int(state.balance) <= 0:
		return
	if story.campaign.ledger.transfer("hero", PILOT, int(state.balance), "mayak_debt_paid"):
		state.balance = 0
		_remember("rotor_debt_paid", {})
		game._close()
		game.hud.message("Пилот закрыл счёт.")
		game._save()
	else:
		game.hud.message("На счёт не хватает денег.")


func _parked_at_home() -> bool:
	var diff := vehicle.global_position - pad_at
	return Vector2(diff.x, diff.z).length() < 4.65 and vehicle.stable()


func _open() -> bool:
	var hour := posmod(_minute(), 1440)
	return hour >= 480 and hour < 1200


func _minute() -> int:
	return int(story.absolute_minute)


func _clock(minute: int) -> String:
	var clock := posmod(minute, 1440)
	var day := "сегодня" if minute / 1440 == _minute() / 1440 else "завтра"
	return "%02d:%02d %s" % [clock / 60, clock % 60, day]


func _remember(kind: String, details: Dictionary) -> void:
	story.population.observe(kind, "plyos_mayak", _minute(), [PILOT], details)


func _sync_pilot() -> void:
	var player_at: Vector3 = game.player.global_position
	var unavailable: bool = story.conflict != null and story.conflict.covers(PILOT)
	if unavailable:
		return
	if not story.room.is_empty() or player_at.distance_squared_to(pad_at) > 48.0 * 48.0:
		if is_instance_valid(pilot):
			pilot.hide()
			pilot.queue_free()
			pilot = null
		return
	if not is_instance_valid(story.street_people):
		return
	if not is_instance_valid(pilot):
		pilot = story.street_people.create_resident(story.population.people[PILOT])
		pilot.reparent(site, false)
		pilot.global_position = pad_at + PILOT_POST
		pilot.rotation.y = PI
		pilot.call("hold", "keys")
	story.street_people.withdraw([PILOT])


func _build(center: Vector3) -> void:
	site = Node3D.new()
	site.name = "MayakHelipad"
	district.regions.add_child(site)
	pad_at = center
	for x in [-PAD_HALF, 0.0, PAD_HALF]:
		for z in [-PAD_HALF, 0.0, PAD_HALF]:
			pad_at.y = maxf(pad_at.y, district.regions.height_at(center.x + x, center.z + z))
	pad_at.y += .045
	site.global_position = pad_at
	var pavement := Color("#546064")
	var stripe := Color("#f0d89c")
	_block(Vector3(0, -.35, 0), Vector3(14, .70, 14), pavement, true)
	for side in [-1, 1]:
		_block(Vector3(side * 1.19, .006, 0), Vector3(.34, .012, 3.2), stripe)
	_block(Vector3(0, .006, 0), Vector3(2.25, .012, .34), stripe)
	for n in range(16):
		var angle := float(n) * TAU / 16.0
		var mark := _block(Vector3(cos(angle) * 5.95, .007, sin(angle) * 5.95), Vector3(.81, .014, .13), stripe)
		mark.rotation.y = -angle - PI / 2.0
	var beacon := StandardMaterial3D.new()
	beacon.albedo_color = Color("#eeb25e")
	beacon.emission_enabled = true
	beacon.emission = beacon.albedo_color
	beacon.emission_energy_multiplier = .78
	for x in [-6.65, 6.65]:
		for z in [-6.65, 6.65]:
			var housing := _block(Vector3(x, .055, z), Vector3(.21, .11, .21), beacon.albedo_color)
			housing.material_override = beacon
	var ramp_floor: float = district.regions.height_at(center.x, center.z + 12)
	var rise := pad_at.y - ramp_floor
	var access := _block(Vector3(0, -.09 - rise / 2.0, 9.5), Vector3(4.0, .18, 5.05), pavement)
	access.rotation.x = atan2(rise, 5.0)
	var ramp_body := StaticBody3D.new()
	access.add_child(ramp_body)
	Solids.box(ramp_body, Vector3.ZERO, Vector3(4.0, .18, 5.05))
	for x in [-6.1, -3.35]:
		_block(Vector3(x, .67, 2.7), Vector3(.10, 1.34, .1), Color("#58544a"))
	_block(Vector3(-4.72, 1.60, 2.7), Vector3(3.15, .75, .08), Color("#403832"))
	var sign := Label3D.new()
	sign.text = "МАЯК\nПЛОЩАДКА ПЕРЕВАЛА"
	sign.position = Vector3(-4.72, 1.60, 2.747)
	sign.font_size = 29
	sign.pixel_size = .0048
	sign.outline_size = 6
	sign.modulate = stripe
	site.add_child(sign)
	var mast := _block(Vector3(6.3,1.35,-6.0), Vector3(.085,2.7,.085), Color("#b1b7af"))
	_block(mast.position + Vector3(.38,1.14,0), Vector3(.78,.22,.22), Color("#be683b"))


func _block(at: Vector3, size: Vector3, color: Color, solid := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.mesh = mesh
	if not paints.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = .89
		paints[color] = paint
	item.material_override = paints[color]
	item.position = at
	site.add_child(item)
	if solid:
		var body := StaticBody3D.new()
		item.add_child(body)
		Solids.box(body, Vector3.ZERO, size)
	return item
