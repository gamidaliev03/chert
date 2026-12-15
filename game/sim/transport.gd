extends RefCounted

const Ledger = preload("res://sim/ledger.gd")

const DAY := 1440
const BOARDING_MINUTES := 6
const CRATES := ["mail", "supply"]
const CITY_STARTS := [390, 420, 450, 480, 510, 540, 570, 600, 630, 660, 690, 720, 750, 780, 810, 840, 870, 900, 930, 960, 990, 1020, 1050, 1080, 1110, 1140, 1170, 1200, 1230, 1260, 1290, 1320, 1350]
const REGIONAL_STARTS := [390, 720, 1050]
const LOCAL_STARTS := [430, 550, 670, 790, 910, 1030, 1150, 1270, 1340]
const FERRY_STARTS := [420, 660, 900, 1140, 1350]
const RAIL_STARTS := [360, 450, 540, 630, 720, 810, 900, 990, 1080, 1170, 1260, 1350]
const VILLAGE_LOOPS := {
	"brod": ["lipki", "zavodskoe", "klyuchi"],
	"yar": ["berezovka", "krutoy_log", "plotina"],
	"plyos": ["vyselki", "gorki", "podnozhye"],
	"tumannyi_log": ["kamyshi", "torfyanoe", "olkhovka"],
	"bereg": ["sad", "bukhta", "kosa"],
}

var ledger: Ledger
var state: Dictionary
var routes: Dictionary = {}

func _init(shared: Dictionary) -> void:
	ledger = Ledger.new(shared)
	state = shared.get_or_add("transit", {
		"tickets": {}, "riders": {}, "entitlements": {}, "crates": {},
	})
	state.get_or_add("journeys", [])
	_add_route("brod_loop", "bus", 35, 24, CITY_STARTS,
		["brod_station", "brod_sadovaya", "brod_market", "brod_pier", "brod_station"],
		[0, 5, 12, 19, 27], [0, 7, 14, 21, 27])
	_add_route("regional_loop", "bus", 90, 32, REGIONAL_STARTS,
		["brod_station", "yar_station", "plyos_station", "tumannyi_log_station", "bereg_station", "brod_station"],
		[0, 49, 104, 157, 215, 279], [0, 55, 110, 163, 221, 279])
	for city in VILLAGE_LOOPS:
		var stations: Array = [city + "_station"]
		for village in VILLAGE_LOOPS[city]:
			stations.append(village + "_station")
		stations.append(city + "_station")
		_add_route(city + "_villages", "bus", 40, 18, LOCAL_STARTS, stations,
			[0, 20, 43, 69, 98], [0, 23, 46, 72, 98])
	_add_route("ferry", "ferry", 180, 12, FERRY_STARTS,
		["brod_pier", "advokatura_pier", "brod_pier"], [0, 28, 82], [0, 54, 82])
	_add_route("commuter_rail", "train", 75, 48, RAIL_STARTS,
		["brod_rail_station", "zavodskoe_rail_station", "brod_rail_station"],
		[0, 28, 67], [0, 39, 67])

func trips(from: String, minute: int) -> Array[Dictionary]:
	var best: Dictionary = {}
	for route in routes.values():
		for stop in route.stops:
			if stop == from:
				continue
			var offer := _next(route, from, str(stop), minute)
			if offer.is_empty():
				continue
			var current: Dictionary = best.get(stop, {})
			if current.is_empty() or int(offer.depart) < int(current.depart):
				best[stop] = offer
	var ordered: Array[Dictionary] = []
	for entry in best.values():
		ordered.append(entry)
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.depart) < int(b.depart) or (int(a.depart) == int(b.depart) and str(a.to) < str(b.to))
	)
	return ordered

func next_trip(from: String, to: String, minute: int) -> Dictionary:
	var best: Dictionary = {}
	for route in routes.values():
		var offer := _next(route, from, to, minute)
		if not offer.is_empty() and (best.is_empty() or int(offer.depart) < int(best.depart)):
			best = offer
	return best

func fare(passenger: String, offer: Dictionary) -> int:
	if offer.is_empty():
		return 0
	if offer.kind == "ferry" and offer.from == "advokatura_pier" and state.entitlements.has(passenger):
		return 0
	return int(offer.price)

func seat_invitation(passenger: String, from: String, to: String) -> Dictionary:
	if passenger != "hero":
		return {}
	var offices: Dictionary = ledger.state.get("intercity_contacts", {}).get("referrals", {})
	var entry: Dictionary = offices.get(from.trim_suffix("_station"), {})
	if (entry.get("endorsed", false) and not entry.get("seat_used", false)
		and from == str(entry.origin) + "_station" and to == str(entry.destination) + "_station"):
		return entry.duplicate()
	return {}


