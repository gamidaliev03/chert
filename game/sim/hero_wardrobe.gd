extends RefCounted

# A purchase stays in the wardrobe after the first fitting. The purchase
# receipt and any outstanding balance stay in the mall's existing ledger.
const SLOT := {"jacket": "top", "coat": "top", "shirt": "top", "cap": "cap", "scarf": "neck", "socks": "feet"}


static func owned(book: Dictionary) -> Dictionary:
	var clothes := {}
	var former := str(book.get("outfit", ""))
	if SLOT.has(former):
		clothes[former] = true
	var inventory: Dictionary = book.get("wardrobe", {})
	for sku: String in SLOT:
		if inventory.get(sku, false):
			clothes[sku] = true
	return clothes


static func worn(book: Dictionary) -> Dictionary:
	var clothes := owned(book)
	var current := {}
	if not book.has("wearing"):
		# Before several items could be worn together, outfit was one SKU.
		var former := str(book.get("outfit", ""))
		if SLOT.has(former):
			current[SLOT[former]] = former
		return current
	var parts: Dictionary = book.wearing
	for sku: String in clothes:
		if parts.get(SLOT[sku]) == sku:
			current[SLOT[sku]] = sku
	return current


static func first_fitting(shared: Dictionary, sku: String) -> void:
	if not SLOT.has(sku):
		return
	var book: Dictionary = shared.horse_malls
	var clothes := owned(book)
	clothes[sku] = true
	book.wardrobe = clothes
	change(shared, sku)


static func change(shared: Dictionary, sku: String, remove := false) -> bool:
	var book: Dictionary = shared.get("horse_malls", {})
	var clothes := owned(book)
	if not clothes.has(sku):
		return false
	var parts := worn(book)
	var slot: String = SLOT[sku]
	if remove:
		if parts.get(slot) != sku:
			return false
		parts.erase(slot)
	else:
		parts[slot] = sku
	if slot == "cap":
		shared.get_or_add("grooming", {}).cap = not remove
	book.wardrobe = clothes
	book.wearing = parts
	book.outfit = sku if not remove else parts.get("top", "")
	return true


static func original(shared: Dictionary) -> void:
	var book: Dictionary = shared.get("horse_malls", {})
	book.wardrobe = owned(book)
	book.wearing = {}
	book.outfit = ""
	shared.get_or_add("grooming", {}).cap = true
