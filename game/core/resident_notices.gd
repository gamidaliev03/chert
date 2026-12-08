extends "res://core/regional_errands.gd"

const BaseRules := preload("res://sim/regional_errands.gd")
const Shops := preload("res://world/trade_pavilions.gd")
const NOTICE_PREFIX := "notice/"
const ADDRESS_PREFIX := "notice_address:"


class DailyRules extends BaseRules:
	const MODES := ["delivery", "return", "sale"]
	const SHORTEST_SHIFT := 78
	const SHIFT_MARGIN := 42
	const HISTORY_LIMIT := 64
	const SUBJECTS := {
		"food": {"warm": "ящик бутылок с морсом", "cold": "коробка чайных сборов"},
		"water": {"warm": "запасные ремни для вёсел", "cold": "пакет чехлов для инвентаря"},
		"sport": {"warm": "сумка с номерами участников", "cold": "коробка креплений и ремней"},
		"craft": {"warm": "свёрток трафаретов", "cold": "ящик деревянных заготовок"},
		"show": {"warm": "пакет с афишами", "cold": "комплект билетных лент"},
		"trade": {"warm": "опечатанная коробка весовых гирь", "cold": "коробка запасных ценников"},
	}

	var board: Dictionary
	var addresses: Dictionary
	var last_scan_day := -1


	func _init(shared: Dictionary, people: Population, locations: Dictionary) -> void:
		super(shared, people)
		addresses = locations
		board = data.get_or_add("notice_board", {})
		board.get_or_add("postings", {})
		board.get_or_add("active", "")
		board.get_or_add("history", [])


	func ids() -> Array:
		var all := super.ids()
		all.append_array(board.postings.keys())
		return all


	func view(id: String, minute: int) -> Dictionary:
		if not id.begins_with(NOTICE_PREFIX):
			return super.view(id, minute)
		var post: Dictionary = board.postings.get(id, {})
		if post.is_empty():
			return {}
		var phase := str(post.phase)
		var at_recipient := phase == "deliver"
		var person := str(post.recipient if at_recipient else post.owner)
		var address: Dictionary = post.to if at_recipient else post.from
		var term := _deadline_label(int(post.get("due", post.accept_until)))
		var note := "Срок %s. Предмет «%s»." % [term, post.subject]
		var summary := "%s → %s" % [post.from.name, post.to.name]
		var caption := ""
		var options: Array = []
		var available := phase != "resolved"
		var prop := "receipt"
		match phase:
			"offer":
				available = minute >= int(post.opens) and minute <= int(post.accept_until)
				caption = "Объявление у «%s»" % str(post.from.name).trim_prefix("«").trim_suffix("»")
				var purpose := {"delivery": "Доставь вещь получателю.", "return": "Покажи вещь получателю и верни её мне.",
					"sale": "Отнеси заказ получателю и верни выручку."}
				note = "%s %s принимает у «%s». За работу %d ₽. Поручение можно взять до %s." % [
					purpose[post.mode], population.people[post.recipient].name, post.to.name, int(post.reward), term,
				]
				if not post.get("previous", "").is_empty():
					note = str(post.previous) + "\n" + note
				if available and (board.active == "" or board.active == id):
					options.append({"id": "accept", "label": "Взять «%s» и расписку" % post.subject})
				elif not available:
					note += "\nПриём поручений открыт с %s." % _deadline_label(int(post.opens))
				else:
					note += "\nСначала закончи поручение, которое уже взял."
			"deliver":
				caption = "Получатель у «%s»" % str(post.to.name).trim_prefix("«").trim_suffix("»")
				prop = str(post.prop)
				match str(post.mode):
					"sale":
						options.append({"id": "deliver", "label": "Сдать вещь и принять выручку %d ₽" % int(post.value)})
					"return":
						options.append({"id": "deliver", "label": "Сверить вещь с получателем и взять обратную расписку"})
					_:
						options.append({"id": "deliver", "label": "Передать вещь за %d ₽" % int(post.reward)})
				options.append({"id": "cancel", "label": "Отнести вещь обратно заказчику"})
			"return":
				caption = "Вернуть вещь заказчику"
				prop = str(post.prop)
				options.append({"id": "return", "label": "Передать вещь заказчику"})
				if post.get("overdue", false):
					note = "Срок истёк. Вознаграждение снято с расчёта. Вещь можно вернуть."
			"settle":
				caption = "Расчёт у заказчика"
				note = "Получатель подписал расписку на %d ₽. Расчёт у заказчика." % int(post.value)
				if post.get("overdue", false):
					note += " Срок прошёл, плата за доставку снята."
				options.append({"id": "handover", "label": "Вернуть заказчику выручку %d ₽" % int(post.value)})
				options.append({"id": "keep", "label": "Оставить себе %d ₽ выручки" % int(post.value)})
			"resolved":
				caption = "Расчёт закрыт"
				note = str(post.get("outcome_line", "Расчёт закрыт."))
		if available and phase != "offer" and not _open_address(address, minute):
			available = false
			options.clear()
			note += "\nАдрес закрыт. Приходи в рабочее время."
		return {"id": id, "title": post.title, "town": post.town, "phase": phase, "person": person,
			"anchor": ADDRESS_PREFIX + str(address.id), "offset": Vector2.ZERO, "caption": caption,
			"line": note, "options": options, "available": available, "prop": prop,
			"summary": summary, "started": phase != "offer"}


	func advance(minute: int) -> bool:
		var changed := super.advance(minute)
		var active_id := str(board.active)
		if board.postings.has(active_id):
			var active: Dictionary = board.postings[active_id]
			if not active.get("overdue", false) and minute >= int(active.due):
				_expire(active, minute)
				changed = true
		var today := floori(float(minute) / DAY)
		if today == last_scan_day:
			return changed
		last_scan_day = today
		for town: String in addresses:
			var id := NOTICE_PREFIX + town
			var old: Dictionary = board.postings.get(id, {})
			if not old.is_empty():
				if int(old.day) >= today or old.phase not in ["offer", "resolved"]:
					continue
				if today < int(old.get("next_day", 0)):
					continue
			var fresh := _select_notice(id, town, today)
			if fresh.is_empty():
				if old.get("phase", "") == "offer":
					board.postings.erase(id)
					if data.tracked == id:
						data.tracked = ""
					changed = true
				continue
			if old.get("phase", "") == "resolved":
				fresh.previous = old.outcome_line
			board.postings[id] = fresh
			changed = true
		return changed


	func act(id: String, phase: String, verb: String, minute: int) -> bool:
		if not id.begins_with(NOTICE_PREFIX):
			return super.act(id, phase, verb, minute)
		advance(minute)
		last_line = ""
		var post: Dictionary = board.postings.get(id, {})
		if post.is_empty() or phase != post.phase:
			return false
		if phase != "offer" and not _open_address(post.to if phase == "deliver" else post.from, minute):
			return false
		match verb:
			"accept":
				return _accept(post, minute) if phase == "offer" else false
			"deliver":
				return _deliver(post, minute) if phase == "deliver" else false
			"cancel":
				if phase != "deliver" or post.cargo.holder != "hero":
					return false
				post.phase = "return"
				post.cancelled = true
				last_line = "Вещь осталась у тебя. Заказчик ждёт её обратно."
				return true
			"return":
				return _return_cargo(post, minute) if phase == "return" else false
			"handover", "keep":
				return _settle(post, minute, verb == "keep") if phase == "settle" else false
		return false


	func track(id: String) -> bool:
		if not id.begins_with(NOTICE_PREFIX):
			return super.track(id)
		if not board.postings.has(id) or board.postings[id].phase == "resolved":
			return false
		data.tracked = id
		return true


	func cargo() -> String:
		var post: Dictionary = board.postings.get(board.active, {})
		if post.get("cargo", {}).get("holder", "") == "hero":
			return str(post.prop)
		if post.get("proceeds", {}).get("holder", "") == "hero" and post.get("phase", "") == "settle":
			return "receipt"
		return super.cargo()


	func journal(minute: int) -> Array:
		var result := super.journal(minute)
		for row: Dictionary in board.history:
			result.append(row.duplicate(true))
		return result


	func _select_notice(id: String, town: String, day: int) -> Dictionary:
		var venues: Array = addresses[town]
		var pairs: Array = []
		var weekday := 1 + posmod(4 + day, 7)
		var season := posmod(day, 32)
		for origin: Dictionary in venues:
			if not _works(origin, weekday, season):
				continue
			for destination: Dictionary in venues:
				if destination.id == origin.id or not _works(destination, weekday, season):
					continue
				var opens := maxi(int(origin.start), int(destination.start))
				var closes := mini(int(origin.end), int(destination.end))
				if closes - opens >= SHORTEST_SHIFT:
					pairs.append([origin, destination, opens, closes])
		if pairs.is_empty():
			return {}
		var digest := JSON.stringify([population.seed, town, day]).sha256_text()
		var picked: Array = pairs[digest.substr(0, 8).hex_to_int() % pairs.size()]
		var from: Dictionary = picked[0]
		var to: Dictionary = picked[1]
		var from_staff := population.venue_staff(town, str(from.id))
		var to_staff := population.venue_staff(town, str(to.id))
		var owner: String = from_staff[posmod(day, from_staff.size())]
		var recipient: String = to_staff[0] if to_staff[0] != owner else to_staff[1]
		var mode: String = MODES[posmod(town.hash() + day, MODES.size())]
		var tokens := {"delivery": "Доставка", "return": "Вещь с обратной распиской", "sale": "Доставка с расчётом"}
		var subject: Dictionary = SUBJECTS[from.family]
		var item := str(subject.cold if season in range(15, 25) else subject.warm)
		if mode == "return":
			item = "ключ от шкафа с инвентарём" if from.family != "show" else "ключ от щитовой у сцены"
		var bonus := 65 if bool(population.records[town].city) else 0
		var reward := 175 + bonus + 15 * int(digest.substr(15, 3).hex_to_int() % 9)
		var value := reward + 230 + 25 * int(digest.substr(8, 5).hex_to_int() % 9) if mode == "sale" else 0
		var token := "%s/%d" % [town, day]
		return {"id": id, "token": token, "town": town, "day": day, "mode": mode,
			"title": "%s · %s" % [tokens[mode], item.capitalize()], "subject": item,
			"phase": "offer", "from": from.duplicate(), "to": to.duplicate(), "owner": owner, "recipient": recipient,
			"reward": reward, "value": value, "opens": day * DAY + int(picked[2]), "closes": day * DAY + int(picked[3]),
			"accept_until": day * DAY + int(picked[3]) - SHIFT_MARGIN, "prop": "keys" if mode == "return" else "parcel"}


	func _works(address: Dictionary, weekday: int, season_day: int) -> bool:
		var weekdays: Array = address.days
		if not weekdays.is_empty() and not weekdays.any(func(day: Variant) -> bool: return int(day) == weekday):
			return false
		var seasons: Array = address.seasons
		if seasons.is_empty() or "all" in seasons:
			return true
		var season: String = ["summer", "autumn", "winter", "spring"][season_day / 8]
		return season in seasons or (season_day >= 28 and "late_spring" in seasons) \
			or (season_day >= 8 and season_day < 12 and "early_autumn" in seasons)


	func _open_address(address: Dictionary, minute: int) -> bool:
		var work_day := floori(float(minute) / DAY)
		var now := posmod(minute, DAY)
		return now >= int(address.start) and now < int(address.end) \
			and _works(address, 1 + posmod(4 + work_day, 7), posmod(work_day, 32))


	func _accept(post: Dictionary, minute: int) -> bool:
		if board.active != "" or minute < int(post.opens) or minute > int(post.accept_until):
			return false
		_wallet(str(post.owner))
		_wallet(str(post.recipient))
		if not ledger.transfer(post.owner, _pocket(post, "reward"), int(post.reward), _tag(post, "reserve")):
			last_line = "У заказчика не хватает денег на обещанный расчёт."
			return false
		board.active = post.id
		data.tracked = post.id
		post.phase = "deliver"
		post.due = mini(int(post.closes), minute + (165 if post.mode == "delivery" else 235))
		post.cargo = {"id": "parcel/" + str(post.token), "owner": post.owner, "holder": "hero"}
		post.proceeds = {"holder": "", "amount": 0}
		_observe(post, post.from, "notice_accepted", minute, [post.owner])
		last_line = "Вещь и расписка у тебя. Метка ведёт к получателю."
		return true


	func _deliver(post: Dictionary, minute: int) -> bool:
		if board.active != post.id or post.cargo.holder != "hero":
			return false
		if post.mode == "sale":
			if not ledger.transfer(post.recipient, _pocket(post, "proceeds"), int(post.value), _tag(post, "sale")):
				last_line = "Получатель не может оплатить вещь. Можно отнести её обратно."
				return false
			post.cargo.holder = post.recipient
			post.cargo.owner = post.recipient
			post.proceeds = {"holder": "hero", "amount": int(post.value)}
			post.phase = "settle"
			last_line = "Вещь принята. Выручка и расписка теперь у тебя."
		elif post.mode == "return":
			post.checked = true
			post.phase = "return"
			last_line = "Получатель поставил подпись и отдал вещь обратно. Верни её заказчику."
		else:
			if not _pay_reward(post, "hero"):
				return false
			post.cargo.holder = post.recipient
			post.cargo.owner = post.recipient
			last_line = "Получатель принял вещь. Плата поступила из резерва заказчика."
		_observe(post, post.to, "notice_delivered", minute, [post.recipient])
		if post.mode == "delivery":
			_resolve(post, "delivered", minute)
		return true


	func _return_cargo(post: Dictionary, minute: int) -> bool:
		if board.active != post.id or post.cargo.holder != "hero":
			return false
		var qualified: bool = post.get("checked", false) and not post.get("overdue", false)
		if not _pay_reward(post, "hero" if qualified else str(post.owner)):
			return false
		post.cargo.holder = post.owner
		last_line = "Вещь принята обратно. Оплата у тебя." if qualified else "Заказчик получил свою вещь обратно."
		_observe(post, post.from, "notice_returned", minute, [post.owner])
		_resolve(post, "returned" if qualified else ("expired" if post.get("overdue", false) else "cancelled"), minute)
		return true


	func _settle(post: Dictionary, minute: int, keep: bool) -> bool:
		if board.active != post.id or post.proceeds.holder != "hero":
			return false
		var amount := int(post.proceeds.amount)
		var box := _pocket(post, "proceeds")
		var reward_recipient := str(post.owner) if keep else "hero"
		if ledger.balance(box) != amount or not _has_reward_balance(post):
			return false
		var destination := "hero" if keep else str(post.owner)
		if not ledger.transfer(box, destination, amount, _tag(post, "keep" if keep else "handover")):
			return false
		_pay_reward(post, reward_recipient)
		post.proceeds.holder = destination
		last_line = "Выручку оставил себе. Заказчик видел расписку и запомнил, что расчёта не было." if keep else "Выручка передана заказчику."
		_observe(post, post.from, "notice_proceeds_kept" if keep else "notice_proceeds_returned", minute, [post.owner])
		_resolve(post, "kept" if keep else "proceeds_returned", minute)
		return true


	func _expire(post: Dictionary, minute: int) -> void:
		_pay_reward(post, str(post.owner))
		post.overdue = true
		if post.phase == "deliver":
			post.phase = "return"
		_observe(post, post.from, "notice_overdue", minute, [post.owner])


	func _resolve(post: Dictionary, outcome: String, minute: int) -> void:
		post.phase = "resolved"
		post.outcome = outcome
		post.next_day = maxi(int(post.day) + 1, floori(float(minute) / DAY) + 1)
		post.outcome_line = last_line
		board.active = ""
		if data.tracked == post.id:
			data.tracked = ""
		for kind in ["reward", "proceeds"]:
			var pocket := _pocket(post, kind)
			if ledger.balance(pocket) == 0:
				ledger.state.wallets.erase(pocket)
		board.history.push_front({"id": post.id, "instance": post.token, "title": post.title,
			"town": post.town, "status": outcome, "summary": post.outcome_line, "detail": post.outcome_line,
			"day": post.day, "due": post.next_day, "events": post.get("events", []).duplicate(true)})
		if board.history.size() > HISTORY_LIMIT:
			board.history.resize(HISTORY_LIMIT)


	func _pay_reward(post: Dictionary, recipient: String) -> bool:
		var pocket := _pocket(post, "reward")
		if post.get("reward_closed", false):
			return true
		if not ledger.transfer(pocket, recipient, int(post.reward), _tag(post, "reward" if recipient == "hero" else "refund")):
			return false
		post.reward_closed = true
		return true


	func _has_reward_balance(post: Dictionary) -> bool:
		return post.get("reward_closed", false) or ledger.balance(_pocket(post, "reward")) >= int(post.reward)


	func _wallet(id: String) -> void:
		ledger.state.wallets.get_or_add(id, int(population.people[id].wallet))


	func _pocket(post: Dictionary, kind: String) -> String:
		return "notice:%s:%s" % [str(post.token), kind]


	func _tag(post: Dictionary, verb: String) -> String:
		return "notice/%s/%s" % [str(post.token), verb]


	func _observe(post: Dictionary, address: Dictionary, kind: String, minute: int, witnesses: Array) -> void:
		var event := population.observe(kind, str(address.id), minute, witnesses, {"notice": post.token,
			"cargo": post.cargo.id, "holder": post.cargo.holder, "amount": int(post.proceeds.amount)})
		post.get_or_add("events", []).append({"kind": kind, "minute": minute, "place": address.id, "event": event})


	func _deadline_label(minute: int) -> String:
		var clock_minute := posmod(minute, DAY)
		return "%02d:%02d" % [clock_minute / 60, clock_minute % 60]


