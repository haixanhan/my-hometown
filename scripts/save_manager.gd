extends Node

const FORMAT = preload("res://scripts/save_format.gd")
const MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const LAYOUT = preload("res://scripts/outdoor_layout.gd")
const SAVE_PATH := "user://savegame.json"
const BACKUP_SAVE_PATH := "user://savegame.json.bak"

var _player: CharacterBody2D
var _lost_cat: Node2D
var _inventory_ui: Node
var _world_clock: Node
var _area_manager: Node
var _life_rpg: Node
var _world: Dictionary
var _primary: Dictionary
var _pending_save: Dictionary = {}
var opening: Dictionary = {"name":"","reply":0}
var _migration_source: Dictionary = {}
var _using_backup: bool = false
var _save_scheduled: bool = false
var _tree_is_exiting: bool = false
var _gameplay_active: bool = false


func opening_profile(data: Dictionary) -> Dictionary:
	var value: Variant = data.get("opening")
	if not value is Dictionary:
		return {"name":"","reply":0}
	var who: Variant = value.get("name","")
	var choice: Variant = value.get("reply",0)
	return {
		"name":who.strip_edges().replace("\n"," ").replace("\r"," ").left(16) if who is String else "",
		"reply":int(choice) if (choice is float or choice is int) and choice >= 0 and choice <= 2 and choice == int(choice) else 0,
	}


func replay_profile() -> Dictionary:
	return opening_profile(_pending_save)


func _ready() -> void:
	if not QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.connect(_on_quest_updated)
	var root: Window = get_tree().root
	if not root.tree_exiting.is_connected(_on_root_tree_exiting):
		root.tree_exiting.connect(_on_root_tree_exiting)
	_world = MAP_BUILDER.load_area_data(LAYOUT.WORLD_DATA_PATH)
	reload_save()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_SAVE_PATH)


func has_reunited_friends() -> bool:
	var past := preload("res://scripts/p7_state.gd").new()
	past.restore(_pending_save.get("quests",{}).get("main_story",{}).get("p7"))
	return past.stage == 15


func has_valid_save() -> bool:
	return not _pending_save.is_empty()


func is_using_backup() -> bool:
	return _using_backup


func reload_save() -> bool:
	if not QuestManager.has_valid_catalog():
		return false
	_primary = _read_candidate(SAVE_PATH)
	var source: Dictionary = _primary
	if _primary["status"] in [FORMAT.Status.MISSING, FORMAT.Status.INVALID]:
		var backup: Dictionary = _read_candidate(BACKUP_SAVE_PATH)
		if backup["status"] == FORMAT.Status.VALID:
			source = backup
	_using_backup = not is_same(source, _primary)
	_pending_save = source.get("data", {})
	_migration_source = source if int(source.get("version", FORMAT.VERSION)) < FORMAT.VERSION else {}
	return has_valid_save()


func begin_new_game() -> bool:
	if not QuestManager.has_valid_catalog():
		return false
	# Clear the recovery copy before the primary so it cannot resurrect a completed reset.
	for path: String in [BACKUP_SAVE_PATH, SAVE_PATH]:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			push_warning("Could not clear save slot: " + path)
			return false
	_primary = {"status": FORMAT.Status.MISSING}
	opening = opening_profile({})
	_pending_save = {}
	_migration_source = {}
	_using_backup = false
	return true


func register_gameplay(
	player: CharacterBody2D, lost_cat: Node2D, inventory_ui: Node, world_clock: Node, area_manager: Node, life_rpg: Node
) -> bool:
	if not QuestManager.has_valid_catalog():
		return false
	_player = player
	_lost_cat = lost_cat
	_inventory_ui = inventory_ui
	_world_clock = world_clock
	_area_manager = area_manager
	_life_rpg = life_rpg
	if not has_valid_save():
		return not has_save_file()

	var cat: Dictionary = _pending_save["cat"]
	var player_position: Vector2 = _area_manager.nearest_walkable_position(
		_player, _vector_from_data(_pending_save["player_position"]), _pending_save["area_id"]
	)
	var cat_position: Vector2 = _area_manager.nearest_walkable_position(
		_lost_cat, _vector_from_data(cat["position"]), cat["area_id"]
	)
	if not player_position.is_finite() or not cat_position.is_finite():
		push_warning("Save has no valid outdoor position in its declared region.")
		return false
	_player.global_position = player_position
	_lost_cat.global_position = cat_position
	# Terrain streaming needs this before the quest and cat state are committed.
	_lost_cat.set("is_following", cat["is_following"])
	return true


