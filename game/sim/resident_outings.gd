extends RefCounted

const Destinations := preload("res://sim/street_destinations.gd")

# The regular morning walkers on Sadovaya are part of the census. Their
# address, wallet, other appointments and memory still belong to them.
# Lane, departure, minutes on foot, direction, purpose, carried item.
const MORNING := {
	"brod.026": [30, 481, 43, false, "market", "receipt"],
	"brod.034": [31, 473, 47, false, "bus", "phone"],
	"brod.052": [32, 451, 46, true, "market", "crew_bag"],
	"brod.063": [33, 469, 39, false, "bus", ""],
	"brod.074": [34, 474, 34, true, "market", "parcel"],
	"brod.083": [30, 449, 44, false, "market", "phone"],
	"brod.099": [31, 473, 53, true, "bus", "receipt"],
	"brod.139": [32, 453, 42, false, "market", ""],
	"brod.151": [35, 466, 40, false, "bus", "phone"],
}


static func morning(person: Dictionary, minute: float) -> Dictionary:
	var run: Array = MORNING.get(str(person.id), [])
	if run.is_empty() or person.has("employer") or person.has("road_duty") or person.get("patrol", false):
		return {}
	var day := floori(minute / 1440.0)
	var weekend := posmod(day + 4, 7) in [5, 6]
	var clock := fposmod(minute, 1440.0)
	var offset := minf(13, float(day) * 2.0) if day <= 5 else float(posmod(day * 7, 21))
	var elapsed := clock - int(run[1]) - offset
	var span := float(run[2])
	if elapsed < -3.0 or elapsed > span + 4.0:
		return {}
	var walking := elapsed >= 0.0 and elapsed < span
	var purpose := str(run[4])
	if not weekend:
		if clock >= int(person.job_start) and clock < int(person.job_end):
			purpose = "work_errand"
		elif int(person.job_start) - clock <= 42:
			purpose = "to_work"
	return {
		"kind": purpose, "lane": run[0], "reverse": run[3], "prop": run[5], "beat": "yard",
		"rate": 1.0 / span if walking else 0.0, "progress": clampf(elapsed / span, .0, 1.0),
		"walking": walking, "sadovaya": true,
	}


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
	if MORNING.has(id):
		var local := morning(person, minute)
		if not local.is_empty():
			return local
	var seed_value: int = absi(id.hash())
	var day := floori(minute / 1440.0)
	var clock := fposmod(minute, 1440.0)
	var outing_day := Destinations.day_of(minute)
	var beat := Destinations.place(person, outing_day)
	if person.get("patrol", false) and clock >= int(person.job_start) and clock < int(person.job_end):
		var patrol_clock := clock - float(person.job_start)
		var lap := floori(patrol_clock / 30.0)
		var phase := fposmod(patrol_clock, 30.0)
		return {"kind":"patrol", "beat":beat, "lane":seed_value % 8, "reverse":lap % 2 == 1,
			"progress":minf(1.0, phase / 25.0), "rate":1.0 / 25.0 if phase < 25.0 else 0.0, "walking":phase < 25.0}
	var weekend := posmod(day + 4, 7) in [5, 6]
	var period := 154 + seed_value % 31
	var duration := (114 if weekend else 94) + seed_value % 33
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
		var start: int = person.job_start
		var finish: int = person.job_end
		if Destinations.REGULARS.has(id) and clock >= start and clock < finish:
			kind = "regular"
			duration = period
		elif clock < earliest or clock >= 1305:
			# Stagger the last walk home. Evening venues stay active past
			# midnight, with a much smaller number of early bakers afterwards.
			var late := posmod(outing_day + 4, 7) in [4, 5]
			var hour := clock + 1440.0 if clock < 240.0 else clock
			var night := posmod(hash(id.hash() ^ 0x3155) + outing_day * 11, 101)
			var crowd := 28 if late else 17
			if beat == "evening":
				crowd = 57 if late else 36
			elif beat in ["pier", "quay", "hill", "promenade", "island", "crossing"]:
				crowd = 35 if late else 23
			elif beat not in Destinations.HOST and person.settlement not in Destinations.CITIES:
				crowd = 11 if late else 8
			if hour < 357.0:
				crowd = 6 if hour < 305.0 else 13
			elif hour >= 1500.0:
				crowd = roundi(crowd * lerpf(1.0, .15, smoothstep(1500., 1675., hour)))
			if night >= crowd:
				return {}
			duration = period
			kind = "early" if hour < 357.0 else "night"
		elif not weekend and clock >= start - 42 and clock < start:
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
		"beat": beat,
		"lane": lane,
		"reverse": reverse,
		"rate": 1.0 / maxf(1.0, duration - 9.0) if progress > 0.0 and progress < 1.0 else 0.0,
		"progress": progress,
		"walking": progress > 0.0 and progress < 1.0,
		"phase": phase,
	}
