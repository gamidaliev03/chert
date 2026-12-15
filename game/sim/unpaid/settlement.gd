extends RefCounted

## The contract is the sole balance. A counter, a telephone transfer and a
## collection can all close it. None of those entry points needs a second
## "paid" flag to unlock the next ride or repair.
const CAB := "driver_kostya"
const SHOP := "brod_garage"
const MECHANIC := "brod.200"
const GARAGE := "employer_brod"


static func shop_open(minute: int) -> bool:
	# The duty mechanic takes walk-ins on weekends too. The work queue
	# and the wage system keep their weekday calendar.
	var clock := posmod(minute, 1440)
	return clock >= 7 * 60 and clock < 15 * 60


static func settled(state: Dictionary, contract: Dictionary, minute: int) -> void:
	if contract.get("closed") != "paid" or contract.get("borrower") != "hero":
		return
	var id := str(contract.id)
	var task: Dictionary = contract.get("walkout", {})
	var book: Dictionary = state.get("infamy", {})
	var acts: Dictionary = book.get("acts", {})
	if not task.is_empty():
		var lane := "taxi" if task.service == "taxi" else "garage"
		var deed: Dictionary = acts.get("walkout/" + lane, {})
		if deed.get("bill") == id:
			deed.back = true
		if lane == "garage":
			var record: Dictionary = state.get("vehicle_condition", {}) if task.vehicle == "sedan" else state.get("fleet_repairs", {}).get(task.vehicle, {})
			if record.get("work_order") == id:
				record.erase("work_order")
				record.last_receipt = {"service":task.service, "paid":int(task.price), "minute":minute, "contract":id}
	# A friend may have been paid before the bodywork was done, or another
	# dent may have been reported since. Neither clears an unrelated claim.
	if contract.get("kind") != "repair" or not contract.has("car"):
		return
	var vehicle: Dictionary = book.get("vehicles", {}).get(contract.car, {})
	if vehicle.get("bill") != id or int(vehicle.get("condition", 0)) != 0:
		return
	vehicle.settled = int(vehicle.get("cost", 0))
	var dent: Dictionary = acts.get("scratch/" + str(contract.car), {})
	if dent.get("bill") == id:
		dent.back = true


static func _amount(value: Variant, ceiling: int) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= 0 and value <= ceiling and value == int(value)


static func valid(state: Dictionary) -> bool:
	# The import format predates service orders. Validate optional links,
	# including the exact debt that a resumed checkout could try to charge.
	var index: Variant = state.get("infamy",{}).get("story",{}).get("unpaid",{})
	var debts: Variant = state.get("contracts",{})
	if not index is Dictionary or not debts is Dictionary:
		return false
	for key in index:
		if key not in ["running","taxi","garage"] or not index[key] is String:
			return false
		var item: Variant = debts.get(index[key])
		if not item is Dictionary or not item.get("walkout") is Dictionary:
			return false
		var order: Dictionary = item.walkout
		if key == "running" and order.get("result") != "running":
			return false
		if key != "running" and (key == "taxi") != (order.get("service") == "taxi"):
			return false
	for id in debts:
		var c: Variant = debts[id]
		if not c is Dictionary or not c.has("walkout"):
			continue
		var w: Variant = c.walkout
		if not w is Dictionary or c.get("id") != id or c.get("borrower") != "hero":
			return false
		if w.get("result") not in ["running","escaped","returned","caught","stopped","deferred"] or w.get("service") not in ["taxi","brakes","repair"]:
			return false
		if not _amount(w.get("price"),190000) or w.price < 1 or not _amount(w.get("minute"),1900000000):
			return false
		if not w.get("seen",[]) is Array or not w.get("street","") is String:
			return false
		for witness in w.get("seen",[]):
			if not witness is String or witness.length() > 120:
				return false
		var cab: bool = w.service == "taxi"
		if (w.result == "running") != (index.get("running") == id):
			return false
		if c.get("closed") == "" and index.get("taxi" if cab else "garage") != id:
			return false
		if cab:
			var yaw: Variant = w.get("yaw")
			if not (yaw is int or yaw is float) or not is_finite(yaw) or absf(yaw) > TAU:
				return false
			if w.has("parked"):
				if not w.parked is Array or w.parked.size() != 4:
					return false
				for number in w.parked:
					if not (number is int or number is float) or not is_finite(number) or absf(number) > 10000.:
						return false
				if absf(w.parked[3]) > PI * .5:
					return false
			if c.get("lender") != CAB or c.get("kind") != "tab" or c.get("meeting") not in ["brod_station","brod_sadovaya","brod_market","brod_pier"]:
				return false
		else:
			if not w.get("vehicle") is String or w.vehicle.is_empty() or c.get("meeting") != GARAGE:
				return false
			if c.get("kind") == "repair":
				if c.get("car") != w.vehicle or w.service != "repair":
					return false
			elif c.get("lender") != SHOP or c.get("kind") != "tab":
				return false
			if w.service == "brakes" and w.vehicle != "private":
				return false
		if not _amount(c.get("principal"),190000) or not _amount(c.get("interest"),0) or c.principal > w.price:
			return false
	return true
