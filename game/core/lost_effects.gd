extends RefCounted

const BAG := preload("res://props/lost_effects/fishers_satchel.glb")
const PHOTO := preload("res://props/lost_effects/pike.jpg")
const CAN := preload("res://props/lost_effects/yard_cat_can.glb")
const Reach := preload("res://core/interaction_reach.gd")
const OWNER := "mikhailych"
const PURSE_WALLET := "fishers_satchel_cash"
const AMOUNT := 240
const OLYA_LINE := "Это моя. В первую пятницу микрофон всё катался по столу. Подпёрла банкой. Концерт спасла, грушу допить забыла."

var world
var game
var state: Dictionary
var satchel: Node3D
var seat_camera: Camera3D
var yard_can: Node3D
var yard_camera: Camera3D
var counter_can: Node3D
var inspecting_yard := false

func _init(district) -> void:
	world = district
	game = district.game
	state = game.dinner.state.get_or_add("lost_effects", {
		"bag": "seat", "seen": false, "due": -1, "memory": 0,
		"can": "yard", "olya_told": false, "confessed": false,
	})
	game.dinner.state.wallets.get_or_add(PURSE_WALLET, AMOUNT)
	_install_can()

func hook_bus(real_seat: Node3D, route: String) -> void:
	if route != "regional_loop" or state.bag != "seat" or not is_instance_valid(real_seat):
		if is_instance_valid(satchel):
			if is_instance_valid(seat_camera) and seat_camera.current:
				game.camera.make_current()
			satchel.visible = false
		return
	if is_instance_valid(satchel) and satchel.get_parent() == real_seat:
		satchel.visible = true
		return
	satchel = BAG.instantiate()
	satchel.name = "БарсеткаЗаСпинкой"
	real_seat.add_child(satchel)
	satchel.position = Vector3(0.18, 0.01, 0.38)
	satchel.rotation.y = 0.42
	seat_camera = Camera3D.new()
	seat_camera.near = 0.025
	seat_camera.fov = 59
	real_seat.add_child(seat_camera)
	seat_camera.position = Vector3(0.59, 0.48, 0.66)
	seat_camera.look_at(satchel.global_position + Vector3.UP * 0.12)
	var light := OmniLight3D.new()
	light.light_energy = 0.52
	light.omni_range = 1.35
	light.omni_attenuation = 0.6
	light.light_color = Color("#ffe2bf")
	seat_camera.add_child(light)

func bus_action() -> bool:
	if not world.transport.riding() or not is_instance_valid(satchel) or not satchel.visible or state.bag != "seat":
		return false
	if not seat_camera.current:
		seat_camera.make_current()
		game.hud.message("За спинкой поблёскивает латунный замок. E — рассмотреть барсетку.")
		return true
	state.seen = true
	game._save()
	_contents()
	return true

func bus_hint() -> String:
	if is_instance_valid(satchel) and satchel.visible and state.bag == "seat":
		return "E · Рассмотреть барсетку   F · Встать" if seat_camera.current else "E · Заглянуть за сиденье   F · Выйти на остановке"
	return ""

func stand_up() -> bool:
	if is_instance_valid(seat_camera) and seat_camera.current:
		game.camera.make_current()
		return true
	return false

func _contents() -> void:
	var rows: Array = []
	if state.bag == "seat":
		rows = [["Взять и разыскать владельца", _take], ["Передать водителю по билету", _to_driver],
			["Оставить 240 ₽ себе", _keep], ["Положить обратно", _back]]
	elif state.bag == "hero":
		rows = [["Отметить адрес из квитанции", _pin_owner], ["Оставить 240 ₽ себе", _keep], ["Убрать", game._close]]
	else:
		rows = [["Закрыть", game._close]]
	game._open("purse_contents", "ЛИЧНЫЕ ВЕЩИ", "Щука поперёк синего таза",
		"На обороте: «Три кило ровно. Весам верить». Квитанция № 17: ремонт безмена, Орлов И. М.\n%s. %s" % [_owner().address, "В боковом кармане — 240 ₽." if state.bag in ["seat", "hero"] else "Копия снимка в Чёртофоне."], rows)
	var image := TextureRect.new()
	image.texture = PHOTO
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.custom_minimum_size = Vector2(250, 190)
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	game.hud.add_panel_content(image)

func _back() -> void:
	stand_up()
	game._close()

func _take() -> void:
	if state.bag != "seat":
		return
	stand_up()
	state.bag = "hero"
	if is_instance_valid(satchel):
		satchel.hide()
	game._close()
	game.hud.message("Квитанция и снимок сохранены в Чёртофоне: «Бюро находок».")
	game._save()

func _pin_owner() -> void:
	if state.bag != "hero":
		return
	var owner := _owner()
	world.state.person_destination = {"home": owner.home_id, "name": owner.address, "person": OWNER, "purpose": "found_purse"}
	game._close()
	game.hud.message("Адрес Орлова отмечен. Дома его можно застать после 21:00.")
	game._save()

