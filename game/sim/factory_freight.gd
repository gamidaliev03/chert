extends RefCounted

const RECEIVERS := ["liquor_shop", "mall_brod", "mall_yar", "mall_plyos", "mall_bereg"]
const LOAD := 12
const OUTLET_CAPACITY := 72
const ORDERS := {
	"brewery_west": {"factory": "old_brewery", "receiver": "mall_bereg", "station": "plotina_station", "driver": "brod.200", "minute": 510},
	"brewery_east": {"factory": "pier_brewery", "receiver": "liquor_shop", "station": "torfyanoe_station", "driver": "bereg.200", "minute": 480},
	"brewery_brod": {"factory": "rail_brewery", "receiver": "mall_brod", "station": "zavodskoe_station", "driver": "zavodskoe.049", "minute": 495},
	"brewery_plyos": {"factory": "pass_brewery", "receiver": "mall_plyos", "station": "plyos_station", "driver": "plyos.200", "minute": 525},
	"brewery_yar": {"factory": "river_brewery", "receiver": "mall_yar", "station": "yar_station", "driver": "yar.200", "minute": 550},
}

var shared: Dictionary
var book: Dictionary


func _init(save: Dictionary) -> void:
	shared = save
	book = shared.get_or_add("factory_freight", {})
	book.get_or_add("active", {})
	book.get_or_add("stock", {})
	book.get_or_add("last_day", {})
	book.get_or_add("receipts", [])
	book.get_or_add("passenger", "")


func can_dispatch(gate: String, minute: int) -> bool:
	if not ORDERS.has(gate) or book.active.has(gate):
		return false
	var local := posmod(minute, 1440)
	var order: Dictionary = ORDERS[gate]
	var factory := str(order.factory)
	var stock: Dictionary = shared.get("mayor", {}).get("stock", {})
	return (
		local >= 480 and local < 1170 and int(stock.get(factory, 0)) > 0
		and available(str(order.receiver)) < OUTLET_CAPACITY
		and int(book.last_day.get(gate, -1)) < floori(float(minute) / 1440)
	)


func dispatch(gate: String, length: float, minute: int) -> bool:
	if not can_dispatch(gate, minute) or length < 12.0 or not is_finite(length):
		return false
	var order: Dictionary = ORDERS[gate]
	var inventory: Dictionary = shared.mayor.stock
	var free := OUTLET_CAPACITY - available(str(order.receiver))
	var quantity := mini(free, mini(LOAD, int(inventory[order.factory])))
	inventory[order.factory] -= quantity
	var day := floori(float(minute) / 1440)
	book.last_day[gate] = day
	book.active[gate] = {
		"id": "%s/%d" % [gate, day], "gate": gate, "factory": order.factory, "to": order.receiver,
		"driver": order.driver, "quantity": quantity, "departed": minute,
		"distance": 0.0, "length": length, "speed": 0.0, "arrived": -1,
	}
	return true


func move(gate: String, step: float, speed: float, minute: int) -> void:
	var cargo: Dictionary = book.active.get(gate, {})
	if cargo.is_empty() or int(cargo.arrived) >= 0 or not is_finite(step) or step < 0.0:
		return
	cargo.distance = minf(float(cargo.length), float(cargo.distance) + step)
	cargo.speed = speed
	if float(cargo.distance) >= float(cargo.length) - .005:
		cargo.arrived = minute
		cargo.speed = 0.0


func receive(gate: String, minute: int) -> Dictionary:
	var cargo: Dictionary = book.active.get(gate, {})
	if cargo.is_empty() or int(cargo.arrived) < 0 or minute < int(cargo.arrived) or book.passenger == gate:
		return {}
	var outlet: Dictionary = book.stock.get_or_add(str(cargo.to), {})
	outlet[cargo.factory] = int(outlet.get(cargo.factory, 0)) + int(cargo.quantity)
	var ticket := cargo.duplicate(true)
	ticket.received = minute
	book.receipts.append(ticket)
	book.active.erase(gate)
	return ticket


func available(site: String) -> int:
	var amount := 0
	for stock: int in book.stock.get(site, {}).values():
		amount += stock
	return amount


func take_one(site: String) -> String:
	var outlet: Dictionary = book.stock.get(site, {})
	for factory: String in outlet:
		if int(outlet[factory]) > 0:
			outlet[factory] -= 1
			return factory
	return ""


func return_one(site: String, factory: String) -> void:
	if site in RECEIVERS and not factory.is_empty():
		var outlet: Dictionary = book.stock.get_or_add(site, {})
		outlet[factory] = int(outlet.get(factory, 0)) + 1


func brew(minute: int, plants: Dictionary) -> void:
	var shift_day := floori(float(minute - 240) / 1440)
	var last_day := int(book.get_or_add("brew_day", shift_day))
	if shift_day <= last_day:
		return
	var factory_stock: Dictionary = shared.mayor.stock
	for factory: String in plants:
		var capacity := int(plants[factory].stock)
		var starting := int(factory_stock.get(factory, 0))
		if starting < capacity:
			factory_stock[factory] = mini(capacity, starting + LOAD * mini(shift_day - last_day, 8))
	book.brew_day = shift_day
