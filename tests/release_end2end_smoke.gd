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
		push_error("End-to-end smoke requires an isolated save directory.")
		quit(2)
		return
	create_timer(420.0).timeout.connect(func() -> void:
		push_error("End-to-end smoke timed out.")
		quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()

	# T1: All 12 story quests loaded
	_check(not _quests.get_save_data().has("main_story"), "Unstarted story omitted")
	_check(_quests.story.quests.size() == 12, "Twelve story quests")

	# T2: Can reach chapter 1 objective
	var ui: Node = _game.get_node("UI")
	_check(ui != null, "UI node exists")
	_check(_quests.story.current().steps[0].id == "read_welcome", "Chapter one objective")
	_check(_quests.story.finish("read_welcome"), "Read the welcome sign")
	_check(_quests.get_save_data().has("main_story"), "Save has main_story field")

	# T3: Save and Continue works
	_check(_save.save_game(), "Save game writes")
	var checkpoint: Dictionary = _quests.story.capture()
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(current_scene.scene_file_path == "res://scenes/neighborhood_gameplay.tscn" and _quests.story.capture() == checkpoint, "Continue restores gameplay")
	_check(_quests.story.did("read_welcome"), "Continue retains first objective")

	# T4: Return to menu does not crash
	change_scene_to_file(MENU)
	await scene_changed
	_check(current_scene.scene_file_path == MENU and not current_scene.continue_button.disabled, "Return to menu with Continue")

	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("End-to-end smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _bind_game() -> void:
	await create_timer(0.35).timeout
	_game = current_scene


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error("End-to-end: " + description)