func restore_gameplay() -> bool:
	if not has_valid_save():
		return true
	var data: Dictionary = _pending_save
	opening = opening_profile(data)
	_pending_save = {}
	var cat: Dictionary = data["cat"].duplicate()
	cat["position"] = _vector_to_data(_lost_cat.global_position)
	if (
		not InventoryManager.restore_items(data["inventory"], true, data.get("inventory_layout", {}), data.get("life", {}).get("storage", {}))
		or not WalletManager.restore_balance(data["wallet_balance"])
		or not QuestManager.restore_save_data(data["quests"])
		or not _lost_cat.restore_save_data(cat)
	):
		push_warning("Validated gameplay state could not be restored.")
		return false
	if QuestManager.get_quest_status("buy_fish_sauce") == QuestManager.QuestStatus.COMPLETED:
		InventoryManager.grant_ticket()
	_area_manager.restore_world_state(data)
	_life_rpg.restore_save_data(data.get("life", {}))
	_world_clock.restore_minutes(data["time_minutes"])
	_inventory_ui.set_selected_hotbar_index(int(data["selected_hotbar_index"]))
	_player.set_facing(data["player_facing"])
	if data["location_type"] == FORMAT.INTERIOR and not _area_manager.restore_interior_location(data):
		_player.set_facing(data["outdoor_return_facing"])
		push_warning("Interior unavailable; restored its outdoor return position.")
	if _using_backup:
		print("Restored gameplay from savegame.json.bak.")
	return true


func enable_gameplay_saves() -> void:
	_gameplay_active = true


func unregister_gameplay() -> void:
	if _gameplay_active:
		save_game()
	_gameplay_active = false
	_pending_save = {}
	_player = null
	_lost_cat = null
	_inventory_ui = null
	_world_clock = null
	_area_manager = null
	_life_rpg = null


func save_game() -> bool:
	if (
		not _gameplay_active or not is_instance_valid(_player) or not is_instance_valid(_area_manager)
		or _area_manager.is_changing_location()
	):
		return false
	var interior: Dictionary = _area_manager.capture_interior_location()
	var player_position: Vector2 = interior.get("outdoor_position", _player.global_position)
	var cat_position: Vector2 = interior.get("cat_outdoor_position", _lost_cat.global_position)
	var player_region: String = _area_manager.region_at_world_position(player_position)
	var cat_region: String = _area_manager.region_at_world_position(cat_position)
	if player_region.is_empty() or cat_region.is_empty():
		push_warning("Could not save gameplay outside the outdoor regions.")
		return false

	var cat: Dictionary = _lost_cat.get_save_data()
	cat["area_id"] = cat_region
	cat["position"] = _vector_to_data(cat_position)
	if interior.has("cat_local"):
		cat["interior_position"] = _vector_to_data(interior["cat_local"])
	var data: Dictionary = _area_manager.capture_world_state()
	if not opening.name.is_empty() or opening.reply != 0:
		data.opening = opening.duplicate()
	data.merge({
		"version": FORMAT.VERSION,
		"world_id": _world["id"],
		"location_type": FORMAT.LOCATION,
		"area_id": player_region,
		"player_position": _vector_to_data(player_position),
		"player_facing": str(_player.get("last_facing")),
		"inventory": InventoryManager.get_all_items(),
		"inventory_layout": InventoryManager.capture_layout(),
		"wallet_balance": WalletManager.get_balance(),
		"quests": QuestManager.get_save_data(),
		"cat": cat,
		"selected_hotbar_index": _inventory_ui.get_selected_hotbar_index(),
		"time_minutes": _world_clock.get_minutes(),
		"life": _life_rpg.get_save_data(),
	})
	if not interior.is_empty():
		data["location_type"] = FORMAT.INTERIOR
		data["interior_id"] = interior["id"]
		data["interior_position"] = _vector_to_data(interior["player_local"])
		data["outdoor_return_facing"] = interior["outdoor_facing"]
	if not FORMAT.is_valid(data):
		push_warning("Could not save invalid gameplay state.")
		return false
	var written := _write_save_file(data)
	if not written and is_instance_valid(_life_rpg):
		_life_rpg._panel.notify("Chưa ghi được bản lưu. Hãy kiểm tra dung lượng ổ đĩa.", 0, "save")
	return written


