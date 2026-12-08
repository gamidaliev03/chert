extends RefCounted

const PREFIX := "user://chert_slot_"
const VERSION := 1

var revision := 0
var error := ""
var slot_index := 0


func load_latest() -> Dictionary:
	var newest: Dictionary = {}
	error = ""
	var found := false
	for index in 2:
		var path := PREFIX + str(index) + ".json"
		if not FileAccess.file_exists(path):
			continue
		found = true
		var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not record is Dictionary or int(record.get("version", -1)) != VERSION:
			continue
		var payload: String = str(record.get("payload", ""))
		if payload.sha256_text() != record.get("hash", ""):
			continue
		var data: Variant = JSON.parse_string(payload)
		if not data is Dictionary or not data.get("dinner") is Dictionary:
			continue
		var serial := int(record.get("revision", 0))
		if serial > int(newest.get("revision", 0)):
			newest = {"revision": serial, "data": data}
			slot_index = index
	revision = int(newest.get("revision", 0))
	if found and newest.is_empty():
		error = "Оба файла сохранения повреждены."
	return newest.get("data", {})


func write(data: Dictionary) -> bool:
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		error = "Браузер не разрешил сохранять игру."
		return false
	var serial := revision + 1
	var payload := JSON.stringify(data)
	var record := JSON.stringify({
		"version": VERSION, "revision": serial, "payload": payload, "hash": payload.sha256_text(),
	})
	var next_index := 1 - slot_index
	var file := FileAccess.open(PREFIX + str(next_index) + ".json", FileAccess.WRITE)
	if file == null:
		error = "Хранилище недоступно. Игра продолжается без записи."
		return false
	file.store_string(record)
	file.flush()
	file.close()
	revision = serial
	slot_index = next_index
	error = ""
	return true
