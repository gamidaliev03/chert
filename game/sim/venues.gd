extends RefCounted

const Ledger := preload("res://sim/ledger.gd")
const DAY := 1440
const Wire := preload("res://sim/street_wire.gd")
var wire: Wire

var data: Dictionary
var catalog: Dictionary = {}
var ledger: Ledger


func _init(shared: Dictionary, venues: Array) -> void:
	wire = Wire.new(shared)
	data = shared.get_or_add("trade", {"orders": {}, "serial": 0, "quotes": {}, "memo": {}})
	ledger = Ledger.new(shared)
	for entry: Dictionary in venues:
		if _valid(entry):
			var record := entry.duplicate(true)
			var days: Array = record.get("days", [])
			record.days = days.map(func(day: Variant) -> int: return int(day))
			catalog[entry.id] = record


func description(id: String, minute: int) -> Dictionary:
	if not catalog.has(id):
		return {}
	var venue: Dictionary = catalog[id]
	var open_minute := _minutes(venue.open)
	var close_minute := _minutes(venue.close)
	var opened := is_open(id, minute)
	var from_start := posmod(minute - open_minute, DAY)
	var staff: Array = venue.get("staff", [])
	var shift := mini(staff.size() - 1, floori(float(from_start) / maxi(1, int(venue.get("shift_minutes", 480)))))
	return {
		"id": id, "name": venue.name, "settlement": venue.settlement, "open": opened,
		"hours": "%s–%s" % [venue.open, venue.close],
		"staff": str(staff[shift]) if opened and shift >= 0 else "",
		"next": minute + (posmod(close_minute - minute - 1, DAY) + 1 if opened else posmod(open_minute - minute, DAY)),
	}


func is_open(id: String, minute: int) -> bool:
	if not catalog.has(id):
		return false
	var venue: Dictionary = catalog[id]
	var open_minute := _minutes(venue.open)
	var duration := posmod(_minutes(venue.close) - open_minute, DAY)
	if duration != 0 and posmod(minute - open_minute, DAY) >= duration:
		return false
	var weekday := 1 + posmod(4 + floori(float(minute - open_minute) / DAY), 7)
	var operating_days: Array = venue.get("days", [])
	if not operating_days.is_empty() and weekday not in operating_days:
		return false
	var seasons: Array = venue.get("seasons", [])
	if seasons.is_empty() or "all" in seasons:
		return true
	var season_day := posmod(floori(float(minute - open_minute) / DAY), 32)
	var available := ["summer", "autumn", "winter", "spring"]
	var season: String = available[floori(float(season_day) / 8.0)]
	return season in seasons or (season == "autumn" and season_day < 12 and "early_autumn" in seasons) \
		or (season == "spring" and season_day >= 28 and "late_spring" in seasons)


func quote(id: String, item: String, minute: int) -> Dictionary:
	if not catalog.has(id):
		return {}
	var venue: Dictionary = catalog[id]
	for offer: Dictionary in venue.menu:
		if offer.id != item:
			continue
		var local_day := floori(float(minute - _minutes(venue.open)) / DAY)
		var code := "%s:%s:%d" % [id, item, local_day]
		var price := int(data.quotes.get(code, -1))
		if price < 0:
			var range_rubles := maxi(0, int(offer.get("variation", 0)))
			var change := posmod(code.hash(), range_rubles * 2 + 1) - range_rubles
			price = maxi(0, int(offer.price) + change)
			if range_rubles>0:
				if data.quotes.size()>=512:
					data.quotes.erase(data.quotes.keys()[0])
				data.quotes[code] = price
		return {"price": price, "code": code, "item": item, "venue": id, "name": offer.name,
			"open": is_open(id, minute), "minutes": int(offer.get("minutes", 0))}
	return {}


