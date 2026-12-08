extends RefCounted
const Ledger = preload("res://sim/ledger.gd")
const STATION = preload("res://audio/radio_kunis/manifest.json")

# Called only while the car radio is audible and at a break between tracks.
func next(shared: Dictionary) -> Dictionary:
	var log: Dictionary = shared.get_or_add("kunis", {"slot": 0, "aired": {}, "last_day": -1})
	var rotation: Array = STATION.data.rotation_ids
	var slot := int(log.slot) % rotation.size()
	var minute := int(shared.get("minute", 0))
	var day := floori(float(minute) / 1440.0)
	var scheduled: String = rotation[slot]
	log.slot = (slot + 1) % rotation.size()
	if scheduled in ["shawarma", "taxi", "bridge", "purse"] and log.last_day != day:
		var ledger = Ledger.new(shared)
		var phone: Dictionary = shared.get("phone_calls", {})
		for key in phone.get("debts", {}):
			var debt: Dictionary = phone.debts[key]
			var creditor: String = debt.creditor
			var principled := creditor == "timur" or bool(shared.get("relations", {}).get(creditor, {}).get("principled", false))
			if not principled or log.aired.has(key) or minute <= int(debt.due):
				continue
			var outstanding := ledger.amount_due(key, minute) if debt.kind == "contract" else int(shared.get("debt", 0))
			if outstanding <= 0:
				continue
			log.aired[key] = {"creditor": creditor, "minute": minute}
			log.last_day = day
			scheduled = STATION.data.event_clips["radio.creditor.overdue"]
			break
	return {"clip": scheduled, "caption": STATION.data.clips[scheduled].caption}
