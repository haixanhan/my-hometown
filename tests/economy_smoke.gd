extends SceneTree

const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
const BREAD := "deliver_bread"


var _failures: int = 0
var _game: Node2D
var _quests: Node
var _save: Node
var _wallet: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("story-test-") or not directory.begins_with(sandbox + "/"):
		push_error("Economy smoke requires an isolated save directory.")
		quit(2)
		return
	create_timer(420.0).timeout.connect(func() -> void:
		push_error("Economy smoke timed out.")
		quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	_wallet = root.get_node("WalletManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()

	# T1: Start bread quest, claim reward, try to claim again
	_check(_quests.start_quest(BREAD), "Start bread quest")
	var before: int = _wallet.get_balance()
	_check(_quests.complete_quest(BREAD) == 0, "Cannot claim before delivery")
	_quests.set_ready_to_complete(BREAD)
	_game.get_node("NPC_CoLan").start_complete_conversation()
	_check(_quests.get_quest_status(BREAD) == 3, "Cô Lan completes delivery")
	_game.get_node("UI").close_dialogue()
	await create_timer(0.35).timeout
	_check(_wallet.get_balance() == before + 20000, "Reward paid once: balance +20000")
	_check(_quests.complete_quest(BREAD) == 0, "Second claim rejected")
	_check(_wallet.get_balance() == before + 20000, "Balance unchanged after duplicate claim")

	# T2: Save and load between claims — reward still only once
	_check(_save.save_game(), "Save after first claim")
	# Reload from the same checkpoint
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(_quests.get_quest_status(BREAD) == 3, "Quest status is COMPLETED after reload")
	_check(_quests.complete_quest(BREAD) == 0, "Second claim after reload rejected")
	_check(_wallet.get_balance() == before + 20000, "Balance still +20000 after reload")

	# T3: Wallet format and balance consistency
	var balance: int = _wallet.get_balance()
	var formatted: String = _wallet.format_vnd(balance)
	_check(formatted.contains("."), "VND formatted with dots: " + formatted)

	# T4: Inventory capacity check
	var inv: Node = root.get_node("InventoryManager")
	var can_add: bool = inv.can_add_item("banh_mi", 1)
	_check(can_add, "Inventory can add single item")
	if can_add:
		var count: int = inv.get_item_quantity("banh_mi")
		inv.add_item("banh_mi", 1)
		_check(inv.get_item_quantity("banh_mi") == count + 1, "Item added to inventory")

	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Economy smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _bind_game() -> void:
	await create_timer(0.35).timeout
	_game = current_scene


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error("Economy: " + description)
