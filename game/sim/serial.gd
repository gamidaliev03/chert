extends RefCounted

const Story := preload("res://sim/serial_scenes.gd")
const Campaign := preload("res://sim/campaign.gd")
const Week := preload("res://sim/first_week.gd")
const Missions := preload("res://sim/regional_missions.gd")
const Population := preload("res://sim/population.gd")
const Routine := preload("res://sim/routine.gd")
const Ledger := preload("res://sim/ledger.gd")
const Finale := preload("res://sim/serial_finale.gd")
const JOBS := {
	"depot": "depot", "linen": "linen", "fish": "fish", "flowers": "m08",
	"music": "m10", "garage": "m09", "island": "m11",
}
const STIPEND := 20000
const COMMON := "passenger_fund"
const NAMES := Story.ACTOR_NAMES

var data: Dictionary
var state: Dictionary
var campaign: Campaign
var week: Week
var missions: Missions
var ledger: Ledger
var population: Population
var last_line := ""


func _init(active: Campaign, first_week: Week, regional: Missions) -> void:
	campaign = active
	week = first_week
	missions = regional
	population = first_week.population
	ledger = campaign.ledger
	state = campaign.state
	data = state.get_or_add("serial", {
		"version": 1, "phase": "invite", "history": [], "flags": {}, "trust": {},
		"selected": "", "route_steps": {}, "cases": {}, "ending": "", "result": {},
		"standing": 0, "revision": 0, "claims": [], "relations": [], "fund_history": [],
		"route_help": true, "tracked": true, "outings": [], "acquaintances": {},
	})
	state.wallets.get_or_add("depot_union", 40000)
	state.wallets.get_or_add("couriers_brod", 1800)
	for id: String in JOBS:
		state.wallets.get_or_add("stamp_" + id, STIPEND)


func stamp() -> String:
	# Old button callbacks are invalid across a scene change, including a
	# trip to the journal and back to the same address on a different job.
	return "%s/%s/%d" % [data.phase, data.selected, int(data.revision)]


func chapter() -> int:
	return mini(Story.CHAPTERS.size(), data.history.size() + 1)


func title() -> String:
	if data.phase == "route" and Story.ROUTES.has(data.selected):
		return str(Story.ROUTES[data.selected][0])
	return str(Story.CHAPTERS[chapter() - 1])


func now() -> int:
	return int(state.get("minute", Campaign.FIRST_DEADLINE))


func cash() -> int:
	return ledger.balance("hero")


func fund() -> int:
	return ledger.balance(COMMON)


func diverted() -> int:
	var withheld := 0
	for entry: Dictionary in data.cases.values():
		withheld += int(entry.pocket)
	return withheld


func prepared() -> bool:
	var p := campaign.progress
	return p.resources.size() >= 3 and p.region_count >= 3 and p.missions.has("m06") and int(p.reputation) >= 60


func trusted() -> bool:
	return int(data.trust.get("valentina", 0)) > 0 and int(data.trust.get("rita", 0)) >= 0 and data.flags.get("ticket") == "front"


func task_free() -> bool:
	return state.get("world_play", {}).get("task", {}).is_empty()


func rita_can_lend() -> bool:
	if ledger.balance("rita") < 500 or Routine.new(state).refuses_credit():
		return false
	for contract: Dictionary in state.contracts.values():
		if contract.lender == "rita" and contract.borrower == "hero" and contract.closed == "":
			return false
	return true


func arrived(at: String, kind: String) -> bool:
	return missions.transport.arrived_at("hero", at, kind, Campaign.FIRST_DEADLINE)


func route_ids() -> Array:
	var result := []
	for id: String in Story.ROUTES:
		if not data.cases.has(id):
			result.append(id)
	return result


func select_route(id: String) -> bool:
	if data.phase not in ["route", "done"] or not route_ids().has(id):
		return false
	data.phase = "route"
	data.selected = id
	data.tracked = true
	_changed()
	return true


func suspend_postgame_job() -> bool:
	if data.ending == "" or data.phase != "route":
		return false
	data.phase = "done"
	data.selected = ""
	_changed()
	return true


func target() -> Dictionary:
	if data.phase == "reckoning":
		return Finale.target(self)
	return Story.target(self)


func hint() -> String:
	if data.phase == "done":
		return "Чёртофон · карта и новые дела"
	if data.phase == "deliver" and data.flags.get("delivery") == "rush":
		var left := int(data.flags.deadline) - now()
		if left > 0:
			return "«Хлеб» · премия ещё %d мин" % left
	if data.phase == "posters":
		return "Афиши %d/3 · %s" % [int(data.flags.posted), target().name]
	return str(target().get("objective", ""))


