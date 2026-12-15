extends RefCounted

const Sessions := preload("res://core/leisure_sessions.gd")
const Trading := preload("res://sim/venues.gd")
const Reputation := preload("res://sim/reputation.gd")
const Population := preload("res://sim/population.gd")
const Mayor := preload("res://sim/mayor.gd")
const Clock := preload("res://sim/world_clock.gd")
const LOCKER_GYM := "leisure_brod_podval"
const CATALOG := "res://world/data/author_leisure_places.json"
const NIGHT_CATALOG := "res://world/data/kunis_night_places.json"
const CASINO_HOST_AT := Vector3(-1.38, .04, -2.48)
const CLUB_PROGRAMMES := {
	"kunis_night_seryy_barkhat": {
		"title": "Дорога под фонарями", "bpm": 106, "notes": [52, 59, 62, 59, 55, 62, 64, 59],
		"paint": Color("#ffd598"),
	},
	"leisure_bereg_vecher": {
		"title": "Позднее окно", "bpm": 92, "notes": [50, 57, 60, 64, 53, 60, 57, 55],
		"paint": Color("#8fc5e0"),
	},
}

var game
var district
var sessions: Sessions
var schedule: Trading
var reputation: Reputation
var records := {}
var night_ids: Array[String] = []
var own_venues := {}
var talks := {}
var anchors
var visible_location := ""
var sign_minute := -1
var near_open := false
var near_barred := false
var activity_minute := -1
var feedback := ""
var night_host: Node3D
var night_host_venue := ""
var night_host_label: Label3D
var stage_dancers: Array[Node3D] = []
var stage_light: OmniLight3D
var stage_venue := ""
var stage_start := 0.0
var stage_note := -1


func _init(owner: Node, world: Node) -> void:
	game = owner
	district = world
	reputation = Reputation.new(game.dinner.state)
	var catalogue := _read_places(CATALOG) + _read_places(NIGHT_CATALOG)
	var converted := []
	for item: Dictionary in catalogue:
		var data: Dictionary = item.schedule
		var key: String = item.id
		records[key] = item
		if item.has("night_slot"):
			night_ids.append(key)
		reputation.register_site(item.settlement_id, key, item.name)
		var staff: Array = district.friday.population.venue_staff(item.settlement_id, key)
		if key in night_ids:
			staff = ["bereg.%03d" % (161 + int(item.night_slot))]
		if item.has("regulated_stock"):
			district.mayor.register_outlet(key, item.regulated_stock.goods)
		converted.append({
			"id": key, "settlement": item.settlement_id, "name": item.name, "kind":item.kind, "open": _time(data.opens_minute),
			"close": _time(data.closes_minute), "days": data.iso_weekdays, "seasons": data.seasons,
			"menu": [{"id": "entry", "name": "Вход", "price": int(item.entry_rub), "minutes": 2}], "staff": staff,
		})
	schedule = Trading.new(game.dinner.state, converted)
	for id in night_ids:
		var record: Dictionary = records[id]
		var host := str(schedule.catalog[id].staff[0])
		district.friday.population.assign_venue_host(host, id, record.host_name, record.host_role, schedule)
	own_venues = schedule.data.get_or_add("activities", {})
	sessions = Sessions.new(self)
	talks = schedule.data.get_or_add("local_talk", {})
	if ResourceLoader.exists("res://world/venue_anchors.gd"):
		anchors = load("res://world/venue_anchors.gd").new()
		district.add_child(anchors)
		anchors.configure(district.regions, catalogue)
		anchors.set_locker_weighted(bool(own_venues.get(LOCKER_GYM, {}).get("key_missing", false)))