func _init(district) -> void:
	super(district)
	rules = DailyRules.new(game.dinner.state, story.population, _notice_addresses())


func _notice_addresses() -> Dictionary:
	var places := {}
	var entries: Array = world.venues.records.keys()
	entries.sort()
	for id: String in entries:
		var record: Dictionary = world.venues.records[id]
		var lot: Dictionary = world.venues.anchors.entry(id)
		if lot.is_empty() or lot.get("existing", false) or record.has("night_slot"):
			continue
		var business: Dictionary = record.schedule
		var opened := maxi(420, int(business.opens_minute))
		var closed := int(business.closes_minute)
		if closed <= int(business.opens_minute):
			closed = 1440
		var row := {"id": id, "name": str(record.name), "family": _family(str(record.kind)),
			"start": opened, "end": mini(closed, 1320), "days": business.iso_weekdays, "seasons": business.seasons}
		places.get_or_add(str(record.settlement_id), []).append(row)
	for town: String in Shops.ADDRESSES:
		var shop: Dictionary = Shops.ADDRESSES[town]
		if not world.regions.site("trade_" + town).is_finite():
			continue
		places.get_or_add(town, []).append({"id": "trade_" + town, "name": str(shop.name), "family": "trade",
			"start": int(shop.opens) * 60, "end": int(shop.closes) * 60, "days": [], "seasons": []})
	return places