func brief() -> Dictionary:
	var next := target()
	return {"chapter": chapter(), "total": Story.CHAPTERS.size(), "title": title(),
		"objective": hint(), "standing": int(data.standing), "ending": str(data.ending),
		"speaker": next.get("speaker", ""), "phase": data.phase, "site": next.get("site", ""),
		"selected": data.selected, "cases": data.cases.size(), "fund": fund(),
		"tracked": bool(data.tracked), "posters": int(data.flags.get("posted", 0))}


func menu() -> Dictionary:
	if data.phase == "reckoning":
		return Finale.scene(self)
	return Story.scene(self)


func can_act(key: String, verb: String) -> bool:
	if key != stamp() or campaign.progress.intro != "passed" or campaign.progress.ending != "":
		return false
	if data.phase in ["done", "deliver", "posters"]:
		return false
	for row: Array in menu().rows:
		if row[0] == verb:
			return true
	return false


func act(key: String, verb: String) -> bool:
	last_line = ""
	if not can_act(key, verb):
		return false
	var ok := false
	match str(data.phase):
		"invite", "list", "crane", "load", "split", "car":
			ok = _first(verb)
		"chairs", "report", "home":
			ok = _local(verb)
		"route":
			ok = _journey(verb)
		"reveal", "pickup", "reckoning", "cashier", "table", "horn", "shore":
			ok = Finale.act(self, verb)
	if ok:
		_changed()
	elif last_line.is_empty():
		last_line = "Условия изменились. Поговори с ними ещё раз."
	return ok


func _first(verb: String) -> bool:
	var f: Dictionary = data.flags
	var w: Dictionary = week.state
	match str(data.phase):
		"invite":
			_meet("taxi_stand", ["sanya", "driver_kostya"])
			f.invitation = verb
			var charged := verb == "collect" and ledger.transfer("sanya", "hero", 500, "brod_passage_reserved")
			f.sanya_paid = charged
			campaign.use_resource("sanya", "recording")
			campaign.complete_mission("m03", "passengers")
			if charged:
				trust("sanya", -1, "Артём первым взял с Санька 500 ₽ за бесплатные проводы.")
				finish("list", verb, "Санёк отдал 500 ₽ и попросил первое место у окна.", 12)
			else:
				finish("list", verb, "Санёк записал твои слова про бесплатную прогулку.", 4)
		"list":
			_meet("food_court", ["rita", "lekha"])
			if verb == "borrow":
				var id := ledger.issue("rita", "hero", "neighbor", 500, now(), {"site": "food_court"})
				if id.is_empty():
					return false
				f.rita_contract = id
				population.observe("neighbor_lent", "food_court", now(), ["rita"], {"contract": id})
			campaign.use_resource("rita", "passenger_list")
			var status := "Занял у Риты 500 ₽ и взял ведомость." if verb == "borrow" else "Рита доверила тебе ведомость."
			finish("crane", verb, status + " Ей нужен оттиск звезды.", 8 if verb == "borrow" else 1)
		"crane":
			if w.items.magnet.holder == "fairground" and not week.act("fairground", "take_magnet"):
				return false
			f.crane = verb
			trust("varya", 2 if verb == "sweep" else 1, "Артём оставил на списке пассажиров оттиск старой ярмарочной звезды.")
			campaign.apply("meet", "varya")
			campaign.use_resource("varya", "crane")
			finish("load", verb, "Тётя Варя дала магнит за уборку." if verb == "sweep" else "Нашёл магнит в звёздочке со старой ярмарки.", 2)
		"load":
			if w.favor_done:
				week.advance(now())
				campaign.complete_mission("m04", "shared_work")
				finish("split", "receipt", "Заказ у лавки уже принят.", 2)
			else:
				if not task_free():
					return false
				f.delivery = verb
				f.deadline = now() + 48
				data.phase = "deliver"
				last_line = "Жёлтая вывеска «Хлеб» напротив ТЦ. Время пошло." if verb == "rush" else "Передай посуду в лавку через дорогу."
		"split":
			if not w.promised_shares.has("favor") and not week.act("food_court", "company_share", verb):
				return false
			var kept: bool = w.promised_shares.favor == "keep_rita_share"
			f.rita_short = kept
			if kept:
				trust("rita", -4, "Артём оставил себе 400 ₽ Риты за разгрузку.")
			else:
				trust("rita", 3, "Артём до копейки поделил оплату за разгрузку.")
			campaign.apply("meet", "lekha")
			campaign.use_resource("lekha", "cargo")
			finish("car", str(w.promised_shares.favor), "Ты забрал 800 ₽. Рите ничего не осталось." if kept else "За разгрузку все получили по 400 ₽.", 15 if kept else 1)
		"car":
			if verb == "borrow_car" and not week.act("taxi_stand", "take_car", "borrow"):
				return false
			f.advert = verb
			f.posted = 0
			f.wheel = false
			f.start = now()
			campaign.use_resource("driver_kostya", "posters")
			data.phase = "posters"
			last_line = "Ключи в кармане. Машина стоит у ТЦ. Ищи флажки на дороге." if verb == "borrow_car" else "Покажи афишу в трёх отмеченных местах Садовой."
	return true


