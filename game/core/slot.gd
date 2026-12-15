extends RefCounted

const PREFIX := "user://chert_slot_"
const VERSION := 1

var revision := 0
var error := ""
var slot_index := 0
var new_run := false
var file_prefix := PREFIX
var web_prefix := ""


func select_episode(enabled: bool) -> void:
	file_prefix = "user://chert_supper_" if enabled else PREFIX
	web_prefix = "supper_" if enabled else ""
	# Godot's browser filesystem is shared by games on the origin. Use the
	# same logical path as the HTML shell so unrelated builds never mix slots.
	var browser := _browser_storage()
	if browser != null and browser.scope is String:
		file_prefix="user://brod_"+str(browser.scope).sha256_text().left(20)+"_"+web_prefix
	revision = 0
	slot_index = 0
	error = ""
	new_run = false


func allow_replacement() -> void:
	new_run = true


func load_latest() -> Dictionary:
	var newest: Dictionary = {}
	error = ""
	var found := false
	var browser := _browser_storage()
	for index in 2:
		var path := file_prefix + str(index) + ".json"
		var copies: Array[String] = []
		if FileAccess.file_exists(path):
			copies.append(FileAccess.get_file_as_string(path))
		if browser != null:
			var cached: String = str(browser.read(web_prefix + str(index)))
			if not cached.is_empty():
				copies.append(cached)
		found = found or not copies.is_empty()
		for copy in copies:
			var record := _decode(copy)
			if int(record.get("revision", 0)) > int(newest.get("revision", 0)):
				newest = record
				slot_index = index
	var guard := _read_guard(browser)
	if not guard.is_empty() and int(newest.get("revision", 0)) < int(guard.revision):
		newest.clear()
	revision = int(newest.get("revision", 0))
	if found and newest.is_empty():
		error = "Оба файла сохранения повреждены."
	return newest.get("data", {})


func write(data: Dictionary) -> bool:
	var browser := _browser_storage()
	var guard: Dictionary = _read_guard(browser)
	var run := str(data.dinner.get("run_id", ""))
	var incidents: Dictionary = data.dinner.get("incidents", {})
	var status := "alive"
	if not incidents.get("death", {}).is_empty():
		status = "dead"
	elif not incidents.get("prison", {}).is_empty() or data.dinner.get("infamy",{}).get("story",{}).get("court",{}).get("current",{}).get("phase","")=="zone":
		status = "prison"
	var floor_revision := int(guard.get("revision", 0))
	if not new_run and not guard.is_empty():
		if run != str(guard.run) or revision < floor_revision or (guard.status == "dead" and status != "dead"):
			error = "В другой вкладке партия уже изменилась. Открой её из главного меню."
			return false
	# The guard protects major transitions. A second tab must not also
	# overwrite a newer ordinary save between two of those transitions.
	if not new_run:
		for key in ["0","1"]:
			var raw := ""
			if browser != null:
				# Cached on the JS side, so unchanged megabyte saves don't have
				# to cross the bridge on each button press.
				raw = str(browser.newer(web_prefix+key,revision))
			else:
				var path:String=file_prefix+key+".json"
				if FileAccess.file_exists(path):
					raw=FileAccess.get_file_as_string(path)
			if raw.is_empty():
				continue
			var record_check: Variant = JSON.parse_string(raw)
			if record_check is Dictionary and int(record_check.get("revision",0))>revision and not _decode(raw).is_empty():
				error = "В другой вкладке запись свежее. Вернись в меню и продолжи оттуда."
				return false
	var serial := maxi(revision, floor_revision) + 1
	var payload := JSON.stringify(data)
	var record := JSON.stringify({
		"version": VERSION, "revision": serial, "payload": payload, "hash": payload.sha256_text(),
	})
	var next_index := 1 - slot_index
	var boundary: bool = new_run or guard.is_empty() or guard.status != status
	if not _persist(str(next_index), record, browser):
		error = "Хранилище недоступно. Игра продолжается без записи."
		return false
	if boundary:
		# Replace both recovery copies at irreversible transitions, including a new party.
		var mirrored := _persist(str(slot_index), record, browser)
		var sealed := _persist("guard", JSON.stringify({"run":run, "status":status, "revision":serial}), browser)
		if not mirrored or not sealed:
			error = "Основная запись сохранена. Защитную копию записать не удалось."
			return false
	revision = serial
	slot_index = next_index
	new_run = false
	error = ""
	return true


func _read_guard(browser: JavaScriptObject) -> Dictionary:
	var result := {}
	var path := file_prefix + "guard.json"
	var copies: Array[String] = []
	if browser != null:
		copies.append(str(browser.read(web_prefix + "guard")))
	if FileAccess.file_exists(path):
		copies.append(FileAccess.get_file_as_string(path))
	for raw in copies:
		if raw.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary and parsed.has_all(["run","status","revision"]) and int(parsed.revision) > int(result.get("revision",0)):
			result = parsed
	return result


func _persist(key: String, record: String, browser: JavaScriptObject) -> bool:
	var cached: bool = browser != null and browser.write(web_prefix + key, record) == true
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		return cached
	var file := FileAccess.open(file_prefix + key + ".json", FileAccess.WRITE)
	if file == null:
		return cached
	file.store_string(record)
	file.flush()
	return cached or file.get_error() == OK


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
