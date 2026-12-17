extends SceneTree

const CATALOG = preload("res://scripts/quest_catalog.gd")

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_QUEST_CATALOG_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("quest-catalog-test-") or not user_dir.begins_with(sandbox + "/"):
		push_error("Quest catalog smoke requires an isolated user-data directory.")
		quit(2)
		return
	var result: Dictionary = CATALOG.load_core()
	var definitions: Dictionary = result.get("definitions", {})
	_check(definitions.size() == 3, "load the three core quests")
	if not definitions.is_empty():
		_check_fixture_errors(definitions["find_lost_cat"])
	_check_save_shape()
	_check_unavailable_catalog_preserves_slot()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await create_timer(0.5).timeout
	print("Quest catalog smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_fixture_errors(definition: Dictionary) -> void:
	_check(CATALOG.parse("{").has("error"), "reject invalid JSON")
	_check(_parse_records([definition, definition]).has("error"), "reject duplicate quest IDs")
	var invalid: Dictionary = definition.duplicate(true)
	invalid["reward_money"] = -1
	_check(_parse_records([invalid]).has("error"), "reject a negative reward")
	invalid["reward_money"] = 0.5
	_check(_parse_records([invalid]).has("error"), "reject a fractional reward")
	invalid = definition.duplicate(true)
	invalid["objectives"].erase("following")
	_check(_parse_records([invalid]).has("error"), "reject a missing step")
	invalid = definition.duplicate(true)
	invalid["progress_order"].append("returned")
	_check(_parse_records([invalid]).has("error"), "reject a repeated step ID")


func _check_save_shape() -> void:
	var quests: Node = root.get_node("QuestManager")
	_check(quests.has_valid_catalog(), "runtime loaded the core catalog")
	var legacy: Dictionary = {
		"quests": {
			"deliver_bread": {"status": 2},
			"find_lost_cat": {"status": 1, "objective_progress": "following"},
			"buy_fish_sauce": {"status": 3, "objective_progress": "returned"},
		},
		"update_order": ["find_lost_cat", "deliver_bread"],
	}
	_check(quests.restore_save_data(legacy), "restore an existing quest payload")
	_check(quests.get_save_data() == legacy, "write the existing format and objective IDs")
	var copy: Dictionary = quests.get_save_data()
	copy["quests"]["find_lost_cat"]["objective_progress"] = "not_found"
	_check(quests.get_objective_progress("find_lost_cat") == "following", "snapshot is independent of live progress")
	quests.reset_all_quests()
	_check(quests.get_objective_progress("find_lost_cat") == "not_found", "reset uses the first catalog step")


func _parse_records(records: Array) -> Dictionary:
	return CATALOG.parse(JSON.stringify({"schema_version": 1, "quests": records}))


func _check_unavailable_catalog_preserves_slot() -> void:
	var path := "user://savegame.json"
	var fixture := FileAccess.open(path, FileAccess.WRITE)
	_check(fixture != null, "create the isolated slot fixture")
	if fixture == null:
		return
	fixture.store_string("save fixture")
	fixture.close()
	var quests: Node = root.get_node("QuestManager")
	var save: Node = root.get_node("SaveManager")
	var definitions: Dictionary = quests.get("_definitions")
	quests.set("_definitions", {})
	_check(not save.reload_save() and not save.begin_new_game(), "block slot operations without valid quest data")
	_check(FileAccess.get_file_as_string(path) == "save fixture", "preserve the existing slot while the catalog is unavailable")
	quests.set("_definitions", definitions)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Quest catalog: " + message)
