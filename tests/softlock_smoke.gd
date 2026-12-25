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
		push_error("Softlock smoke requires an isolated save directory.")
		quit(2)
		return
	create_timer(420.0).timeout.connect(func() -> void:
		push_error("Softlock smoke timed out.")
		quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()

	# T1: Zero money does not block quest start
	var wallet: Node = root.get_node("WalletManager")
	_check(wallet.get_balance() == 0, "Starting balance is 0")
	_game.get_node("NPC_CoLan").start_first_conversation()
	_check(_quests.get_quest_status("deliver_bread") == 1, "Can start bread quest with 0 money")

	# T2: Dialogue advances without money
	var ui: Node = _game.get_node("UI")
	_check(ui.dialogue_active, "Dialogue system reachable")
	ui.close_dialogue()
	await create_timer(0.35).timeout
	_check(not ui.dialogue_active, "Dialogue closes")

	# T3: Rain does not block core progression
	var weather: Node = _game.area_manager._street_weather
	var state: Dictionary = weather.get_save_data()
	state.rain = 0.9
	state.rain_goal = 0.9
	weather.restore_save_data(state, _game.world_clock.get_minutes())
	_check(weather.is_heavy_rain(), "Heavy rain active")
	_game.get_node("NPC_KhachHang").start_conversation()
	_check(_quests.get_quest_status("deliver_bread") == 2, "Delivery in rain")
	ui.close_dialogue()
	await create_timer(0.35).timeout

	# T4: Past midnight does not block save
	_game.world_clock.restore_minutes(1439)
	await create_timer(1.3).timeout
	_check(_game.world_clock.get_minutes() < 2, "Cross midnight")
	_check(_save.save_game(), "Save works at any time")

	# T5: Continue after save does not softlock
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(_quests.get_quest_status("deliver_bread") == 2 and not _game.interaction_manager.is_gameplay_input_locked(), "Quest and input after Continue")

	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Softlock smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _bind_game() -> void:
	await create_timer(0.35).timeout
	_game = current_scene


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error("Softlock: " + description)