# Delivery and the three paper drops are completed by world events, never by
# opening the journal or dismissing an interaction panel.
func delivery_received() -> bool:
	if data.phase != "deliver" or not week.state.favor_done:
		return false
	var speedy: bool = data.flags.get("delivery") == "rush"
	var bonus: bool = speedy and now() <= int(data.flags.deadline) and ledger.transfer("couriers_brod", "hero", 300, "parcel_rush")
	data.flags.rush_bonus = bonus
	week.advance(now())
	campaign.complete_mission("m04", "shared_work")
	var line := "Коробку приняли. Вернись за расчётом."
	if bonus:
		line = "Успел. 300 ₽ за скорость. Забери свою долю у Риты."
	elif speedy:
		line = "Премия ушла. За разгрузку всё равно дадут 1 200 ₽."
	finish("split", "express" if bonus else "delivery", line, 2)
	_changed()
	return true


func post(index: int, driving: bool, witness := "") -> bool:
	if data.phase != "posters" or int(data.flags.posted) != index or index < 0 or index >= 3:
		return false
	if witness in Story.POSTERS[index][3]:
		var lines := ["На афише Артёма был нарисован катер. По размеру скорее ледокол.",
			"Артём показал афишу собственных проводов под окнами начальника.",
			"Артём звал на катер всех с остановки. Один автобус ушёл пустым."]
		trust(witness, 1, lines[index])
	data.flags.wheel = bool(data.flags.wheel) or driving
	data.flags.posted = index + 1
	if index < 2:
		last_line = "Афиши · %d/3. Дальше — %s." % [index + 1, Story.POSTERS[index + 1][1].to_lower()]
	else:
		campaign.complete_mission("m05", "advertised")
		if data.flags.wheel:
			ledger.transfer("couriers_brod", "hero", 250, "poster_run")
		finish("chairs", str(data.flags.advert), "Три афиши на месте. Костя вернул 250 ₽ за бензин." if data.flags.wheel else "Весь маршрут пешком. Костя сохранил бензин.", 3)
	_changed()
	return true


