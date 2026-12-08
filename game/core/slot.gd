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
	var browser := _browser_storage()
	for index in 2:
		var path := PREFIX + str(index) + ".json"
		var copies: Array[String] = []
		if FileAccess.file_exists(path):
			copies.append(FileAccess.get_file_as_string(path))
		if browser != null:
			var cached: String = str(browser.read(index))
			if not cached.is_empty():
				copies.append(cached)
		found = found or not copies.is_empty()
		for copy in copies:
			var record := _decode(copy)
			if int(record.get("revision", 0)) > int(newest.get("revision", 0)):
				newest = record
				slot_index = index
	revision = int(newest.get("revision", 0))
	if found and newest.is_empty():
		error = "Оба файла сохранения повреждены."
	return newest.get("data", {})


func write(data: Dictionary) -> bool:
	var serial := revision + 1
	var payload := JSON.stringify(data)
	var record := JSON.stringify({
		"version": VERSION, "revision": serial, "payload": payload, "hash": payload.sha256_text(),
	})
	var next_index := 1 - slot_index
	var browser := _browser_storage()
	var cached: bool = browser != null and browser.write(next_index, record) == true
	var persistent := not OS.has_feature("web") or OS.is_userfs_persistent()
	var file: FileAccess
	if persistent:
		file = FileAccess.open(PREFIX + str(next_index) + ".json", FileAccess.WRITE)
		if file != null:
			file.store_string(record)
			file.flush()
			file.close()
	if not cached and file == null:
		error = "Хранилище недоступно. Игра продолжается без записи."
		return false
	revision = serial
	slot_index = next_index
	error = ""
	return true


func _browser_storage() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("chertStorage") if OS.has_feature("web") else null


func _decode(copy: String) -> Dictionary:
	var record: Variant = JSON.parse_string(copy)
	if not record is Dictionary or int(record.get("version", -1)) != VERSION:
		return {}
	var payload: String = str(record.get("payload", ""))
	if payload.sha256_text() != record.get("hash", ""):
		return {}
	var data: Variant = JSON.parse_string(payload)
	if not data is Dictionary or not data.get("dinner") is Dictionary:
		return {}
	return {"revision": int(record.get("revision", 0)), "data": data}
