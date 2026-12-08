extends SceneTree

const Registry := preload("res://sim/property_registry.gd")
const Ledger := preload("res://sim/ledger.gd")
const Catalog := preload("res://world/estate/catalog.gd")
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _initialize() -> void:
	var shared := {"cash": 3000, "card": 97000}
	var registry := Registry.new(shared, Ledger.new(shared))
	_check(not registry.purchase("room", 0, 1300), "Visiting is required before signing")
	registry.records.viewing = "loft"
	_check(not registry.purchase("loft", 0, 1300), "Insufficient funds cannot issue a title")
	registry.records.viewing = "room"
	_check(registry.purchase("room", 0, 1301), "Visiting and sufficient funds should issue a title")
	_check(shared.cash == 0 and shared.card == 76000, "Payment must draw from the normal wallet")
	_check(not registry.purchase("room", 0, 1301), "Double submission must not charge the buyer")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(shared))
	registry = Registry.new(restored, Ledger.new(restored))
	_check(registry.key("room") and registry.version("room") == 1, "Signed title survives reload")
	_check(
		registry.records.deeds.room.transfer == restored.transfers[0].id,
		"The deed must point to its receipt"
	)
	_check(not registry.sell("room", 0), "Stale sale cannot pay out")
	_check(registry.sell("room", 1), "A current title can be sold")
	_check(
		not registry.key("room") and not registry.sell("room", 1),
		"Selling revokes the key and cannot pay twice"
	)
	_check(
		restored.card == 76000 + Catalog.buyback("room") and restored.transfers.size() == 2,
		"Exactly two transfers"
	)
	_check(
		not registry.purchase("room", 0, 1401),
		"A pre-sale purchase callback cannot acquire the property again"
	)
	_check(registry.purchase("room", 2, 1402), "Second purchase can use a fresh contract revision")
	print("Property registry checks: ", failures, " failed")
	quit(1 if failures else 0)
