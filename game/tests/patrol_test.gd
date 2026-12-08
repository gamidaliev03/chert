extends SceneTree

const Population := preload("res://sim/population.gd")

func _initialize() -> void:
	var world := Population.new({},2451)
	var loaded := Population.new(JSON.parse_string(JSON.stringify(world.state)),42)
	for id in ["brod.180","bereg.181","lipki.046"]:
		var profile := world.current_profile(id)
		var minute := int(profile.job_start)
		var start := world.at(minute + 1, id)
		var stop := world.at(minute + 26, id)
		if start.get("purpose") != "patrol" or start.activity != "walking" or stop.activity != "waiting" or loaded.at(minute+26,id) != stop:
			push_error("Lost resident, beat, or scheduled stop: " + id)
			quit(1)
			return
	print("Patrol: scheduled walk, pause and saved identity for two towns and a village.")
	quit()
