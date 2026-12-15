extends RefCounted

const Population := preload("res://sim/population.gd")
const CAST := {
	"hero": "hero", "sanya": "sanya", "timur": "timur", "valentina": "valentina",
	"rita": "rita", "lekha": "lekha", "driver_kostya": "driver_kostya", "lida": "lida",
	"olya": "olya", "mikhailych": "mikhail", "mikhail": "mikhail", "arsen": "foreman",
	"zhenya": "zhenya", "petrovich": "petrovich", "mayor_kunis": "mayor",
	"yuri_lavrin": "officer", "officer_lavrin": "officer", "ambulance_chief": "boss",
}
const COATS := [
	Color("#bd554c"), Color("#628c6d"), Color("#477487"), Color("#6c5092"),
	Color("#e19742"), Color("#368d8b"), Color("#385686"), Color("#7c384b"),
	Color("#91876d"), Color("#c16d62"), Color("#767694"), Color("#4c6a80"),
]
const TROUSERS := [
	Color("#493f40"), Color("#394059"), Color("#5b544e"), Color("#435775"),
	Color("#42565d"), Color("#4b404f"), Color("#696055"), Color("#38383e"),
]
const HAIR := [
	Color("#592e23"), Color("#472e29"), Color("#533832"), Color("#3e3130"),
	Color("#7a5242"), Color("#a07b4d"), Color("#783e28"), Color("#372929"),
]
const SILVER := [Color("#a59b8c"), Color("#79665d"), Color("#95837b"), Color("#625448")]


static func is_woman(person: Dictionary) -> bool:
	var first := str(person.get("name", "")).get_slice(" ", 0)
	return first in Population.FEMALE or first in ["Галина", "Мария", "Варвара", "Ольга", "Рита"]


static func look(person: Dictionary) -> Dictionary:
	var id := str(person.get("id", ""))
	if CAST.has(id):
		return {"model": CAST[id]}
	var woman := is_woman(person)
	var age := int(person.get("age", 36))
	# A separate generator keeps appearance stable across district reloads,
	# outfit changes and world saves, without touching the census or clock.
	var rng := RandomNumberGenerator.new()
	rng.seed = (id + "/street").hash()
	var models: Array
	if woman:
		models = ["student", "student", "gardener"] if age < 33 else ["gardener", "gardener", "student"]
		if age > 49:
			models = ["gardener", "retired", "retired"]
	else:
		models = ["courier", "neighbour"] if age < 35 else ["neighbour", "tenant", "foreman"]
		if age > 51:
			models = ["tenant", "foreman", "foreman"]
	var model: String = models[rng.randi_range(0, models.size() - 1)]
	if person.get("patrol", false):
		model = "inspector" if woman else "officer"
	var tints := SILVER if age > rng.randi_range(49, 65) else HAIR
	var hair: Color = tints[rng.randi_range(0, tints.size() - 1)]
	var width := rng.randf_range(.92, 1.09)
	return {
		"model": model, "height": rng.randf_range(.945, 1.064), "width": width,
		"build": rng.randf_range(.94, 1.084), "hair": hair,
		"coat": COATS[rng.randi_range(0, COATS.size() - 1)],
		"jeans": TROUSERS[rng.randi_range(0, TROUSERS.size() - 1)],
		"uniform": bool(person.get("patrol", false)),
		"pack": rng.randi_range(0, 11), "umbrella": rng.randi_range(0, 5) < 4,
	}
