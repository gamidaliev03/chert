extends RefCounted

# A small, read-only reconstruction of the cashier's arithmetic. It receives
# plain values and has no references to the simulation, controller or storage.
const Story := preload("res://sim/serial_scenes.gd")
const Finale := preload("res://sim/serial_finale.gd")
const TITLES := {
	"together": "Взять весь двор",
	"alone": "Уехать одному",
	"surprise": "Уступить штурвал маме",
	"picnic": "Устроить пикник и вернуть деньги",
	"skim": "Выписать себе премию",
}


static func plans(seat: Dictionary) -> Dictionary:
	if not seat.has_all(["cash", "fund", "paid", "diverted", "guests", "debt", "ready",
			"sailed", "first", "mother", "rita"]):
		return {}
	var common := int(seat.fund)
	var paid := int(seat.paid)
	var cash := int(seat.cash)
	var remaining := maxi(0, 100000 - paid)
	var cost := maxi(0, remaining - common)
	var rows := {}
	if seat.ready and not seat.sailed and cash >= cost:
		var line := "Плыть за счёт двора" if cost == 0 else "Доплатить свои %s ₽" % Story.money(cost)
		if remaining == 0:
			line = "Забрать оплаченный билет"
		rows.collective = _boat(seat, line, cost, maxi(0, common - remaining), false)
		var own := 100000 + int(seat.diverted)
		if paid == 0 and cash >= own:
			rows.own = _boat(seat, "За свой счёт · %s ₽" % Story.money(own), own, common + int(seat.diverted), true)
	if paid < 100000 or not seat.ready or seat.sailed:
		rows.shore = _shore("Остаться на берегу", 0, common, paid)
		if paid == 0 and rows.has("collective"):
			rows.deposit = _shore("Отказаться после брони", maxi(0, 50000 - common), maxi(0, common - 50000), 50000)
	return rows


static func _boat(seat: Dictionary, label: String, cost: int, back: int, personal: bool) -> Dictionary:
	var ids := ["together", "alone"]
	if seat.first and int(seat.mother) > 0 and int(seat.rita) + (2 if personal else 0) >= 0:
		ids.append("surprise")
	return {"label": label, "cost": cost, "returns": back, "ids": ids, "paid": 100000}


static func _shore(label: String, cost: int, back: int, paid: int) -> Dictionary:
	var ids := ["picnic"]
	if back > 0:
		ids.append("skim")
	return {"label": label, "cost": cost, "returns": back, "ids": ids, "paid": paid}


static func preview(seat: Dictionary, plan: String, id: String) -> Dictionary:
	var ticket: Dictionary = plans(seat).get(plan, {})
	if ticket.is_empty() or not ticket.ids.has(id):
		return {}
	var story: Array = Finale.OUTCOMES[id]
	var premium := mini(10000, int(ticket.returns)) if id == "skim" else 0
	var wallet := int(seat.cash) - int(ticket.cost) + premium
	var back := int(ticket.returns) - premium
	var ledger := ""
	if ticket.paid > 0:
		ledger += "Капитану %s. " % _rubles(ticket.paid)
	if back > 0:
		ledger += "Двору вернули %s. " % _rubles(back)
	ledger += "У тебя осталось %s." % _rubles(wallet)
	if premium > 0:
		ledger += " Из них %s за «организацию»." % _rubles(premium)
	var notes := Finale.memories(seat.guests, id, plan == "own", int(seat.debt))
	return {"id": id, "title": str(story[0]), "body": str(story[2]), "lines": notes, "ledger": ledger,
		"cash": wallet, "back": back, "premium": premium, "paid": int(ticket.paid)}


static func _rubles(value: int) -> String:
	return Story.money(value).replace(" ", " ") + " ₽"
