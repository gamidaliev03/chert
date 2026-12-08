extends SceneTree

const Region := preload("res://world/regions.gd")
const Population := preload("res://sim/population.gd")

func _initialize() -> void:
	var world := Region.new()
	world.configure(Population.new({}))
	var checks := 0
	for id: String in world._homes:
		var door := world.home(id)
		for offset in [Vector3.ZERO, Vector3(1.8, 0, 0), Vector3(0, 0, -1.8)]:
			var at: Vector3 = door + offset
			if world.home_at(at) != id:
				printerr("Wrong door near ", id, " ", at, " => ", world.home_at(at))
				world.free()
				quit(1)
				return
			checks += 1
		if world.home_at(door + Vector3.UP * 2.0) != "":
			printerr("Door selected on wrong floor: ", id)
			world.free()
			quit(1)
			return
		checks += 1
	print("HOME_LOOKUP ", checks, " checks across ", world._homes.size(), " addresses")
	world.free()
	quit()