func owner_marker() -> Dictionary:
	if world.state.get("person_destination", {}).get("purpose") != "found_purse":
		return {}
	if state.bag != "hero":
		world.state.erase("person_destination")
		return {}
	var owner := _owner()
	return {"name": str(owner.address), "at": world.regions.home(str(owner.home_id))}

func _keep() -> void:
	if state.bag not in ["seat", "hero"]:
		return
	if not world.friday.campaign.ledger.transfer(PURSE_WALLET, "hero", AMOUNT, "kept_found_cash"):
		return
	stand_up()
	state.bag = "kept"
	if is_instance_valid(satchel):
		satchel.hide()
	game._close()
	game.hud.message("240 ₽ в кармане. Снимок щуки остался в телефоне.")
	game._save()

func _to_driver() -> void:
	if state.bag != "seat" or not world.transport.riding():
		return
	var ticket: Dictionary = world.transport.tickets.stage("hero", _now()).get("trip", {})
	if ticket.get("route") != "regional_loop":
		return
	stand_up()
	state.bag = "driver"
	state.due = int(ticket.arrive) + 30
	state.claim_ticket = {"route": str(ticket.route), "depart": int(ticket.depart), "to": str(ticket.to)}
	if is_instance_valid(satchel):
		satchel.hide()
	game._close()
	game.hud.message("Водитель взял барсетку и записал твоё имя на талоне находок № 17.")
	game._save()

func add_house_row(rows: Array, home_id: String) -> void:
	if not state.seen or str(_owner().home_id) != home_id or world.friday.population.at(_now(), OWNER).activity != "home":
		return
	rows.insert(0, ["Позвать Илью Михайловича · про щуку", _owner_panel])

func _owner_panel() -> void:
	var line := "На фотографии щука поперёк синего таза? Моя. Жена говорит: взвесь без таза. А зачем хороший результат портить?"
	var rows: Array = []
	match str(state.bag):
		"hero":
			rows.append(["Вернуть барсетку с деньгами", _to_owner])
		"kept":
			if bool(state.confessed):
				line = "За снимок спасибо. А двести сорок я помню. Как и ты, надеюсь."
			else:
				rows.append(["Признаться, что забрал деньги", _confess])
		"owner":
			line = "Опять взвесил этот таз. Кило двести. Договорились жене не говорить?" if int(state.memory) > 0 else "Спасибо, Артём. Я уж весь автобус в уме перевернул."
		"driver":
			line = "Диспетчер пока не звонил. Оставлю ему свой номер ещё раз."
	rows.append(["Попрощаться", game._close])
	game._open("purse_owner", _owner().address, "Илья Михайлович Орлов", line, rows)

func _to_owner() -> void:
	if state.bag != "hero" or not world.friday.campaign.ledger.transfer(PURSE_WALLET, OWNER, AMOUNT, "returned_found_cash"):
		return
	state.bag = "owner"
	state.due = _now() + 60
	state.returned_by = "hero"
	game._save()
	_owner_panel()

func _confess() -> void:
	if state.bag != "kept" or state.confessed:
		return
	state.confessed = true
	state.due = _now() + 60
	game._save()
	_owner_panel()

func advance() -> void:
	if int(state.due) < 0 or _now() < int(state.due) or int(state.memory) > 0:
		return
	if state.bag == "driver":
		if not world.friday.campaign.ledger.transfer(PURSE_WALLET, OWNER, AMOUNT, "delivered_found_cash"):
			return
		state.bag = "owner"
		state.returned_by = "driver"
	var kind := "found_purse_confessed" if state.confessed else "found_purse_returned"
	state.memory = world.friday.population.observe(kind, str(_owner().home_id), _now(), [OWNER],
		{"finder": "hero", "source": str(state.get("returned_by", "hero")), "amount": AMOUNT})
	state.due = -1
	game._save()

func journal() -> void:
	var lines: Array[String] = []
	var rows: Array = []
	if state.seen:
		var statuses := {"seat":"Осталась за спинкой в междугородней маршрутке.", "hero":"Ищу Орлова по адресу на квитанции.",
			"driver":"Водитель принял барсетку. Остался талон № 17.", "kept":"240 ₽ забрал себе.", "owner":"Барсетка и 240 ₽ снова у Орлова."}
		lines.append("Барсетка № 17. " + str(statuses[state.bag]))
		if state.bag != "seat":
			rows.append(["Фотография и квитанция", _contents])
		if int(state.memory) > 0:
			lines.append("Орлов запомнил разговор о деньгах." if state.confessed else "Орлов знает, кто нашёл фотографию.")
	if state.can != "yard":
		lines.append("Грушевая «Кошка». " + ("Оля подпирала ею микрофон в первую пятницу клуба." if state.olya_told else "На донышке фломастером: «О. М., пятница»." ))
	rows.append(["Убрать телефон", game._close])
	game._open("found_journal", "ЧЁРТОФОН", "Бюро находок", "\n\n".join(lines), rows)