func _write_save_file(data: Dictionary) -> bool:
	if not _primary_matches_disk():
		push_warning("Save file changed since it was loaded; keeping the file on disk.")
		return false
	var bytes: PackedByteArray = (JSON.stringify(data, "\t", true, true) + "\n").to_utf8_buffer()
	if bytes == _primary.get("bytes", PackedByteArray()):
		return true
	var pending: String = SAVE_PATH + ".tmp"
	if not _stage_file(pending, bytes):
		return false
	var old_version: int = int(_migration_source.get("version", FORMAT.VERSION))
	if not _migration_source.is_empty():
		var archive: String = SAVE_PATH + ".v%d.bak" % old_version
		if not FileAccess.file_exists(archive) and not _write_backup(archive, _migration_source["bytes"]):
			return false
	if _primary["status"] == FORMAT.Status.VALID and not _write_backup(BACKUP_SAVE_PATH, _primary["bytes"]):
		return false
	if not _primary_matches_disk():
		push_warning("Save file changed during backup; keeping the file on disk.")
		return false
	if not _replace_file(pending, SAVE_PATH):
		return false
	_primary = {"status": FORMAT.Status.VALID, "bytes": bytes}
	_migration_source = {}
	_using_backup = false
	if old_version < FORMAT.VERSION:
		print("Migrated save v", old_version, " to v", FORMAT.VERSION, ".")
	return true


func _read_candidate(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": FORMAT.Status.MISSING}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Could not read save file: " + path)
		return {"status": FORMAT.Status.UNREADABLE}
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	var candidate: Dictionary = FORMAT.decode(bytes, _world)
	candidate["bytes"] = bytes
	if candidate["status"] == FORMAT.Status.INCOMPATIBLE:
		push_warning("Save is incompatible with this game version or world: " + path)
	elif candidate["status"] == FORMAT.Status.INVALID:
		push_warning("Save data is malformed or invalid: " + path)
	return candidate


func _primary_matches_disk() -> bool:
	if _primary["status"] == FORMAT.Status.MISSING:
		return not FileAccess.file_exists(SAVE_PATH)
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	return bytes == _primary.get("bytes", PackedByteArray())


func _write_backup(path: String, bytes: PackedByteArray) -> bool:
	var pending: String = path + ".tmp"
	return _stage_file(pending, bytes) and _replace_file(pending, path)


func _stage_file(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not open temporary save file: " + path)
		return false
	var written: bool = file.store_buffer(bytes)
	file.close()
	if not written or FileAccess.get_file_as_bytes(path) != bytes:
		push_warning("Could not verify temporary save file: " + path)
		return false
	return true


func _replace_file(pending: String, path: String) -> bool:
	var error: Error = DirAccess.rename_absolute(pending, path)
	if error != OK:
		push_warning("Could not replace " + path + ": " + error_string(error))
	return error == OK


func _on_quest_updated(_quest_id: String, _new_status: int) -> void:
	if not _gameplay_active or _save_scheduled:
		return
	_save_scheduled = true
	call_deferred("_save_after_quest_update")


func _save_after_quest_update() -> void:
	_save_scheduled = false
	if not _tree_is_exiting:
		save_game()


func _on_root_tree_exiting() -> void:
	_tree_is_exiting = true
	save_game()


func _exit_tree() -> void:
	if not _tree_is_exiting:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _vector_to_data(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _vector_from_data(value: Dictionary) -> Vector2:
	return Vector2(float(value["x"]), float(value["y"]))
