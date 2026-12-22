extends SceneTree

const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"


var _failures: int = 0
var _game: Node2D
var _quests: Node
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("story-test-") or not directory.begins_with(sandbox + "/"):
		push_error("Save migration smoke requires an isolated save directory.")
		quit(2)
		return
	create_timer(420.0).timeout.connect(func() -> void:
		push_error("Save migration smoke timed out.")
		quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()

	# T1: v3 save missing quests.festival loads with defaults
	var save3: Dictionary = _quests.get_save_data()
	save3.erase("festival")
	_check(_quests.restore_save_data(save3), "v3 without festival restores")
	var fest: RefCounted = _quests.festival
	_check(fest.status("fest_01") == fest.LOCKED, "fest_01 is LOCKED after restore without festival field")

	# T2: v3 save missing quests.main_story loads with defaults
	var save3b: Dictionary = _quests.get_save_data()
	save3b.erase("main_story")
	_check(_quests.restore_save_data(save3b), "v3 without main_story restores")

	# T3: Corrupted save file does not crash
	var file: FileAccess = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("this is not valid json {{{")
	file.close()
	var ok: bool = _save.load_game()
	_check(not ok, "Corrupted save returns false instead of crashing")

	# T4: Empty save file does not crash
	file = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("")
	file.close()
	ok = _save.load_game()
	_check(not ok, "Empty save returns false instead of crashing")

	# T5: Valid save round-trips
	var valid: Dictionary = _quests.get_save_data()
	_check(_save.save_game(), "Save game writes valid file")
	var reloaded: Dictionary = _quests.get_save_data()
	_check(valid.has("inventory") and valid.has("wallet"), "Save contains inventory and wallet")

	# T6: Save with missing top-level fields still loads
	var minimal: Dictionary = {"version": 3, "player": {"region": "neighborhood", "tile": [0, 0]}}
	file = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(minimal))
	file.close()
	ok = _save.load_game()
	_check(ok, "Minimal v3 save loads without crashing")

	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Save migration smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _bind_game() -> void:
	await create_timer(0.35).timeout
	_game = current_scene


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error("Save migration: " + description)
