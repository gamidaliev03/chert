extends RefCounted

const Catalog := preload("res://world/estate/catalog.gd")
const Ledger := preload("res://sim/ledger.gd")
const SELLER := "property_office"
var records: Dictionary
var bank: Ledger


func _init(shared: Dictionary, ledger: Ledger) -> void:
	bank = ledger
	records = shared.get_or_add("estate_registry", {})
	for field in ["deeds", "versions", "last_morning"]:
		records.get_or_add(field, {})
	records.get_or_add("viewing", "")
	records.get_or_add("pin", "")


func key(id: String) -> bool:
	return records.deeds.has(id)


func version(id: String) -> int:
	return int(records.versions.get(id, 0))


func purchase(id: String, expected: int, minute: int) -> bool:
	if not Catalog.DATA.has(id) or key(id) or version(id) != expected or records.viewing != id:
		return false
	var amount := int(Catalog.DATA[id].price)
	if not bank.transfer("hero", SELLER, amount, "estate_buy_" + id):
		return false
	records.versions[id] = expected + 1
	records.deeds[id] = {
		"key": "estate_key_" + id,
		"paid": amount,
		"minute": minute,
		"transfer": bank.state.transfers.size(),
		"version": expected + 1
	}
	records.viewing = ""
	return true


func sell(id: String, expected: int) -> bool:
	if not Catalog.DATA.has(id) or not key(id) or version(id) != expected:
		return false
	if not bank.transfer(SELLER, "hero", Catalog.buyback(id), "estate_sell_" + id, true):
		return false
	records.versions[id] = expected + 1
	records.deeds.erase(id)
	records.viewing = id
	return true