func buy(id: String, item: String, expected: int, minute: int, defer_payment := false, pledge:=false, sponsor:="") -> String:
	if item == "entry" and wire.barred(str(catalog.get(id,{}).get("kind",""))):
		return ""
	var offer := quote(id, item, minute)
	if offer.is_empty() or not offer.open or int(offer.price) != expected:
		return ""
	var credit=ledger.credit
	if not credit.unpaid(id).is_empty() or (pledge and (not defer_payment or not credit.document().is_empty())):
		return ""
	if not sponsor.is_empty() and (defer_payment or sponsor=="hero" or sponsor==id or expected<=0 or expected>15000 or ledger.balance(sponsor)<expected or not credit.unpaid(sponsor).is_empty() or credit.obligation(sponsor).get("offended",false)):
		return ""
	var serial := int(data.serial) + 1
	var order_id := "%s:%d" % [id, serial]
	var contract := ""
	if defer_payment:
		contract = ledger.issue(id, "hero", "tab", expected, minute, {"site": id})
		if contract.is_empty():
			return ""
		if pledge:
			credit.mark_passport(contract,id,catalog[id].name)
	elif not sponsor.is_empty():
		contract=ledger.issue(sponsor,"hero","tab",expected,minute,{"site":sponsor})
		if contract.is_empty():
			return ""
		ledger.transfer(sponsor,id,expected,"entry_for_hero_"+id)
		ledger.state.contracts[contract].venue=id
	elif expected > 0 and not ledger.transfer("hero", id, expected, order_id):
		return ""
	data.serial = serial
	var shift := description(id, minute)
	data.orders[order_id] = {"id": order_id, "venue": id, "item": item, "name": offer.name,
		"price": expected, "staff": shift.staff, "due": minute + int(offer.minutes),
		"issued": minute, "taken": false, "contract": contract}
	var cause:="friend" if not sponsor.is_empty() else ("pledge" if pledge else ("tab" if defer_payment else "paid"))
	credit.remember(id,shift.staff,cause,minute,-expected if contract.is_empty() else 0,contract,sponsor)
	var history: Array = data.memo.get_or_add(id, [])
	while history.size()>=16:
		history.pop_front()
	history.append({"kind": "paid" if contract.is_empty() else "tab", "minute": minute, "id": order_id, "staff": shift.staff})
	return order_id


func collect(id: String, minute: int) -> Dictionary:
	var order: Dictionary = data.orders.get(id, {})
	if order.is_empty() or order.taken or minute < int(order.due):
		return {}
	order.taken = true
	var history: Array = data.memo[order.venue]
	while history.size()>=16:
		history.pop_front()
	history.append({"kind": "served", "minute": minute, "id": id, "staff": order.staff})
	if data.orders.size()>=128:
		_prune(id)
	return order.duplicate(true)


func _prune(current: String) -> void:
	# A tab or a promise has its own record. Keep the physical ticket for
	# every visit still in progress, including the locker key on loan.
	var retain:={current:true}
	var active: Dictionary = data.get("leisure_play",{}).get("session",{})
	retain[str(active.get("ticket",""))]=true
	for visit: Dictionary in data.get("activities",{}).values():
		for key: String in ["pending","locker_ticket"]:
			if visit.has(key):
				retain[visit[key]]=true
	var candidates:=[]
	for id: String in data.orders:
		var entry: Dictionary = data.orders[id]
		if entry.get("taken",false) and not retain.has(id):
			candidates.append(id)
	candidates.sort_custom(func(a,b): return int(data.orders[a].issued)<int(data.orders[b].issued))
	for i in mini(candidates.size(),data.orders.size()-96):
		data.orders.erase(candidates[i])


func _valid(entry: Dictionary) -> bool:
	return entry.has_all(["id", "settlement", "name", "open", "close", "menu"]) and entry.menu is Array


func _minutes(time: String) -> int:
	var fields := time.split(":")
	if fields.size() != 2:
		return 0
	return posmod(fields[0].to_int() * 60 + fields[1].to_int(), DAY)
