extends RefCounted

const DAY := 1440.0


static func at(absolute_minute: float) -> Dictionary:
	var day := floori(absolute_minute / DAY)
	var minute := fposmod(absolute_minute, DAY)
	var season := floori(posmod(day, 32) / 8.0)
	var weather := {"season": season, "cloud": 0.0, "precipitation": 0.0, "ground": 0.0}
	if posmod(day + 1, 3) == 0:
		return weather
	weather.cloud = smoothstep(1134.0, 1203.0, minute) * (1.0 - smoothstep(1290.0, 1368.0, minute))
	weather.precipitation = smoothstep(1200.0, 1218.0, minute) * (1.0 - smoothstep(1270.0, 1296.0, minute))
	weather.ground = smoothstep(1201.0, 1248.0, minute) * (1.0 - smoothstep(1295.0, 1402.0, minute))
	return weather