func _owner() -> Dictionary:
	return world.friday.population.people[OWNER]

func _now() -> int:
	return floori(world.friday.absolute_minute)

func _install_can() -> void:
	var frontage: Node3D = world.friday.rooms.get_node_or_null("Polnoch")
	if not is_instance_valid(frontage):
		return
	var parapet := StaticBody3D.new()
	parapet.name = "ClubYardParapet"
	frontage.add_child(parapet)
	parapet.position = Vector3(4.86, 0.0, -3.33)
	var block := BoxMesh.new()
	block.size = Vector3(1.65, 0.68, 0.43)
	var slab := MeshInstance3D.new()
	slab.mesh = block
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color("#978979")
	surface.roughness = 0.98
	slab.material_override = surface
	parapet.add_child(slab)
	slab.position.y = block.size.y / 2.0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = block.size
	collider.shape = shape
	collider.position = slab.position
	parapet.add_child(collider)
	var sconce := OmniLight3D.new()
	sconce.position = Vector3(-0.53, 1.68, 0.57)
	sconce.light_color = Color("#ffd4a5")
	sconce.light_energy = 1.55
	sconce.omni_range = 2.75
	sconce.omni_attenuation = 0.70
	parapet.add_child(sconce)
	var lamp := MeshInstance3D.new()
	var shade := SphereMesh.new()
	shade.radius = 0.077
	shade.height = 0.13
	shade.radial_segments = 12
	shade.rings = 6
	lamp.mesh = shade
	var bulb := StandardMaterial3D.new()
	bulb.emission_enabled = true
	bulb.emission = sconce.light_color
	bulb.albedo_color = sconce.light_color
	lamp.material_override = bulb
	parapet.add_child(lamp)
	lamp.position = sconce.position + Vector3(0,0,0.18)
	yard_can = CAN.instantiate()
	parapet.add_child(yard_can)
	yard_can.position = Vector3(0.23, block.size.y, -0.04)
	yard_can.rotation.y = PI
	yard_can.visible = state.can == "yard"
	yard_camera = Camera3D.new()
	yard_camera.near = 0.025
	yard_camera.fov = 44
	parapet.add_child(yard_camera)
	yard_camera.position = Vector3(0.15, 0.88, -0.47)
	yard_camera.look_at(yard_can.global_position + Vector3.UP * 0.067)
	counter_can = CAN.instantiate()
	world.friday.rooms.add_child(counter_can)
	counter_can.global_position = world.friday.rooms.point("club", "cashier") + Vector3(-0.03, 1.17, -0.72)
	counter_can.rotation.y = -0.15
	counter_can.visible = state.can == "olya"

func near_can() -> bool:
	if not is_instance_valid(yard_can) or not yard_can.visible or state.can != "yard":
		return false
	var target := Vector3(yard_can.global_position.x, game.player.position.y, yard_can.global_position.z)
	return game.player.position.distance_to(target) < 1.5 and absf(game.player.position.y - yard_can.global_position.y) < 1.2 and Reach.clear(game.get_world_3d(), game.player.position, target)

func view_can() -> void:
	if not near_can():
		return
	if not yard_camera.current:
		yard_camera.make_current()
		inspecting_yard = true
		game.hud.message("На банке кот с прищуром. E — взять, Esc — отойти.")
		return
	state.can = "hero"
	restore_yard_camera()
	yard_can.hide()
	game._close()
	game.hud.message("«Кошка», грушевая. На донышке: «О. М., пятница». Спросить Олю в клубе?")
	game._save()

func restore_yard_camera() -> bool:
	if not inspecting_yard:
		return false
	inspecting_yard = false
	game.camera.make_current()
	return true

func ask_olya() -> void:
	if state.can != "hero":
		return
	var first: bool = not state.olya_told
	state.olya_told = true
	if first:
		world.friday.population.observe("club_first_friday", "club", _now(), ["olya"], {"item":"yard_cat_can"})
	game.sound.speak("olya_yard_cat")
	game._open("yard_cat_olya", "ПОЛНОЧЬ", "Оля", OLYA_LINE, [
		["Отдать Оле на память", _give_can], ["Оставить себе", game._close]])
	game._save()

func _give_can() -> void:
	if state.can != "hero" or not state.olya_told:
		return
	state.can = "olya"
	game._close()
	if is_instance_valid(counter_can):
		counter_can.show()
	game.hud.message("Оля поставила банку на стойку рядом с кассой.")
	game._save()

func dispose() -> void:
	if is_instance_valid(counter_can):
		counter_can.queue_free()
	restore_yard_camera()
	stand_up()
	if is_instance_valid(yard_can) and is_instance_valid(yard_can.get_parent()):
		yard_can.get_parent().queue_free()