func _local(verb: String) -> bool:
	var f: Dictionary = data.flags
	match str(data.phase):
		"chairs":
			campaign.apply("meet", "timur")
			campaign.use_resource("timur", "folding_chairs")
			var borrowed := verb == "pocket"
			if ledger.balance("timur") < 5000:
				# An unrelated restaurant visit can already have emptied his till.
				finish("report", "work", "У Тимура пустая касса. Стулья отправил с попуткой.", 1)
				return true
			if borrowed:
				var id := ledger.issue("timur", "hero", "business", 5000, now(), {"site": "brod_market"})
				if id.is_empty():
					return false
				f.timur_contract = id
				trust("timur", -2, "Артём взял 5 000 ₽ Тимура под доставку стульев.")
			else:
				ledger.transfer("timur", "loaders", 5000, "deliver_seats")
				trust("timur", 2, "Артём отдал деньги за доставку грузчикам на рынке.")
			finish("report", verb, "Аванс у тебя. По договору вернёшь Тимуру 5 500 ₽." if borrowed else "Грузчики получили деньги. Участковый просит зайти.", 12 if borrowed else 1)
		"report":
			# An explanation about the party must not manufacture a missing
			# cargo report or sign an unrelated statement from a shop case.
			f.explanation = {"place": "precinct", "officer": "officer_lavrin", "minute": now(), "mode": verb,
				"named": ["lekha", "rita", "sanya", "driver_kostya"] if verb == "name_everyone" else []}
			campaign.complete_mission("m06", "shifted_cost" if verb == "name_everyone" else "statement")
			f.report = verb
			var reveal := verb == "name_everyone"
			var note := "Артём назвал себя организатором выдуманных учений."
			if reveal:
				note = "Артём сдал список всех своих участковому."
			elif verb == "silent":
				note = "Артём попросил второй бланк и так ничего не написал."
			trust("officer_lavrin", -2 if reveal else (0 if verb == "silent" else 1), note)
			finish("home", verb, "Лаврин переписал четыре фамилии. Мама ждёт у подъезда." if reveal else "Лаврин убрал объяснение в стол. Мама ждёт у подъезда.", 15 if reveal else 4)
		"home":
			var helped := verb == "truth"
			f.honest = helped
			campaign.apply("meet", "valentina")
			campaign.use_resource("valentina", "invitation_book")
			if helped and missions.state.earrings in ["apartment", "hero", "pawnshop"]:
				var choices := {"apartment": "talk_earrings", "hero": "return_earrings", "pawnshop": "confess"}
				missions.act("apartment", choices[missions.state.earrings])
			if helped:
				trust("valentina", 3, "Артём честно рассказал маме о затее с катером.")
			else:
				trust("valentina", -2, "Артём спрятал от мамы список пассажиров.")
			if not deposit("depot_union", 40000, "Касса взаимопомощи"):
				return false
			var text := "В кассе 40 000 ₽. Собери три печати в любом порядке."
			finish("route", verb, text, 2 if helped else 10)
			data.selected = "linen"
	return true


func _journey(verb: String) -> bool:
	var id := str(data.selected)
	var m: Dictionary = missions.state
	var step := ""
	var pocket := false
	var text := ""
	match verb:
		"linen_take":
			step = "linen_find"
			text = "Рядом с магазином остывают после бани. Проверь скамейку."
		"towel", "banner":
			data.flags.cloth = verb
			step = "linen_return"
			text = "Свёрток под мышкой. Возвращайся к бане."
		"flowers_take":
			if m.bouquet == "zhenya" and not missions.act("greenhouse", "take_bouquet"):
				return false
			step = "flowers_hotel"
			text = "Женя ждёт отметку гостиницы Куниса."
		"music_take":
			if m.records == "record_store":
				missions.act("record_store", "pickup_records")
			step = "music_club"
			text = "Оля у клуба. Неси запись, пока не включили рекламу."
		"garage_search", "garage_bus":
			if int(m.garage_since) < 0:
				missions.act("garage", "garage_arrange")
			step = "garage_return" if verb == "garage_bus" else "garage_stop"
			text = "Водитель опознал тебя и отдал сумку. Загляни в карман." if verb == "garage_bus" else "Осмотри остановку междугороднего автобуса."
		"garage_pick":
			step = "garage_return"
			text = "Вези сумку Петровичу."
		"depot_ride", "play_print", "depot_short":
			pocket = verb == "depot_short"
			text = "Продал лишний корешок." if pocket else "В ведомости нашлась фамилия В. Зуевой."
		"linen_help", "linen_sell":
			pocket = verb == "linen_sell"
			text = "Бане пришлось выкупить свою же ткань." if pocket else "В бане снова есть полотенце и флаг."
			if data.flags.cloth == "banner" and not pocket:
				text = "Герб вернулся на флагшток. Полотенце пришлось искать всей сменой."
		"play_fish", "fish_soup":
			pocket = verb == "fish_soup"
			text = "Написал «уха», принёс один бульон." if pocket else "Михалыч принял улов и отложил лучшую рыбу маме."
		"flowers_account":
			text = "Букет оставил Оле, но в гостинице за него второй раз не взял."
		"flowers_deliver", "flowers_gift", "flowers_copy":
			pocket = verb == "flowers_gift" or (verb == "flowers_copy" and m.bouquet == "olya")
			if verb != "flowers_copy" and not missions.act("hotel", "gift_bouquet" if pocket else "deliver_bouquet"):
				last_line = "Касса гостиницы закрыта. Оля может принять цветы лично."
				return false
			text = "Чужой букет остался у Оли." if pocket else "Букет доставлен. Мама в списке гостей."
		"play_music", "music_ad":
			pocket = verb == "music_ad"
			if m.records == "hero":
				missions.act("club_bereg", "deliver_records")
			if m.club_ready and not campaign.progress.missions.has("m10"):
				missions.act("club_bereg", "free_club" if pocket else "host_club")
			text = "Вместо маминого голоса весь клуб пел про коня." if pocket else "Оля записала, как клуб подпевал твоей маме."
		"garage_honest", "garage_rent":
			pocket = verb == "garage_rent"
			text = "Петрович заплатил за хранение сумки." if pocket else "Петрович сможет забрать Валентину у подъезда."
			if data.ending != "" and not pocket:
				text = "Петрович отвёз забытую сумку Валентине."
			if not pocket:
				campaign.apply("meet", "petrovich")
				campaign.use_resource("petrovich", "ride_for_mother")
		"island_stamp", "island_sale", "island_bank", "island_walk":
			pocket = verb == "island_sale"
			if not campaign.progress.missions.has("m11"):
				missions.act("island_office", "sign_bank" if verb == "island_bank" else "consult")
			text = "Забрал копию кассы себе." if pocket else "Адвокат сверил, кто за кого платит."
			if verb == "island_bank":
				text = missions.last_line
		_:
			return false
	if not step.is_empty():
		data.route_steps[id] = step
		last_line = text
		return true
	return _seal(id, verb, text, pocket)


