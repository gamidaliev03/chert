extends SceneTree

const Slot := preload("res://core/slot.gd")
var failures := 0


func _initialize() -> void:
	var prefix := "user://chert_test_%s_" % Crypto.new().generate_random_bytes(8).hex_encode()
	var writer := Slot.new()
	var stale := Slot.new()
	var reader := Slot.new()
	for client in [writer, stale, reader]:
		client.file_prefix = prefix
	var data := {"dinner": {"run_id":"A", "incidents":{}}}
	writer.allow_replacement()
	check(writer.write(data), "start A")
	var old := stale.load_latest()
	data.dinner.incidents.prison = {"end": 20000}
	check(writer.write(data), "sentence")
	check(not stale.write(old), "old tab cannot undo sentence")
	check(reader.load_latest().dinner.incidents.has("prison"), "reload jail")
	data.dinner.incidents.erase("prison")
	check(writer.write(data), "release")
	var before_death := stale.load_latest()
	data.dinner.incidents.death = {"minute": 7600}
	check(writer.write(data), "death")
	check(not stale.write(before_death), "old living tab cannot undo death")
	var copy := FileAccess.open(prefix + str(writer.slot_index) + ".json", FileAccess.WRITE)
	copy.store_string("{}")
	copy.close()
	check(reader.load_latest().dinner.incidents.has("death"), "recovery copy retains death")
	writer.allow_replacement()
	check(writer.write({"dinner":{"run_id":"B","incidents":{}}}), "new party")
	check(not stale.write(before_death), "older run cannot overwrite B")
	check(reader.load_latest().dinner.run_id == "B", "resume B")
	for key in ["0", "1", "guard"]:
		DirAccess.remove_absolute(prefix + key + ".json")
	print("RUN_BOUNDARY 11 checks, failures ", failures)
	quit(int(failures > 0))


func check(ok: bool, step: String) -> void:
	if not ok:
		failures += 1
		push_error(step)