func buy(passenger: String, from: String, to: String, minute: int, invited := false) -> bool:
	if state.riders.has(passenger):
		return false
	var offer := next_trip(from, to, minute)
	if offer.is_empty() or not _has_seat(offer):
		return false
	var previous: Dictionary = state.tickets.get(passenger, {})
	if not previous.is_empty():
		if int(previous.depart) >= minute:
			return false
		if previous.from != from or previous.to != to:
			return false
		offer.paid = previous.paid
		if previous.has("sponsor"):
			offer.sponsor = previous.sponsor
		if previous.has("parcels"):
			offer.parcels = previous.parcels
		state.tickets[passenger] = offer
		return true
	var invitation := seat_invitation(passenger, from, to) if invited else {}
	if invited and (invitation.is_empty() or offer.kind != "bus"):
		return false
	var price := fare(passenger, offer)
	var payer := "jobs" if invited else passenger
	if price > 0 and not ledger.transfer(payer, "transport_" + str(offer.kind), price, str(offer.id)):
		return false
	offer.paid = 0 if invited else price
	if invited:
		offer.sponsor = str(invitation.from)
		ledger.state.intercity_contacts.referrals[invitation.origin].seat_used = true
	state.tickets[passenger] = offer
	return true


# The last stop is never a trap. The conductor accepts a sealed mailbag
# in lieu of a fare. This ticket can never be converted back to cash.
func take_mail(passenger: String, from: String, to: String, minute: int) -> bool:
	if passenger != "hero" or state.riders.has(passenger) or state.tickets.has(passenger):
		return false
	var offer := next_trip(from, to, minute)
	if offer.is_empty() or not _has_seat(offer) or ledger.balance(passenger) >= fare(passenger, offer):
		return false
	offer.paid = 0
	offer.parcels = true
	state.tickets[passenger] = offer
	return true


func cancel(passenger: String) -> bool:
	var ticket: Dictionary = state.tickets.get(passenger, {})
	if ticket.is_empty() or state.riders.has(passenger):
		return false
	var amount := int(ticket.get("paid", 0))
	if amount > 0 and not ledger.transfer("transport_" + str(ticket.kind), passenger, amount, "cancel_" + str(ticket.id)):
		return false
	if ticket.has("sponsor"):
		var offices: Dictionary = ledger.state.get("intercity_contacts", {}).get("referrals", {})
		var invitation: Dictionary = offices.get(str(ticket.from).trim_suffix("_station"), {})
		if invitation.get("from") == ticket.sponsor and invitation.get("seat_used", false):
			invitation.seat_used = false
			ledger.transfer("transport_" + str(ticket.kind), "jobs", int(ticket.price), "cancel_" + str(ticket.id))
	state.tickets.erase(passenger)
	return true

func offer_work(passenger: String, from: String, minute: int) -> Array[String]:
	var needed: Array[String] = []
	var to := "advokatura_pier" if from == "brod_pier" else "brod_pier"
	var offer := next_trip(from, to, minute)
	if offer.is_empty() or offer.kind != "ferry" or fare(passenger, offer) == 0:
		return needed
	if state.tickets.has(passenger) or state.riders.has(passenger):
		return needed
	var work_key := "%s/%s" % [passenger, offer.id]
	var handled: Array = state.crates.get(work_key, [])
	for crate in CRATES:
		if not handled.has(crate):
			needed.append(crate)
	return needed

func deliver_crate(passenger: String, from: String, crate: String, minute: int) -> bool:
	if not offer_work(passenger, from, minute).has(crate):
		return false
	var to := "advokatura_pier" if from == "brod_pier" else "brod_pier"
	var offer := next_trip(from, to, minute)
	if not _has_seat(offer):
		return false
	var key := "%s/%s" % [passenger, offer.id]
	var handled: Array = state.crates.get_or_add(key, [])
	handled.append(crate)
	if handled.size() == CRATES.size():
		offer.paid = 0
		state.tickets[passenger] = offer
	return true

func board(passenger: String, stop: String, minute: int) -> bool:
	if state.riders.has(passenger) or not state.tickets.has(passenger):
		return false
	var ticket: Dictionary = state.tickets[passenger]
	if stop != ticket.from or minute < int(ticket.depart) - BOARDING_MINUTES or minute > int(ticket.depart):
		return false
	if ticket.kind == "ferry" and ticket.from == "advokatura_pier":
		state.entitlements.erase(passenger)
	state.riders[passenger] = ticket
	state.tickets.erase(passenger)
	return true

