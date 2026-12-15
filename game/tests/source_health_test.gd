extends SceneTree

# Include editor helpers, tests and optional scenes which may never be preloaded
# by the main game. Merely loading a script never instantiates its scene tree.
var errors := 0
var totals := {}
var retained := []

func _initialize() -> void:
	_test.call_deferred()

func _test() -> void:
	_folder("res://")
	print("Читаемость скриптов, сцен и материалов ",totals)
	retained.clear()
	await process_frame
	quit(1 if errors>0 else 0)

func _folder(directory:String) -> void:
	for folder in DirAccess.get_directories_at(directory):
		if folder.begins_with(".") or FileAccess.file_exists(directory.path_join(folder).path_join(".gdignore")):
			continue
		_folder(directory.path_join(folder))
	for leaf in DirAccess.get_files_at(directory):
		var path:=directory.path_join(leaf)
		var ext:=leaf.get_extension()
		if ext not in ["gd","gdshader","gdshaderinc","tres","tscn"]:
			continue
		var resource:=ResourceLoader.load(path)
		if resource==null or (resource is GDScript and not resource.can_instantiate()):
			push_error("Cannot load "+path)
			errors+=1
			continue
		totals[ext]=int(totals.get(ext,0))+1
		retained.append(resource)

