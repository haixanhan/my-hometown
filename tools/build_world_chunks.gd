extends SceneTree

const GAMEPLAY_PATH: String = "res://scenes/neighborhood_gameplay.tscn"
const COMPILER = preload("res://scripts/world_chunk_compiler.gd")
const DEFAULT_OUTPUT: String = "res://data/world/chunks"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var check_only: bool = false
	var output: String = DEFAULT_OUTPUT
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check":
			check_only = true
		elif arg.begins_with("--output=") and not arg.trim_prefix("--output=").is_empty():
			output = arg.trim_prefix("--output=")
		else:
			push_error("Usage: -- [--check] [--output=directory]")
			await _finish(2)
			return

	var gameplay: PackedScene = load(GAMEPLAY_PATH)
	var scene: Node = gameplay.instantiate()
	# Use the real TileSet, markers, and validation without entering gameplay
	# or registering the scene with SaveManager.
	scene.set_script(null)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(scene)
	var area: Node = scene.get_node("AreaManager")
	var prepared: Dictionary = area.prepare_outdoor_world()
	if prepared.is_empty():
		scene.free()
		await _finish(1)
		return
	var files: Dictionary = COMPILER.new().compile(prepared)
	scene.free()
	if files.is_empty():
		await _finish(1)
		return

	var directory: String = ProjectSettings.globalize_path(output)
	if not check_only:
		var result: Error = DirAccess.make_dir_recursive_absolute(directory)
		if result != OK:
			push_error("Could not create chunk output: " + error_string(result))
			await _finish(1)
			return

	var had_errors: bool = false
	for filename: String in files:
		# The manifest is emitted last, after the chunks it references.
		var destination: String = directory.path_join(filename)
		var content: String = COMPILER.encode(files[filename])
		if check_only:
			if not FileAccess.file_exists(destination):
				push_error("Missing generated world file: " + destination)
				had_errors = true
			elif FileAccess.get_file_as_string(destination) != content:
				push_error("Out-of-date or invalid world file: " + destination)
				had_errors = true
		elif not _write_file(destination, content):
			await _finish(1)
			return

	if not had_errors:
		print("World chunks ", "verified" if check_only else "generated", ": ", files.size() - 1,
			" chunks for ", files[COMPILER.INDEX_FILE]["world_id"])
	await _finish(int(had_errors))


func _write_file(destination: String, content: String) -> bool:
	var temp: String = destination + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Could not write world data: " + temp)
		return false
	var written: bool = file.store_string(content)
	file.close()
	if not written or FileAccess.get_file_as_string(temp) != content:
		push_error("Could not verify generated world data: " + temp)
		return false
	var result: Error = DirAccess.rename_absolute(temp, destination)
	if result != OK:
		push_error("Could not publish " + destination + ": " + error_string(result))
		return false
	return true


func _finish(code: int) -> void:
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await create_timer(0.6).timeout
	quit(code)
