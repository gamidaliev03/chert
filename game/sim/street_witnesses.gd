extends RefCounted

# Only what a resident could see, or what a named eyewitness later told
# them. Looking up at a noise never produces an accusation in the save.
const FIELD := "street_witnesses"
const LIMIT := 4
const RESIDENTS := 3072
const DAY := 1440
const SEVERE := ["car_theft", "theft"]
const NEGATIVE := ["car_theft", "theft", "crash", "prank", "spill", "near_miss"]
const POSITIVE := ["return", "help", "catch"]
var records: Dictionary


func _init(shared: Dictionary) -> void:
	records = shared.get_or_add(FIELD, {})


static func _whole(n: Variant, maximum: float) -> bool:
	return (n is int or n is float) and is_finite(n) and n >= 0 and n <= maximum and n == floor(n)


static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.size() > RESIDENTS:
		return false
	for id in data:
		if not id is String or id.is_empty() or id.length() > 64 or id == "hero":
			return false
		var row: Variant = data[id]
		if not row is Dictionary or row.size() != 3 or not row.has_all(["passes", "last_pass", "notes"]):
			return false
		if not _whole(row.passes, 9999) or not _whole(row.last_pass, 1.e10):
			return false
		if not row.notes is Array or row.notes.size() > LIMIT:
			return false
		for note in row.notes:
			if not note is Dictionary or note.size() != 5 or not note.has_all(["kind", "owner", "minute", "known", "source"]):
				return false
			if not note.kind is String or (note.kind not in POSITIVE and note.kind not in NEGATIVE):
				return false
			if not note.known is bool or not _whole(note.minute, 1.e10):
				return false
			for field: String in ["owner", "source"]:
				if not note[field] is String or note[field].length() > 64:
					return false
	return true


func _record(id: String) -> Dictionary:
	return records.get_or_add(id, {"passes": 0, "last_pass": 0, "notes": []})


func remember(id: String, kind: String, owner: String, minute: int, known: bool, source := "") -> bool:
	if id.is_empty() or id == "hero" or id.length() > 64 or (kind not in NEGATIVE and kind not in POSITIVE):
		return false
	if not records.has(id) and records.size() >= RESIDENTS:
		return false
	var notes: Array = _record(id).notes
	owner = owner.left(64)
	var fresh_action := false
	for i in range(notes.size() - 1, -1, -1):
		var old: Dictionary = notes[i]
		if old.owner == owner and ((kind in SEVERE and old.kind == "return") or (kind == "return" and old.kind in SEVERE)):
			fresh_action = true
		if old.kind != kind or old.owner != owner:
			continue
		if not source.is_empty() and int(old.minute) >= minute:
			return false
		if not fresh_action and int(old.minute) >= minute - 4 and old.source == source and (old.known or not known):
			return false
		notes.remove_at(i)
		break
	notes.append({"kind": kind, "owner": owner, "minute": maxi(0, minute), "known": known, "source": source.left(64)})
	if notes.size() > LIMIT:
		notes.pop_front()
	return true


func received(id: String, minute: int) -> int:
	if id.is_empty() or id == "hero" or id.length() > 64:
		return 0
	if not records.has(id) and records.size() >= RESIDENTS:
		return 0
	var row := _record(id)
	row.passes = mini(9999, int(row.passes) + 1)
	row.last_pass = maxi(0, minute)
	remember(id, "catch", "", minute, true)
	return int(row.passes)


func passes(id: String) -> int:
	return int(records.get(id, {}).get("passes", 0))


func recall(id: String, minute: int) -> Dictionary:
	var notes: Array = records.get(id, {}).get("notes", [])
	var score := .0
	var answer := {}
	for i in range(notes.size() - 1, -1, -1):
		var note: Dictionary = notes[i]
		var age := minute - int(note.minute)
		if age < 0:
			continue
		var serious: bool = note.kind in SEVERE
		var duration := DAY * 3 if serious else DAY
		if note.kind in ["near_miss", "spill"]:
			duration = 180
		if age >= duration:
			continue
		# A receipt for this particular return changes the old account,
		# without forgiving an unrelated theft or erasing its witness.
		if serious and _returned(notes, note, minute):
			continue
		var weight := 4. if serious else 1.
		weight *= (1. if note.known else .22) * (1. if note.source.is_empty() else .57)
		weight *= 1. - .72 * float(age) / duration
		if weight > score:
			answer = note
			score = weight
	return answer


func _returned(notes: Array, lost: Dictionary, minute: int) -> bool:
	# Events can arrive during the very same game minute. Their order in
	# this person's diary determines whether the debt is still outstanding.
	for i in range(notes.size() - 1, -1, -1):
		var other: Dictionary = notes[i]
		if other == lost:
			return false
		if other.kind == "return" and other.owner == lost.owner and other.known and other.minute >= lost.minute and other.minute <= minute:
			return true
	return false


func tell(speaker: String, listener: String, minute: int) -> bool:
	if speaker == listener or not records.has(speaker):
		return false
	var news := recall(speaker, minute)
	if news.is_empty() or not news.known or not news.source.is_empty() or news.kind not in ["car_theft", "theft", "return", "help"]:
		return false
	var notes: Array = records.get(listener, {}).get("notes", [])
	if news.kind in SEVERE and _returned(notes, news, minute):
		return false
	return remember(listener, news.kind, news.owner, int(news.minute), true, speaker)
