extends SceneTree
## Load project scripts with the gameplay autoloads available.


func _initialize() -> void:
	call_deferred("_check_scripts")


func _check_scripts() -> void:
	var checked := 0
	var broken := 0
	for folder: String in ["res://", "res://scripts", "res://tests", "res://tools"]:
		var files := _scripts(folder, folder != "res://")
		for path: String in files:
			var script := load(path) as Script
			if script == null or not (script.can_instantiate() or script.is_abstract()):
				push_error("Cannot compile " + path)
				broken += 1
			checked += 1
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Scripts checked: %d, broken: %d" % [checked, broken])
	quit(int(broken > 0))


func _scripts(folder: String, recurse: bool) -> PackedStringArray:
	var files := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			files.append(folder.path_join(file))
	if recurse:
		for child in DirAccess.get_directories_at(folder):
			files.append_array(_scripts(folder.path_join(child), true))
	return files