func stage(passenger: String, minute: float) -> Dictionary:
	if state.riders.has(passenger):
		var rider: Dictionary = state.riders[passenger]
		if minute >= int(rider.arrive):
			return {"phase": "arrived", "stop": rider.to, "trip": rider.duplicate(), "progress": 1.0}
		if minute < int(rider.depart):
			return {"phase": "boarded", "stop": rider.from, "trip": rider.duplicate(), "progress": 0.0}
		return _on_route(rider, minute)
	var ticket: Dictionary = state.tickets.get(passenger, {})
	if ticket.is_empty():
		return {}
	var until := int(ticket.depart) - minute
	var phase := "boarding" if until <= BOARDING_MINUTES else "waiting"
	if until < 0:
		phase = "missed"
	return {"phase": phase, "stop": ticket.from, "trip": ticket.duplicate(), "until": until}

func disembark(passenger: String, stop: String, minute: int, exit_clear: bool = true) -> bool:
	if not state.riders.has(passenger) or not exit_clear:
		return false
	var rider: Dictionary = state.riders[passenger]
	if stop != rider.to or minute < int(rider.arrive):
		return false
	if rider.kind == "ferry" and rider.from == "brod_pier":
		state.entitlements[passenger] = true
	state.riders.erase(passenger)
	var journey := {
		"passenger": passenger, "from": rider.from, "to": stop,
		"minute": minute, "kind": rider.kind, "trip": rider.id,
	}
	if rider.has("sponsor"):
		journey.sponsor = rider.sponsor
	if rider.has("parcels"):
		journey.parcels = true
	state.journeys.append(journey)
	return true

func arrived_at(passenger: String, stop: String, kind: String, since: int = 0) -> bool:
	for journey in state.journeys:
		if journey.passenger == passenger and journey.to == stop and journey.kind == kind and int(journey.minute) >= since:
			return true
	return false

func _add_route(id: String, kind: String, price: int, capacity: int, starts: Array, stops: Array,
		arrivals: Array, departures: Array) -> void:
	routes[id] = {
		"id": id, "kind": kind, "price": price, "capacity": capacity, "starts": starts,
		"stops": stops, "arrivals": arrivals, "departures": departures,
	}

func _next(route: Dictionary, from: String, to: String, minute: int) -> Dictionary:
	if from == to:
		return {}
	var stops: Array = route.stops
	var origin := stops.find(from)
	var destination := stops.find(to, origin + 1)
	if origin < 0 or destination < 0:
		return {}
	for day in range(floori(float(minute) / DAY), floori(float(minute) / DAY) + 2):
		for start in route.starts:
			var base: int = day * DAY + int(start)
			var departure: int = base + int(route.departures[origin])
			if departure < minute:
				continue
			var offer := {
				"id": "%s/%d/%d/%d" % [route.id, base, origin, destination],
				"from": from, "to": to, "depart": departure,
				"arrive": base + int(route.arrivals[destination]), "kind": route.kind, "price": route.price,
				"route": route.id, "base": base, "origin": origin, "destination": destination,
			}
			if _has_seat(offer):
				return offer
	return {}

func _has_seat(offer: Dictionary) -> bool:
	var reserved := 0
	for group in [state.tickets, state.riders]:
		for booked in group.values():
			if booked.route != offer.route or int(booked.base) != int(offer.base):
				continue
			if int(booked.origin) < int(offer.destination) and int(booked.destination) > int(offer.origin):
				reserved += 1
	return reserved < int(routes[offer.route].capacity)

func _on_route(ticket: Dictionary, minute: float) -> Dictionary:
	var route: Dictionary = routes[ticket.route]
	var local_minute := minute - int(ticket.base)
	for i in range(int(ticket.origin), int(ticket.destination)):
		var outward := int(route.departures[i])
		var inward := int(route.arrivals[i + 1])
		if local_minute < outward:
			return {"phase": "riding", "stop": route.stops[i], "trip": ticket.duplicate(), "progress": 0.0}
		if local_minute < inward:
			return {
				"phase": "riding", "segment_from": route.stops[i], "segment_to": route.stops[i + 1],
				"trip": ticket.duplicate(), "progress": (local_minute - outward) / float(inward - outward),
			}
	return {"phase": "arrived", "stop": ticket.to, "trip": ticket.duplicate(), "progress": 1.0}