func _read_places(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.get("places", []) if data is Dictionary else []


func advance() -> void:
	sessions.update()
	if not stage_venue.is_empty():
		_advance_show()
	var now := _minute()
	if now != activity_minute:
		activity_minute = now
		_check_promises(now)
		_spread_stories(now)


func barred(id: String) -> bool:
	return schedule.wire.barred(str(records.get(id,{}).get("kind","")))


func _without_ticket(id: String) -> bool:
	return str(own_venues.get(id,{}).get("pending","")).is_empty()


func _free_exit(id: String) -> bool:
	# Keep the doorway open until a player leaving the room is entirely
	# outside the hinge sweep, including when a save loads at the threshold.
	if sessions.inside(id):
		return true
	if not near_open and near_barred and visible_location==id:
		return false
	var lot: Dictionary = sessions.geometry.get(id,{})
	if lot.is_empty():
		return false
	var p: Vector3 = (game.player.position-Vector3(lot.door)).rotated(Vector3.UP,-float(lot.yaw))
	return absf(p.x)<1.45 and p.z > -1. and p.z < .54 and absf(p.y)<1.55


func update() -> void:
	if not is_instance_valid(anchors):
		return
	anchors.follow(game.player.position)
	var clock := _minute()
	var refused:=schedule.wire.infamous()
	for id in night_ids:
		if anchors.is_nearby(id):
			var open := not refused and schedule.is_open(id,clock)
			anchors.set_open(id, open or not _without_ticket(id) or _free_exit(id))
	var front: String = anchors.EXISTING_CLUB_ID
	if anchors.is_nearby(front):
		var omit:=not refused or not _without_ticket(front) or _free_exit(front)
		anchors.rope(front,not omit)
	var near: String = anchors.nearest(game.player.position, 6.0)
	_update_night_host(near, clock)
	if near.is_empty():
		visible_location=""
		return
	var locked := barred(near) and _without_ticket(near)
	var changed := near != visible_location or locked!=near_barred
	if not changed and _minute() == sign_minute and near_open == (not locked and schedule.is_open(near,clock) or not _without_ticket(near) or _free_exit(near)):
		return
	near_barred=locked
	visible_location = near
	sign_minute = _minute()
	var entry := schedule.description(near, _minute())
	if not entry.is_empty():
		var quote := schedule.quote(near, "entry", _minute())
		if anchors.has_method("update_sign"):
			anchors.update_sign(near, "Зуеву вход закрыт\n%s"%entry.hours if locked else "%s · %d ₽\n%s" % [
				"Открыто" if entry.open else "Закрыто", int(quote.get("price", 0)), entry.hours,
			])
		var should_open: bool = (bool(entry.open) and not locked) or _free_exit(near) or not _without_ticket(near)
		if changed or should_open != near_open:
			anchors.set_open(near, should_open)
			near_open = should_open


func _update_night_host(id: String, minute: int) -> void:
	if is_instance_valid(night_host_label):
		night_host_label.visible = sessions.inside(night_host_venue)
	if is_instance_valid(night_host) and district.conflict.opponent == night_host:
		return
	var show_host := id in night_ids and schedule.is_open(id, minute)
	if night_host_venue == id and is_instance_valid(night_host) and show_host:
		return
	if is_instance_valid(night_host):
		night_host.hide()
		night_host.queue_free()
	night_host = null
	night_host_label = null
	night_host_venue = ""
	if not show_host:
		return
	var lot: Dictionary = anchors.entry(id)
	var staff := str(schedule.description(id, minute).staff)
	if district.conflict.incidents.unavailable(staff):
		return
	var person: Dictionary = district.friday.population.people[staff]
	var first := str(person.name).get_slice(" ", 0)
	var look := "lida" if first in Population.FEMALE or str(records[id].host_role).ends_with("а") else "mikhail"
	var host_at := CASINO_HOST_AT if is_casino(id) else Vector3(-1.62, .04, -3.54)
	var at: Vector3 = lot.door + host_at.rotated(Vector3.UP, float(lot.yaw))
	night_host = game._actor(look, anchors, at, float(lot.yaw) + PI)
	night_host.set_meta("resident_id", staff)
	night_host_venue = id
	if is_casino(id):
		night_host_label = Label3D.new()
		night_host_label.text = "%s · крупье" % _host_first_name(id)
		night_host_label.position.y = 1.99
		night_host_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		night_host_label.font_size = 24
		night_host_label.pixel_size = .0042
		night_host_label.modulate = Color("#ffe6ae")
		night_host_label.visible = sessions.inside(id)
		night_host.add_child(night_host_label)


func is_casino(id: String) -> bool:
	return records.get(id, {}).get("kind", "") == "casino"


func physical_host_site(actor: Node3D) -> String:
	if not is_instance_valid(actor) or actor != night_host or night_host_venue.is_empty():
		return ""
	return night_host_venue


func host_received_guest(site: String, staff: String) -> bool:
	if not is_casino(site):
		return false
	var visit: Dictionary = own_venues.get(site, {})
	return visit.get("night_witness", "") == staff and int(visit.get("night_shift", -1)) == _night_shift(site)


func conflict_observers() -> Dictionary:
	if is_instance_valid(night_host) and night_host.is_visible_in_tree():
		return {str(night_host.get_meta("resident_id")): night_host}
	return {}


func _host_first_name(id: String) -> String:
	return str(records.get(id, {}).get("host_name", "Крупье")).get_slice(" ", 0)


func nearest(at: Vector3) -> String:
	if not is_instance_valid(anchors):
		return ""
	var play := sessions.near()
	if not play.is_empty():
		return play
	var foyer: String = anchors.nearest(at, 2.2, true)
	if not foyer.is_empty() and sessions.state.session.get("id") == foyer:
		return ""
	return foyer


func address(id: String) -> Vector3:
	return anchors.entry(id).get("point", Vector3.INF) if is_instance_valid(anchors) else Vector3.INF


func prompt(id: String) -> String:
	if sessions.near() == id:
		return sessions.prompt()
	var status := schedule.description(id, _minute())
	if status.is_empty():
		return ""
	if barred(id) and _without_ticket(id) and not sessions.inside(id):
		return "E   ·   %s  ·  Тебя узнали"%status.name
	return "E   ·   %s %s" % [status.name, "" if status.open else "· закрыто"]


func _has_night_floor(id:String) -> bool:
	return id in night_ids or CLUB_PROGRAMMES.has(id) or id=="leisure_bereg_sad_vinil"


func panel(id: String) -> bool:
	if not records.has(id):
		return false
	if sessions.near() == id:
		return sessions.act()
	var record: Dictionary = records[id]
	var status := schedule.description(id, _minute())
	var offer := schedule.quote(id, "entry", _minute())
	var visit: Dictionary = own_venues.get(id, {})
	var permit := str(visit.get("pending", ""))
	var rows := []
	var body := "%s. %s." % [status.hours, "Открыто" if status.open else "Сейчас закрыто"]
	var employee := str(status.staff)
	if is_casino(id) and district.conflict.incidents.unavailable(employee):
		game._open("venue_catalog", str(record.name), "Касса закрыта", "У стойки сейчас никого нет.", [
			["Отойти от входа", game._close],
		])
		return true
	if not employee.is_empty():
		var resident: Dictionary = district.friday.population.people.get(employee, {})
		body += "\nНа смене %s, %s." % [str(record.get("host_name", resident.get("name", record.host_role))), record.host_role]
	if sessions.state.records.has(id):
		body += "\n" + str(sessions.state.records[id].last_line)
	elif int(visit.get("completed", 0)) > 0 and not sessions.plans.has(id):
		body += "\nЗдесь помнят предыдущий визит. " + str(record.npc_consequence)
	if not feedback.is_empty():
		body += "\n" + feedback
		feedback = ""
	var owed:=schedule.ledger.credit.unpaid(id)
	var same_party:bool=_has_night_floor(id) and sessions.inside(id) and visit.has("night_shift") and int(visit.night_shift)==_night_shift(id) and int(visit.get("entered_minute",0))+108>_minute()
	if permit.is_empty() and not owed.is_empty() and not same_party:
		return _turn_away(id,owed,status)
	if permit.is_empty() and barred(id) and not same_party:
		return _blacklist(id,status)
	if not permit.is_empty():
		if sessions.plans.has(id) or _has_night_floor(id):
			if sessions.inside(id):
				_collect(id, permit)
				return true
			body += "\nБилет уже оплачен. Пройди через дверь и подтверди вход внутри."
			rows.append(["Войти пешком", game._close])
		else:
			rows.append(["Воспользоваться оплаченным входом", _collect.bind(id, permit)])
	elif status.open and _has_night_floor(id) and sessions.inside(id) and visit.has("night_shift") and int(visit.night_shift) == _night_shift(id):
		return _night_service(id)
	elif status.open:
		rows.append(["Войти  ·  %d ₽" % int(offer.price), _buy.bind(id, int(offer.price))])
		if int(offer.price) > 0 and int(offer.price) <= 15000:
			rows.append(["Попросить записать вход в долг", _ask_tab.bind(id, int(offer.price), employee)])
			if schedule.ledger.credit.document().is_empty():
				rows.append(["Оставить паспорт в залог",_buy.bind(id,int(offer.price),true,true)])
			for owner:String in ["sanya","timur","valentina"]:
				if schedule.ledger.balance(owner)<int(offer.price) or not schedule.ledger.credit.unpaid(owner).is_empty() or schedule.ledger.credit.obligation(owner).offended:
					continue
				var friend:String={"sanya":"Санька","timur":"Тимура","valentina":"мамы"}[owner]
				rows.append(["Гулять за счёт "+friend,_buy.bind(id,int(offer.price),false,false,owner)])
				break
		var promise: Dictionary = visit.get("promise", {})
		if promise.is_empty():
			rows.append(["Пообещать помочь закрыть смену", _promise.bind(id, employee)])
		elif promise.result == "open":
			rows.append(["Помочь со сменой", _keep_promise.bind(id, employee)])
	rows.append(["Отойти от входа", game._close])
	if id == LOCKER_GYM and status.open and visit.has("locker_ticket") and is_instance_valid(anchors):
		var room: Dictionary = anchors.entry(id)
		if game.player.position.distance_to(room.inside) < 2.2:
			rows.append(["Взять ключ от шкафчика № 8", _locker.bind(str(visit.locker_ticket))])
	game._open("venue_catalog", district.friday.population.records[record.settlement_id].name.to_upper(),
		str(record.name), body, rows)
	return true


func _blacklist(id: String, status: Dictionary) -> bool:
	var history := schedule.ledger.credit
	if history.history(id).get("last_minute",-1)!=_minute():
		history.remember(id,str(status.staff),"refused",_minute())
		game._save()
	var voice := "wire_closed_f" if posmod(id.hash(),2)==1 else "wire_closed"
	var reason := str(game.sound.LINES[voice].line)
	var record: Dictionary = records[id]
	var detail: String = {
		"karaoke":"Микрофон в зал пустим. Тебя — нет.",
		"casino":"Даже если поставишь всё на красное.",
		"pour_house":"Держи стакан воды и на выход.",
		"billiards":"У нас ни одного запасного кия.",
		"sauna":"Мы только отмылись от твоей славы.",
		"nightclub":"Твою фотографию знает каждая смена.",
	}.get(str(record.kind),"В чёрном списке на всех сменах.")
	if not feedback.is_empty():
		reason=feedback+"\n"+reason
		feedback=""
	var rows:=[]
	if not game.dares.route.done("air") and game.dares.route.logbook.active!="air":
		rows.append(["Сорвать разогрев у «Полночи»",game.dares.from_gate])
	rows.append(["Отойти",game._close])
	game._open("venue_blacklist",str(record.name),"Лицо знакомое",reason+"\n"+str(detail),rows)
	game.sound.dialogue(voice,null,"guard")
	return true


func _turn_away(id:String,bill:Dictionary,status:Dictionary) -> bool:
	var owing:=schedule.ledger.amount_due(bill.id,_minute())
	var price:=mini(owing,schedule.ledger.balance("hero"))
	var desk:=schedule.ledger.credit
	var shift:=str(status.staff)
	var label:=str(records[id].name)
	if desk.history(id).get("last_minute",-1)!=_minute():
		desk.remember(id,shift,"refused",_minute())
	var text:="Закрой прошлый счёт. Ты оставил нам %d ₽ долга."%owing
	if bill.get("collateral","")=="passport":
		text="Сначала счёт. Паспорт в том же ящике, где ты его оставил."
	elif bill.get("venue","")==id and bill.lender!=id:
		text="За тебя другой человек платил. Вернёшь деньги, тогда и приходи."
	if barred(id):
		text+="\nСчёт примем. В зал всё равно не пустим."
	var rows:=[]
	if price>0:
		rows.append(["Рассчитаться  ·  %d ₽"%price,_old_receipt.bind(id,bill.id,price)])
	rows.append(["Уйти",game._close])
	game._open("venue_refusal",label,"Я тебя помню",text,rows)
	return true


func _old_receipt(id:String,bill:String,sum:int) -> void:
	if schedule.ledger.credit.unpaid(id).get("id","")!=bill:
		return
	var due:=schedule.ledger.amount_due(bill,_minute())
	var docs:bool=schedule.ledger.credit.document().get("contract","")==bill
	if schedule.ledger.repay(bill,"hero",mini(due,sum),_minute())<=0:
		return
	district.friday.phone.advance(_minute())
	game.sound.cue("pay",-16.)
	game._save()
	if due<=sum:
		feedback="Забирай паспорт. Проходи!" if docs else "Квитанция у меня. Заходи!"
		if barred(id):
			feedback="Паспорт вернули. Счёт закрыт." if docs else "Счёт закрыт."
	panel(id)


func _buy(venue_id: String, expected: int, defer_payment := false,pledge:=false,sponsor:="") -> void:
	if not str(own_venues.get(venue_id, {}).get("pending","")).is_empty():
		return
	if barred(venue_id):
		panel(venue_id)
		return
	var ticket := schedule.buy(venue_id, "entry", expected, _minute(), defer_payment,pledge,sponsor)
	if ticket.is_empty():
		feedback = "Вход не оплатили. Проверьте деньги или часы работы."
		panel(venue_id)
		return
	var record: Dictionary = own_venues.get_or_add(venue_id, {"completed": 0})
	record.pending = ticket
	if defer_payment or not sponsor.is_empty():
		var order: Dictionary = schedule.data.orders[ticket]
		var credit_key:="ticket/"+venue_id
		var host:=sponsor if not sponsor.is_empty() else str(order.staff)
		var incident:="Счёт на %d ₽ оставил нам."%expected if sponsor.is_empty() else "Тусил на мои деньги в «%s»."%records[venue_id].name
		if host.is_empty():
			host=venue_id
		if is_instance_valid(game) and game.get("infamy")!=null:
			game.infamy.act(credit_key,"night" if pledge else "pot",host,incident,[order.staff],0,venue_id,str(records[venue_id].settlement_id))
			if game.infamy.has(credit_key):
				game.infamy.book.acts[credit_key].bill=order.contract
				game.infamy.book.acts[credit_key].owner=host
				game.infamy.book.acts[credit_key].back=false
		record.tab = {"id": order.contract, "staff": order.staff, "marked": false}
		game.hud.message("Паспорт в залоге. Срок оплаты в Чёртофоне." if pledge else "Срок оплаты в Чёртофоне.")
	district.friday.absolute_minute += 2.0
	district.friday.advance(0.0)
	game._save()
	if (sessions.plans.has(venue_id) or _has_night_floor(venue_id)) and is_instance_valid(anchors):
		anchors.set_open(venue_id,true)
		game._close()
		game.hud.message("Билет на руках. Войди в дверь и нажми E в фойе.")
		return
	if is_instance_valid(anchors):
		var entry: Dictionary = anchors.entry(venue_id)
		if not entry.is_empty() and not entry.get("existing", false):
			anchors.set_open(venue_id, true)
			game.mode = "transit"
			game.player.stop()
			var tween: Tween = district.create_tween()
			tween.tween_interval(0.27)
			tween.tween_property(game.player, "position", Vector3(entry.inside) + Vector3.UP * 0.04, 0.48)
			await tween.finished
	_collect(venue_id, ticket)


func _ask_tab(id: String, amount: int, employee: String) -> void:
	if barred(id):
		panel(id)
		return
	if district.friday.hygiene.refuses_credit():
		feedback = "Проветрись, потом поговорим. Оплатить вход можно у кассы."
		panel(id)
		return
	var visit: Dictionary = own_venues.get(id, {})
	var town := str(records[id].settlement_id)
	var response := reputation.request_credit(town, id, employee, int(visit.get("completed", 0)) > 0)
	if not response.allowed:
		feedback = "В долг здесь больше не пускают. Оплатить вход можно у кассы."
		game._save()
		panel(id)
		return
	var tab: Dictionary = visit.get("tab", {})
	if not tab.is_empty() and schedule.ledger.amount_due(tab.id, _minute()) > 0:
		feedback = "Сначала закрой предыдущий счёт."
		panel(id)
		return
	_buy(id, amount, true)


func _promise(id: String, staff: String) -> void:
	var shift := schedule.description(id, _minute())
	if not shift.open or staff != shift.staff:
		return
	var visit: Dictionary = own_venues.get_or_add(id, {"completed": 0})
	if visit.has("promise"):
		return
	visit.promise = {"staff": staff, "due": int(shift.next), "result": "open"}
	game._close()
	game.hud.message("Договорились. Вернись до закрытия.")
	game._save()


func _keep_promise(id: String, staff: String) -> void:
	var promise: Dictionary = own_venues[id].promise
	if promise.result != "open" or _minute() >= int(promise.due) or not schedule.is_open(id, _minute()):
		return
	promise.result = "kept"
	district.friday.population.observe("leisure_shift_help", id, _minute(), [str(promise.staff), staff])
	schedule.ledger.transfer("jobs", "hero", 90, "leisure_shift_help_" + id)
	_activity(id, "worked", 12, "Помог смене. Получено 90 ₽.")


func _check_promises(now: int) -> void:
	var changed := false
	for id: String in own_venues:
		var visit: Dictionary = own_venues[id]
		var promise: Dictionary = visit.get("promise", {})
		if promise.get("result") == "open" and now >= int(promise.due):
			promise.result = "broken"
			_record_breach(id, str(promise.staff), "broken_promise", id + ":shift")
			changed = true
		var tab: Dictionary = visit.get("tab", {})
		if tab.is_empty() or tab.get("marked", false):
			continue
		var contract: Dictionary = schedule.ledger.state.contracts.get(tab.id, {})
		if contract.get("closed") == "" and now > int(contract.due):
			tab.marked = true
			_record_breach(id, str(tab.staff), "unpaid_tab", str(tab.id))
			changed = true
	if changed:
		game._save()


func _record_breach(id: String, witness: String, kind: String, incident: String) -> void:
	var town := str(records[id].settlement_id)
	var reason := "Помощник обещал прийти до закрытия, но не пришёл." if kind == "broken_promise" else "Вход записали в долг, а оплата не поступила в срок."
	if reputation.record(town, id, witness, kind, incident, "witness", "", "касса", reason):
		reputation.decide(town, id, witness)
		reputation.inform_circle(town, "commerce", witness, incident)
		var event: int = district.friday.population.observe(kind, id, _minute(), [witness], {"reputation_incident": incident})
		talks[incident] = {"town": town, "site": id, "kind": kind, "known": [witness], "event": event,
			"next": _minute() + 45}


func _spread_stories(now: int) -> void:
	var local: Population = district.friday.population
	var changed := false
	for incident: String in talks:
		var story: Dictionary = talks[incident]
		if story.known.size() >= 3 or now < int(story.next):
			continue
		var speaker := str(story.known.back())
		var at := local.at(now, speaker)
		if at.get("activity") == "working" or posmod(now, 1440) >= 1320 or posmod(now, 1440) < 420:
			continue
		var residents: Array = local.records[story.town].residents
		for candidate: String in residents:
			if candidate == "hero" or story.known.has(candidate):
				continue
			if candidate not in local.people[speaker].acquaintances and speaker not in local.people[candidate].acquaintances:
				continue
			var other := local.at(now, candidate)
			var meeting: bool = other.get("place") == at.get("place")
			if not meeting or not local.share(speaker, candidate, now, int(story.event)):
				continue
			local.record_meeting(speaker, candidate, str(at.place), now, "venue_story")
			var circle := "neighbors" if story.known.size() == 1 else "gathering"
			var channel := "разговор у дома" if at.get("activity") == "home" else "встреча у районного ориентира"
			reputation.record(story.town, story.site, candidate, story.kind, incident, "rumor", speaker, channel)
			reputation.inform_circle(story.town, circle, candidate, incident)
			story.known.append(candidate)
			story.next = now + 45
			changed = true
			break
	if changed:
		game._save()


func _collect(id: String, permit: String) -> void:
	if (sessions.plans.has(id) or _has_night_floor(id)) and not sessions.inside(id):
		return
	var activity := schedule.collect(permit, _minute())
	if activity.is_empty():
		game.hud.message("Смена ещё готовит место.")
		return
	var record: Dictionary = records[id]
	own_venues[id].pending = ""
	if district.state.get("map_venue","")==id:
		district.state.erase("map_venue")
	own_venues[id].completed += 1
	own_venues[id].entered_minute=_minute()
	own_venues[id].last = _minute()
	var who := str(activity.staff)
	district.friday.population.observe("leisure_admitted", id, _minute(), [who], {
		"result": own_venues[id].completed, "price": activity.price,
	})
	if id == LOCKER_GYM and is_instance_valid(anchors):
		var weighted := bool(own_venues[id].get("key_missing", false))
		anchors.set_locker_weighted(weighted)
		own_venues[id].locker_ticket = permit
	if sessions.plans.has(id):
		sessions.start(id, permit, who)
		return
	if _has_night_floor(id):
		own_venues[id].night_shift = _night_shift(id)
		own_venues[id].night_witness = who
		_night_service(id)
		game._save()
		return
	var rows := [["Закончить визит", game._close]]
	match str(record.kind):
		"nightclub", "adult_cabaret":
			rows.insert(0, ["Подойти к микрофону", district.leisure.karaoke])
		"casino", "slots":
			rows.insert(0, ["Подойти к автоматам", district.leisure.casino])
		"cafe", "diner", "eatery", "restaurant":
			rows.insert(0, ["Поесть", _eat.bind(id)])
	var description := str(record.player_activity)
	game._open("venue_activity", str(record.name).to_upper(), "Внутри", description, rows)
	game._save()


func _night_shift(id: String) -> int:
	return floori(float(_minute() - int(records[id].schedule.opens_minute)) / 1440.0)


func _night_service(id: String) -> bool:
	var record: Dictionary = records[id]
	var visit: Dictionary = own_venues[id]
	var rows: Array = []
	var body := str(record.player_activity)
	var previous := str(visit.get("night_line", ""))
	if not previous.is_empty():
		body += "\nВ прошлый раз. " + previous
	match str(record.kind):
		"casino":
			rows.append(["Подойти к кассе, автоматам и покеру", district.leisure.casino.bind(record.name, _record_night.bind(id))])
			body += "\n%s у стойки. После ставок можно встать и подойти." % _host_first_name(id)
		"adult_cabaret":
			if visit.get("show_shift", -1) != visit.night_shift:
				var show: Dictionary = CLUB_PROGRAMMES[id]
				rows.append(["Подойти к сцене · %s" % show.title, _night_show.bind(id)])
		"karaoke":
			if visit.get("song_shift", -1) != visit.night_shift:
				rows.append(["Подойти к микрофону", district.leisure.karaoke.bind(
					record.name, _record_performance.bind(id), id, sessions.inside.bind(id))])
		"pour_house":
			if visit.get("glass", false):
				rows.append(["Вернуть кружку", _return_glass.bind(id)])
	if schedule.is_open(id, _minute()):
		for item: String in record.get("regulated_stock", {}).get("goods", []):
			var drink: Dictionary = Mayor.STOCK[item]
			rows.append(["%s · %d ₽" % [drink.name, drink.price], _night_drink.bind(id, item)])
		if CLUB_PROGRAMMES.has(id) and not record.has("regulated_stock"):
			rows.append(["Чай у бара · 90 ₽", _show_tea.bind(id)])
	if game.get("nights")!=null:
		game.nights.add_activities(rows,self,id,str(visit.get("night_witness","")))
	rows.append(["Встать и выйти", game._close])
	var host:Dictionary=district.friday.population.people.get(str(visit.get("night_witness","")),{})
	game._open("venue_activity", str(record.name), str(record.get("host_name",host.get("name",record.host_role))), body, rows)
	return true


func _night_drink(id: String, item: String) -> void:
	if not sessions.inside(id) or not schedule.is_open(id, _minute()):
		game._close()
		return
	if not district.mayor.buy_regulated(id, item):
		game.hud.message("Покупка не прошла. Проверь деньги.")
		return
	district.friday.hygiene.apply("smoke" if item == "cigarettes" else item)
	if records[id].kind == "pour_house":
		own_venues[id].glass = true
	var seller := "городской конторы" if district.mayor.state.monopoly else "местного поставщика"
	_night_remember(id, item, "%s. На накладной печать %s." % [Mayor.STOCK[item].name, seller])


func _return_glass(id: String) -> void:
	if sessions.inside(id) and own_venues[id].get("glass", false):
		own_venues[id].glass = false
		_night_remember(id, "returned_glass", "Хозяин поставил твою кружку сушиться на полку.")


func _show_tea(id: String) -> void:
	if not sessions.inside(id) or not schedule.is_open(id, _minute()):
		return
	if schedule.ledger.transfer("hero", id, 90, "night_club_tea"):
		_night_remember(id, "tea", "Бармен поставил стакан чая у края стойки.")
	else:
		game.hud.message("В баре просят 90 ₽.")


func _night_show(id: String) -> void:
	if not sessions.inside(id) or not stage_venue.is_empty() or not CLUB_PROGRAMMES.has(id):
		return
	stage_venue = id
	stage_start = float(district.friday.absolute_minute)
	stage_note = -1
	var lot: Dictionary = anchors.entry(id)
	var base: Vector3 = lot.door
	var yaw := float(lot.yaw)
	var height := .24 if id in night_ids else .035
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var at := base + Vector3(.91 * side, height, -4.66).rotated(Vector3.UP, yaw)
		var dancer: Node3D = game._actor("olya" if index == 0 else "lida", anchors, at, yaw + PI)
		stage_dancers.append(dancer)
	stage_light = OmniLight3D.new()
	stage_light.light_color = CLUB_PROGRAMMES[id].paint
	stage_light.omni_range = 3.2
	anchors.add_child(stage_light)
	stage_light.position = base + Vector3(0, 2.18, -3.75).rotated(Vector3.UP, yaw)
	game._close()
	game.hud.message("На сцене «%s». Номер начался." % str(CLUB_PROGRAMMES[id].title))


func _advance_show() -> void:
	var id := stage_venue
	if not sessions.inside(id):
		_end_show()
		return
	var elapsed := (float(district.friday.absolute_minute) - stage_start) / Clock.GAME_MINUTES_PER_SECOND
	var programme: Dictionary = CLUB_PROGRAMMES[id]
	var beat := elapsed * float(programme.bpm) / 60.0
	var lot: Dictionary = anchors.entry(id)
	var base: Vector3 = lot.door
	var yaw := float(lot.yaw)
	var height := .24 if id in night_ids else .035
	for index in stage_dancers.size():
		var side := -1.0 if index == 0 else 1.0
		var sway := sin(beat * PI) * side
		var fall := absf(sin(beat * PI * .5))
		var dancer := stage_dancers[index]
		dancer.position = base + Vector3(.91 * side + .24 * sway, height, -4.66 + .18 * fall).rotated(Vector3.UP, yaw)
		dancer.rotation.y = yaw + PI + .22 * sway
		dancer.call("dance", beat, index == 1)
	stage_light.light_energy = .60 + .65 * maxf(0.0, cos(beat * TAU))
	var current_note := floori(beat)
	if current_note != stage_note:
		stage_note = current_note
		district.leisure.play_stage_note(int(programme.notes[posmod(stage_note, programme.notes.size())]))
	if beat < 24.0:
		return
	_end_show()
	own_venues[id].show_shift = _night_shift(id)
	own_venues[id].last_show = programme.title
	_night_remember(id, "show", "Досмотрели «%s». В зале хлопают, бармен убирает пустой стол." % programme.title)


func _end_show() -> void:
	for dancer: Node3D in stage_dancers:
		dancer.hide()
		dancer.queue_free()
	stage_dancers.clear()
	if is_instance_valid(stage_light):
		stage_light.queue_free()
	stage_light = null
	stage_venue = ""


func show_status() -> Dictionary:
	if stage_venue.is_empty():
		return {}
	var programme: Dictionary = CLUB_PROGRAMMES[stage_venue]
	return {"site": stage_venue, "title": programme.title, "beat": stage_note,
		"performers": stage_dancers.size()}


func _record_performance(result: Dictionary, id: String) -> void:
	var visit: Dictionary = own_venues[id]
	visit.last_karaoke = result.duplicate(true)
	_record_night("song", "«%s» · %d/%d нот · %d%%." % [
		result.title, result.hit_count, result.total, result.accuracy,
	], id)


func _record_night(result: String, line: String, id: String) -> void:
	var visit: Dictionary = own_venues[id]
	visit.night_line = line
	if result == "song":
		visit.song_shift = _night_shift(id)
	var details := {"result": result}
	if result == "song":
		details.performance = visit.last_karaoke
	elif result == "show":
		details.title = str(visit.last_show)
	district.friday.population.observe("leisure_activity", id, _minute(), [str(visit.night_witness)], details)


func _night_remember(id: String, result: String, line: String) -> void:
	_record_night(result, line, id)
	_activity(id, result, 4, line)


func _locker(ticket: String) -> void:
	var visit: Dictionary = own_venues[LOCKER_GYM]
	if visit.get("locker_ticket", "") != ticket:
		return
	var weighted := bool(visit.get("key_missing", false))
	var line := "На стойке ключ с синей биркой. Тренер показывает на крючок у выхода: «Восьмой сюда, когда закончишь»."
	if weighted:
		line = "На блине мелом написано «БРЕЛОК». Тренер кладёт его на стойку обеими руками: «Прошлый маленький был. Ты его не заметил»."
	game._open("venue_locker", "ШТАНГА У КОТЕЛЬНОЙ", "Шкафчик № 8", line, [
		["Вернуть оба ключа на крючок" if weighted else "Повесить ключ на крючок", _finish_locker.bind(ticket, false)],
		["Уйти с ключом", _finish_locker.bind(ticket, true)],
	])


func _finish_locker(ticket: String, keep: bool) -> void:
	var visit: Dictionary = own_venues[LOCKER_GYM]
	if visit.get("locker_ticket", "") != ticket:
		return
	var weighted := bool(visit.get("key_missing", false))
	visit.erase("locker_ticket")
	visit.key_missing = keep
	var order: Dictionary = schedule.data.orders[ticket]
	district.friday.population.observe("gym_key_missing" if keep else "gym_key_returned",
		LOCKER_GYM, _minute(), [str(order.staff)], {"locker": 8, "weighted": weighted})
	game._close()
	var line := "Ключ звякнул о крючок. Тренер махнул рукой."
	if keep:
		line = "Ключ от восьмого остался у тебя. На крючке висит одна бирка."
		if weighted:
			line = "На выходе твоя сумка глухо стукнула о дверной косяк."
	game.hud.message(line)
	game._save()


func _eat(id: String) -> void:
	district.friday.week.eat("meal")
	own_venues[id].ate = _minute()
	game.hud.message("Горячий обед прибавил сытости.")
	game._close()
	game._save()


func _minute() -> int:
	return int(district.friday.absolute_minute)


func _time(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.0), posmod(minute, 60)]


func _activity(id: String, result: String, duration: int, line: String) -> void:
	own_venues[id].outcome = result
	district.friday.absolute_minute += duration
	district.friday.advance(0.0)
	game.hud.message(line)
	game._close()
	game._save()
