extends SceneTree

const Weather := preload("res://sim/world_weather.gd")
var failures := 0


func _initialize() -> void:
	var before := Weather.at(1134.0)
	var clouds := Weather.at(1174.0)
	var first_drops := Weather.at(1208.0)
	var downpour := Weather.at(1248.0)
	var wet_after := Weather.at(1325.0)
	var clearing := Weather.at(1379.0)
	var dried := Weather.at(1402.0)
	_check(before.cloud == 0.0 and before.precipitation == 0.0 and before.ground == 0.0, "clear weather before the front")
	_check(clouds.cloud > 0.5 and clouds.precipitation == 0.0 and clouds.ground == 0.0, "clouds precede the first drops")
	_check(first_drops.cloud > 0.95 and first_drops.precipitation > first_drops.ground and first_drops.ground > 0.0, "rain starts before saturated ground")
	_check(downpour.cloud == 1.0 and downpour.precipitation == 1.0 and downpour.ground == 1.0, "maximum rain and wet ground")
	_check(wet_after.precipitation == 0.0 and wet_after.ground > 0.75 and wet_after.cloud < 0.6, "rain stops before surfaces dry")
	_check(clearing.cloud == 0.0 and clearing.ground > 0.0 and clearing.ground < wet_after.ground, "clouds clear while the ground is drying")
	_check(dried.ground == 0.0 and Weather.at(1440.0).ground == 0.0, "dry before the next day")
	_check(Weather.at(1200.0).precipitation == 0.0 and Weather.at(1200.5).precipitation > 0.0, "20:00 ramp starts continuously")
	_check(Weather.at(1295.5).precipitation > 0.0 and Weather.at(1296.0).precipitation == 0.0, "21:36 rain ends continuously")
	_check(Weather.at(2.0 * Weather.DAY + 1248.0) == before, "third day stays clear")
	_check(Weather.at(8.0 * Weather.DAY).season == 1 and Weather.at(16.0 * Weather.DAY).season == 2 and Weather.at(24.0 * Weather.DAY).season == 3 and Weather.at(32.0 * Weather.DAY).season == 0, "32-day season cycle retained")
	var restored_minute := float(JSON.parse_string(JSON.stringify({"minute": 16.0 * Weather.DAY + 1237.15})).minute)
	_check(Weather.at(restored_minute).season == 2 and Weather.at(restored_minute) == Weather.at(16.0 * Weather.DAY + 1237.15), "same winter weather from a restored minute")
	var largest_step := 0.0
	var previous := before
	for index in range(1134 * 4, 1403 * 4):
		var forecast := Weather.at(index * 0.25)
		for channel in ["cloud", "precipitation", "ground"]:
			largest_step = maxf(largest_step, absf(forecast[channel] - previous[channel]))
		previous = forecast
	_check(largest_step < 0.022, "largest quarter-minute change %.4f" % largest_step)
	quit(failures)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS ", description)
	else:
		failures += 1
		push_error(description)
