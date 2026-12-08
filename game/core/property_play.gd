extends RefCounted

const Catalog := preload("res://world/estate/catalog.gd")
const Registry := preload("res://sim/property_registry.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "estate:"
var world
var game
var story
var registry: Registry
var _last_signs := {}
var _lamp_minutes := {}
var _entry_seen := ""
var _open_id := ""
var _door_instance := 0


func _init(district) -> void:
	world = district
	game = world.game
	story = world.friday
	registry = Registry.new(world.shared, story.campaign.ledger)


func advance() -> void:
	var feet: Vector3 = game.player.global_position
	for id: String in Catalog.DATA:
		var h = world.regions.estates.house(id)
		if h == null:
			continue
		var owned := registry.key(id)
		var sign_state: String = "%d:%s" % [h.get_instance_id(), owned]
		if _last_signs.get(id, "") != sign_state:
			h.set_owned(owned)
			_last_signs[id] = sign_state
		var now := int(story.absolute_minute)
		var lamp_state := Vector2i(h.get_instance_id() % 2147483647, now)
		if _lamp_minutes.get(id, Vector2i(-1, -1)) != lamp_state:
			h.minute(now, owned)
			_lamp_minutes[id] = lamp_state
		var visiting: bool = registry.records.viewing == id
		var outside: bool = not story.room.is_empty() or game.driving or world.in_transit()
		var is_inside: bool = h.inside(feet) and not outside
		if (owned or visiting) and is_inside and _open_id != id:
			_open_id = id
		if (visiting or _open_id == id) and (outside or feet.distance_to(h.anchor("sign")) > 27.0):
			if visiting:
				registry.records.viewing = ""
			if _open_id == id:
				h.lock_door(false)
				_open_id = ""
				_door_instance = 0
			_entry_seen = ""
			if visiting:
				game._save()
			continue
		if (
			visiting
			and _entry_seen == id
			and not is_inside
			and feet.distance_to(h.anchor("sign")) < 2.0
		):
			registry.records.viewing = ""
			_open_id = ""
			_door_instance = 0
			_entry_seen = ""
			h.lock_door(false)
			game._save()
		elif visiting or _open_id == id:
			if visiting:
				_open_id = id
			if _door_instance != h.get_instance_id():
				h.lock_door(true)
				_door_instance = h.get_instance_id()
			if is_inside:
				_entry_seen = id
	# A long-distance ride can unload the parcel before its tick.
	var preview := str(registry.records.viewing)
	if (
		not preview.is_empty()
		and world.regions.estates.house(preview) == null
		and feet.distance_to(world.regions.site("estate_" + preview)) > 32.0
	):
		registry.records.viewing = ""
		_entry_seen = ""
		_open_id = ""
		_door_instance = 0
		game._save()


func spot() -> String:
	if game.driving or world.in_transit() or not story.room.is_empty():
		return ""
	var feet: Vector3 = game.player.global_position
	for id: String in Catalog.DATA:
		var h = world.regions.estates.house(id)
		if h == null:
			continue
		if h.inside(feet):
			if not registry.key(id) and registry.records.viewing != id:
				continue
			var best := 1.38
			var choice := ""
			for where: String in ["paper", "bed"]:
				if where == "bed" and not registry.key(id):
					continue
				var target: Vector3 = h.anchor(where)
				var dist := feet.distance_to(target)
				if dist < best and Reach.clear(game.get_world_3d(), feet, target):
					choice = where
					best = dist
			if choice != "":
				return PREFIX + id + ":" + choice
		else:
			var sign_at: Vector3 = h.anchor("sign")
			if feet.distance_to(sign_at) < 1.85 and Reach.clear(game.get_world_3d(), feet, sign_at):
				return PREFIX + id + ":sign"
	return ""


func prompt(action: String) -> String:
	var a := action.split(":")
	if a.size() != 3:
		return ""
	if a[2] == "paper":
		return "E   ·   Документы на жильё"
	if a[2] == "bed":
		return "E   ·   Своя кровать"
	return "E   ·   Мои ключи" if registry.key(a[1]) else "E   ·   Объявление о продаже"


func interact(action: String) -> bool:
	if action != spot():
		return false
	var a := action.split(":")
	var id := str(a[1])
	var info: Dictionary = Catalog.DATA[id]
	var revision := registry.version(id)
	var rows: Array = []
	var text := str(info.copy)
	match str(a[2]):
		"sign":
			rows.append(
				[
					"Открыть своим ключом" if registry.key(id) else "Взять ключ на осмотр",
					_unlock.bind(id)
				]
			)
			text += (
				"\n"
				+ (
					"У тебя есть ключ."
					if registry.key(id)
					else "Цена %d ₽. Войди и найди документы на столе." % int(info.price)
				)
			)
		"paper":
			if registry.key(id):
				rows.append(
					[
						"Оформить обратную продажу  ·  %d ₽" % Catalog.buyback(id),
						_confirm_sale.bind(id, revision)
					]
				)
				text = "Договор на твоё имя. Агентство выкупает объект за 70% покупной цены. Ключ передаётся вместе с жильём."
			else:
				rows.append(
					["Подписать и заплатить %d ₽" % int(info.price), _buy.bind(id, revision)]
				)
				text = (
					"Договор купли-продажи. Объект свободен. Цена %d ₽. У тебя %d ₽. После оплаты получишь постоянный ключ."
					% [int(info.price), registry.bank.balance("hero")]
				)
		"bed":
			rows.append(["Спать до 08:00", _sleep.bind(id)])
			text = "Окно занавешено. Можно лечь с 18:00 до 05:59. Пока ты спишь, идут сроки долгов и проходит время."
	rows.append(["Отойти", game._close])
	game._open("estate", str(info.address), str(info.title), text, rows)
	return true


func _at(id: String, action: String) -> bool:
	return spot() == PREFIX + id + ":" + action


func _unlock(id: String) -> void:
	if not _at(id, "sign"):
		return
	if not registry.key(id):
		registry.records.viewing = id
		_entry_seen = ""
	_open_id = id
	var h = world.regions.estates.house(id)
	h.lock_door(true)
	_door_instance = h.get_instance_id()
	game._close()
	game.hud.message(
		(
			"Ключ повернулся. Входи."
			if registry.key(id)
			else "Дверь открыта для осмотра. Договор лежит внутри."
		)
	)
	game._save()


func _buy(id: String, revision: int) -> void:
	if not _at(id, "paper"):
		return
	var yes := registry.purchase(id, revision, int(story.absolute_minute))
	game._close()
	game.hud.message(
		(
			"Договор подписан. Ключ появился в Чёртофоне."
			if yes
			else "Оплата не прошла. Проверь остаток и договор."
		)
	)
	if yes:
		advance()
		game._save()


func _confirm_sale(id: String, revision: int) -> void:
	if not _at(id, "paper") or not registry.key(id) or registry.version(id) != revision:
		return
	game._open(
		"estate_resale",
		"ОБРАТНАЯ ПРОДАЖА",
		Catalog.DATA[id].title,
		(
			"На карту поступит %d ₽. После выхода постоянный ключ перестанет действовать."
			% Catalog.buyback(id)
		),
		[
			["Передать ключ и получить деньги", _sell.bind(id, revision)],
			["Сохранить жильё", game._close]
		]
	)


func _sell(id: String, revision: int) -> void:
	if not _at(id, "paper"):
		return
	var yes := registry.sell(id, revision)
	game._close()
	if yes:
		_entry_seen = id
		advance()
		game.hud.message("Деньги на карте. Постоянный ключ передан.")
		game._save()


func _sleep(id: String) -> void:
	if not _at(id, "bed") or not registry.key(id):
		return
	var now := int(story.absolute_minute)
	var hour := posmod(now, 1440)
	var morning := now - hour + 480 + (1440 if hour >= 480 else 0)
	game._close()
	if (hour >= 360 and hour < 1080) or int(registry.records.last_morning.get(id, -1)) >= morning:
		game.hud.message("Сейчас день. До восьми утра можно лечь после шести вечера.")
		return
	registry.records.last_morning[id] = morning
	story.absolute_minute = float(morning)
	story.advance(0.)
	if story.room.is_empty():
		game.hud.message("08:00. Проснулся у себя дома.")
	game._save()


func listings() -> void:
	var rows: Array = []
	for id: String in Catalog.DATA:
		var info: Dictionary = Catalog.DATA[id]
		var label: String = "мой ключ" if registry.key(id) else "%d ₽" % int(info.price)
		rows.append(["%s  ·  %s" % [info.title, label], _listing.bind(id)])
	rows.append(["Убрать телефон", game._close])
	game._open(
		"estate_market",
		"ЧЁРТОФОН",
		"Квартирный вопрос",
		"Объявления, твои ключи и адреса. Документы подписываются внутри при осмотре.",
		rows
	)


func _listing(id: String) -> void:
	var info: Dictionary = Catalog.DATA[id]
	var detail := (
		str(info.copy)
		+ "\n"
		+ (
			"Ключ на связке. Выкуп — %d ₽." % Catalog.buyback(id)
			if registry.key(id)
			else "Цена %d ₽." % int(info.price)
		)
	)
	game._open(
		"estate_listing",
		info.address,
		info.title,
		detail,
		[["Отметить подъезд", _pin.bind(id)], ["К списку", listings]]
	)


func _pin(id: String) -> void:
	registry.records.pin = id
	game._close()
	game._save()


func marker() -> Dictionary:
	var id := str(registry.records.pin)
	if not Catalog.DATA.has(id):
		return {}
	var at: Vector3 = world.regions.site("estate_" + id)
	if game.player.global_position.distance_to(at) < 2.:
		registry.records.pin = ""
		return {}
	return {"name": Catalog.DATA[id].address, "at": at}
