extends RefCounted


# An address and the absolute clock reconstruct a trip even if its district was unloaded.
static func at(person: Dictionary, minute: float) -> Dictionary:
	var id: String = person.id
	if not preload("res://sim/hospital_roster.gd").duty(int(minute), id).is_empty():
		return {}
	if person.has("road_duty") and preload("res://sim/road_duties.gd").on_shift(id,minute):
		return {}
	var forest: bool = person.settlement == "forest"
	if not forest and not id.begins_with(str(person.settlement) + "."):
		return {}  # Named story actors keep their individually authored schedules.
	var seed_value: int = absi(id.hash())
	var day := floori(minute / 1440.0)
	var clock := fposmod(minute, 1440.0)
	if person.get("patrol", false) and clock >= int(person.job_start) and clock < int(person.job_end):
		var patrol_clock := clock - float(person.job_start)
		var lap := floori(patrol_clock / 30.0)
		var phase := fposmod(patrol_clock, 30.0)
		return {"kind":"patrol", "lane":seed_value % 8, "reverse":lap % 2 == 1,
			"progress":minf(1.0, phase / 25.0), "rate":1.0 / 25.0 if phase < 25.0 else 0.0, "walking":phase < 25.0}
	var weekend := posmod(day + 4, 7) in [5, 6]
	var period := 154 + seed_value % 31
	var duration := 58 + seed_value % 33
	var phase := fposmod(clock + float(seed_value % period), float(period))
	var kind := "errand"
	if forest:
		if clock < 365.0 or clock >= 1230.0:
			return {}
		duration = period - 12
		kind = "forest"
	else:
		var earliest := (
			mini(357, int(person.job_start) - 42) if person.has("employer") and not weekend else 357
		)
		if clock < earliest or clock >= (1410 if seed_value % 6 == 0 else 1305):
			return {}
		var start: int = person.job_start
		var finish: int = person.job_end
		if not weekend and clock >= start - 42 and clock < start:
			kind = "to_work"
			phase = clock - (start - 42)
			duration = 42
		elif not weekend and clock >= finish and clock < finish + 48:
			kind = "off_shift"
			phase = clock - finish
			duration = 48
		elif not weekend and clock >= start and clock < finish:
			if not str(person.get("employer", "")).is_empty():
				return {}
			kind = "work_errand"
		elif clock >= 900.0:
			kind = "visit"
		else:
			kind = "market" if seed_value % 2 == 0 else "bus"
	if phase >= duration:
		return {}
	var trip := floori((clock + float(seed_value % period)) / float(period))
	var lane := posmod(seed_value / 7 + trip + day, 8)
	var reverse := posmod(trip + seed_value + day, 2) == 1
	var progress := clampf((phase - 3.0) / maxf(1.0, duration - 9.0), 0.0, 1.0)
	return {
		"kind": kind,
		"lane": lane,
		"reverse": reverse,
		"rate": 1.0 / maxf(1.0, duration - 9.0) if progress > 0.0 and progress < 1.0 else 0.0,
		"progress": progress,
		"walking": progress > 0.0 and progress < 1.0
	}
