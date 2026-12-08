extends SceneTree

const Population = preload("res://sim/population.gd")

var failures: int

func _initialize() -> void:
	_atlas()
	_memory()
	if failures == 0:
		print("Population: atlas, homes, schedules, save and gossip passed.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _atlas() -> void:
	var world := Population.new({}, 2751)
	var villages: int = 0
	var cities: int = 0
	var expected_residents: int = 7
	for record in world.records.values():
		var count: int = int(record.count)
		if record.city:
			cities += 1
			_check(count <= 200, "Each city has at most 200 permanent residents")
		else:
			villages += 1
			_check(count >= 48 and count <= 52, "Each village has about fifty residents")
			_check(world.records.has(record.parent), "Village has an attached city")
		_check(record.residents.size() == count, "Atlas count agrees with assigned residents")
		expected_residents += count
	_check(cities == 5 and villages == 15, "Exactly twenty permanent settlements")
	_check(world.people.size() == expected_residents, "Seven forest neighbors supplement settlements")
	for resident in world.people.values():
		_check(world.homes.has(resident.home_id), "Every citizen has a specific home")
		_check(world.homes[resident.home_id].residents.has(resident.id), "Home points back to resident")
		_check(not resident.past.is_empty() and not resident.concern.is_empty(), "Resident has personal history and concern")
	var loaded := Population.new(JSON.parse_string(JSON.stringify(world.state)), 11)
	_check(world.people == loaded.people and world.homes == loaded.homes, "Saved seed reproduces permanent people and homes")
	_check(world.at(1440 + 13 * 60, "lida").place == "До получки", "Lida works in the restaurant on Saturday")
	_check(world.at(1440 + 3 * 60, "lida").activity == "home", "Lida has an address after closing")

func _memory() -> void:
	var world := Population.new({}, 2751)
	var event := world.observe("missing_bill", "do_poluchki", 1200, ["sanya"], {"amount": 480})
	_check(event == 1 and not world.state.region_memories.has("lida"), "Absent NPC does not witness")
	_check(not world.share("sanya", "galya", 1205), "Unconnected NPC does not hear about event")
	_check(world.share("sanya", "timur", 1206), "Friend carries one rumor")
	_check(not world.share("sanya", "timur", 1206), "A conversation can't duplicate a rumor")
	var loaded := Population.new(JSON.parse_string(JSON.stringify(world.state)), 12)
	_check(loaded.state.region_memories.timur[0].source == "sanya", "Rumor source survives save")
	_check(is_equal_approx(float(loaded.state.region_memories.timur[0].confidence), 0.7), "Hearsay has lower confidence")