func _family(kind: String) -> String:
	if kind in ["cafe", "diner", "eatery", "restaurant", "tea", "foraging", "fair"]:
		return "food"
	if kind in ["paddle", "surf", "fishing_pier", "swimming", "model_boat", "sauna"]:
		return "water"
	if kind in ["gym", "fitness", "climbing", "cycling", "skating", "skiing", "snowshoe", "volleyball", "balance"]:
		return "sport"
	if kind in ["craft", "pottery", "glass_art", "printmaking", "floristry", "mural", "workshop_game", "beach_art"]:
		return "craft"
	return "show"


func _anchor(key: String, offset: Vector2) -> Vector3:
	if not key.begins_with(ADDRESS_PREFIX):
		return super._anchor(key, offset)
	var site := key.trim_prefix(ADDRESS_PREFIX)
	var at := Vector3.INF
	if site.begins_with("trade_"):
		at = world.regions.site(site) + Vector3(3.3, 0, 4.5)
	else:
		var lot: Dictionary = world.venues.anchors.entry(site)
		if not lot.is_empty():
			var outward := Vector3(1.64, 0, 3.9).rotated(Vector3.UP, float(lot.yaw))
			at = Vector3(lot.door) + outward
	if at.is_finite():
		at.y = world.regions.height_at(at.x, at.z)
	return at