func _seal(id: String, verb: String, text: String, pocket: bool) -> bool:
	if data.cases.has(id):
		return false
	var witness := str(target().speaker)
	var followup: bool = data.ending != ""
	var sponsor := "stamp_" + id
	var total := STIPEND
	var cut := 5000 if pocket else 0
	if ledger.balance(sponsor) < total:
		return false
	var name := str(Story.ROUTES[id][1])
	if followup:
		ledger.transfer(sponsor, "depot_union", total - cut, "return_to_union")
	elif not deposit(sponsor, total - cut, name):
		return false
	if cut > 0:
		ledger.transfer(sponsor, "hero", cut, "organizer_" + id)
	campaign.apply("meet", witness)
	campaign.use_resource(witness, "stamp_" + id)
	campaign.complete_mission(str(JOBS[id]), "shifted_cost" if pocket else "deal")
	if not witness.is_empty():
		trust(witness, -2 if pocket else 2, ("Артём взял себе 5 000 ₽ за печать." if pocket else "Артём передал всю субсидию по назначению."), name)
	data.cases[id] = {"outcome": verb, "pocket": cut, "minute": now(), "person": witness}
	var entry := text
	if pocket:
		entry += " Из гранта взял 5 000 ₽."
	if followup:
		entry += " В кассу взаимопомощи вернул %s ₽." % Story.money(total - cut)
		data.outings.append({"title": title(), "minute": now(), "outcome": verb, "line": entry})
		last_line = entry
		data.phase = "done"
	else:
		entry += " Печать %d/3 · в кассу %s ₽." % [data.cases.size(), Story.money(total - cut)]
		finish("reveal" if data.cases.size() >= 3 else "route", verb, entry, 11 if pocket else 2)
	data.selected = str(route_ids()[0]) if data.phase == "route" else ""
	return true


func deposit(from: String, amount: int, label: String) -> bool:
	if not ledger.transfer(from, COMMON, amount, "passenger_grant"):
		return false
	data.fund_history.append({"label": label, "from": from, "amount": amount, "minute": now()})
	return true


func _meet(site: String, ids: Array) -> void:
	for person: String in ids:
		week.act(site, "meet", person)
		campaign.apply("meet", person)


func trust(who: String, change: int, line: String, address := "") -> void:
	var new_value := int(data.trust.get(who, 0)) + change
	data.trust[who] = new_value
	var next := target()
	var location := str(next.get("site", "brod_pier"))
	var details := {"person": who, "address": str(next.get("name", "Пирс")) if address.is_empty() else address,
		"line": line, "chapter": chapter()}
	var kind := "party_trick" if change < 0 else ("party_favor" if change > 0 else "party_news")
	var event := population.observe(kind, location, now(), [who], details)
	data.relations.append({"id": who, "event": event, "minute": now(), "change": change, "line": line})
	if new_value <= -3:
		campaign.record_distrust(who, line, who)


func finish(next: String, outcome: String, text: String, points: int) -> void:
	data.standing = clampi(int(data.standing) + points, 0, 100)
	data.history.append({"chapter": chapter(), "title": title(), "outcome": outcome, "line": text,
		"minute": now(), "standing": int(data.standing)})
	data.phase = next
	last_line = text


func _changed() -> void:
	data.revision = int(data.revision) + 1
