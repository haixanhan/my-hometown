extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
const BACKUP := SAVE + ".bak"
const V2_ARCHIVE := SAVE + ".v2.bak"
const CAT_QUEST := "find_lost_cat"

var _failures: int = 0
var _finishing: bool = false
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_root: String = OS.get_environment("MYHOMETOWN_PHASE5_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not test_root.contains("phase5-test-") or not user_dir.begins_with(test_root + "/"):
		push_error("Phase 5 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(120.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	_check(_save.begin_new_game(), "clear the isolated slot")
	var v3: String = await _check_migration()
	if not v3.is_empty():
		await _check_round_trip(v3)
		await _check_previous_cat_location(v3)
		await _check_recovery(v3)
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 5 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_migration() -> String:
	var quests: Node = root.get_node("QuestManager")
	var quest_data: Dictionary = quests.get_save_data()
	quest_data["quests"][CAT_QUEST] = {"status": 1, "objective_progress": "following"}
	quest_data["update_order"] = [CAT_QUEST]
	var v2: String = JSON.stringify({
		"version": 2, "area_id": "cho", "player_position": {"x": 25, "y": 351}, "player_facing": "right",
		"cat": {"area_id": "neighborhood", "position": {"x": 1514, "y": 255}, "is_following": true},
		"inventory": {"tra_da": 3}, "wallet_balance": 42000, "quests": quest_data,
		"selected_hotbar_index": 3, "time_minutes": 1155,
	}, "  ") + "\n"
	_write(SAVE, v2)
	var game: Node2D = await _continue_game()
	if game == null:
		return ""
	var player: CharacterBody2D = game.get_node("Player")
	var cat: CharacterBody2D = game.get_node("LostCat")
	_check(player.position == Vector2(1561, 255) and player.get("last_facing") == &"right", "migrate market coordinates and facing")
	_check(cat.position.distance_to(Vector2(1514, 255)) < 10.0 and bool(cat.get("is_following")), "migrate cat's separate region")
	_check(FileAccess.get_file_as_string(SAVE) == v2 and not FileAccess.file_exists(V2_ARCHIVE), "load leaves the original v2 intact")

	var blocked_archive: String = V2_ARCHIVE + ".tmp"
	_check(DirAccess.make_dir_absolute(blocked_archive) == OK, "inject archive write failure")
	_check(not _save.save_game() and FileAccess.get_file_as_string(SAVE) == v2, "migration write failure preserves original")
	_check(DirAccess.remove_absolute(blocked_archive) == OK, "remove archive fixture")
	_check(_save.save_game(), "commit v3 on the next successful save")
	_check(FileAccess.get_file_as_string(V2_ARCHIVE) == v2, "archive retains exact v2 bytes")
	var previous: String = FileAccess.get_file_as_string(SAVE)
	var snapshot: Dictionary = JSON.parse_string(previous)
	_check(snapshot["version"] == 3 and snapshot["world_id"] == "vietnam_town" and snapshot["location_type"] == "outdoor", "v3 world identity")
	_check(snapshot["player_position"] == {"x": 1561.0, "y": 255.0}, "v3 records world coordinates")

	var blocked_backup: String = BACKUP + ".tmp"
	_check(DirAccess.make_dir_absolute(blocked_backup) == OK, "inject rolling backup failure")
	_check(root.get_node("WalletManager").restore_balance(42001), "change progress for backup test")
	_check(not _save.save_game() and FileAccess.get_file_as_string(SAVE) == previous, "backup failure leaves primary unchanged")
	_check(FileAccess.get_file_as_string(BACKUP) == v2, "backup failure leaves last good backup")
	_check(DirAccess.remove_absolute(blocked_backup) == OK, "remove backup fixture")
	_write(SAVE, previous + "\n")
	_check(not _save.save_game() and FileAccess.get_file_as_string(SAVE) == previous + "\n", "external edit is preserved")
	_write(SAVE, previous)
	_check(root.get_node("WalletManager").restore_balance(42000), "restore wallet fixture")

	var vendor: Area2D = game.get_node("NPC_CoMai")
	vendor.position.x += 1.0
	var sprite: AnimatedSprite2D = vendor.get_node("AnimatedSprite2D")
	sprite.play(&"idle_right")
	sprite.pause()
	sprite.set_frame_and_progress(1, 0.25)
	sprite.set("_work_wait", 600.0)
	var area: Node = game.get_node("AreaManager")
	_check(await area.teleport_player(Vector2(320, 304)), "unload market NPC before save")
	_check(game.get_node_or_null("NPC_CoMai") == null, "market NPC is offscreen")
	_check(await area.teleport_player(Vector2(1026, 255)), "save by chunk edge")
	cat.position = Vector2(990, 255)
	var clock: Node = game.get_node("WorldClock")
	var weather: Node = area.get("_street_weather")
	weather.restore_save_data({
		"rain": 0.72, "rain_goal": 0.84, "wetness": 0.52,
		"wind": 18.0, "wind_goal": 25.0, "wind_wait": 8.0, "minutes_until_change": 37,
	}, 1155)
	clock.restore_minutes(1155)
	_check(_save.save_game(), "write v3 with weather and unloaded NPC state")
	var round_trip: String = FileAccess.get_file_as_string(SAVE)
	var latest: Dictionary = JSON.parse_string(round_trip)
	var mai: Dictionary = latest["world_changes"]["npcs"]["NPC_CoMai"]
	_check(mai["position"] == {"x": 1713.0, "y": 134.0}, "persist streamed NPC position by ID")
	_check_paused_pose(mai["performance"], "saved")
	_check(FileAccess.get_file_as_string(V2_ARCHIVE) == v2, "later saves retain migration archive")
	unload_current_scene()
	return round_trip


func _check_round_trip(v3: String) -> void:
	_write(SAVE, v3)
	var game: Node2D = await _continue_game()
	if game == null:
		return
	var area: Node = game.get_node("AreaManager")
	var streamer: Node = area.get_node("ChunkStreamer")
	var cat: CharacterBody2D = game.get_node("LostCat")
	_check(game.get_node("Player").position == Vector2(1026, 255), "restore player at chunk edge")
	_check(cat.position.distance_to(Vector2(990, 255)) < 5.0 and bool(cat.get("is_following")), "restore cat on opposite side of chunk edge")
	_check(streamer.is_active(Vector2i(0, 0)) and streamer.is_active(Vector2i(1, 0)), "load both chunks before input")
	var clock: Node = game.get_node("WorldClock")
	var weather: Dictionary = area.get("_street_weather").get_save_data()
	_check(clock.get_minutes() == 1155 and absf(weather["rain"] - 0.72) < 0.02, "restore night and current rain")
	_check(absf(weather["wetness"] - 0.52) < 0.02 and weather["rain_goal"] == 0.84, "restore wetness and rain target")
	_check(weather["minutes_until_change"] == 37 and absf(weather["wind"] - 18.0) < 0.6, "restore weather countdown and wind")
	_check(root.get_node("WalletManager").get_balance() == 42000, "restore wallet")
	_check(root.get_node("InventoryManager").get_item_quantity("tra_da") == 3, "restore inventory")
	_check(game.get_node("UI/ScreenUI").get_selected_hotbar_index() == 3, "restore hotbar")
	_check(root.get_node("QuestManager").get_objective_progress(CAT_QUEST) == "following", "restore quest progression")
	_check(await area.teleport_player(Vector2(1712, 157)), "reactivate saved market NPC")
	var vendor: Area2D = game.get_node("NPC_CoMai")
	var pose: AnimatedSprite2D = vendor.get_node("AnimatedSprite2D")
	_check(vendor.position == Vector2(1713, 134), "restore Cô Mai's position across sessions")
	await process_frame
	await process_frame
	_check_paused_pose(pose.call("capture_streaming_state"), "restored")
	pose.play()
	await process_frame
	_check(pose.animation == &"rest_right" and pose.is_playing(), "Cô Mai resumes her evening rest facing right")
	unload_current_scene()


func _check_paused_pose(pose: Dictionary, stage: String) -> void:
	_check(
		pose["animation"] == "idle_right" and not pose["playing"]
		and pose["frame"] == 1 and is_equal_approx(pose["progress"], 0.25),
		"Cô Mai's %s paused pose: %s" % [stage, pose]
	)


func _check_previous_cat_location(v3: String) -> void:
	var old: Dictionary = JSON.parse_string(v3)
	old["quests"]["quests"][CAT_QUEST]["objective_progress"] = "not_found"
	old["cat"] = {"area_id": "neighborhood", "position": {"x": 1408, "y": 465}, "is_following": false}
	_write(SAVE, JSON.stringify(old))
	var game: Node2D = await _continue_game()
	if game == null:
		return
	var cat: CharacterBody2D = game.get_node("LostCat")
	var area: Node = game.get_node("AreaManager")
	_check(area.region_at_world_position(cat.global_position) == "cong_vien", "Continue moves an uncaught cat from its old location to the park")
	_check(root.get_node("QuestManager").get_objective_progress(CAT_QUEST) == "not_found" and not cat.get("is_following"), "moving the old cat location preserves the capture objective")
	unload_current_scene()


func _check_recovery(v3: String) -> void:
	_write(BACKUP, v3)
	var future: Dictionary = JSON.parse_string(v3)
	future["version"] = 99
	var future_text: String = JSON.stringify(future)
	_write(SAVE, future_text)
	_check(not _save.reload_save() and not _save.is_using_backup(), "future primary does not fall back to an older backup")
	_check(FileAccess.get_file_as_string(SAVE) == future_text, "future save remains untouched")
	var foreign: Dictionary = JSON.parse_string(v3)
	foreign["world_id"] = "another_world"
	_write(SAVE, JSON.stringify(foreign))
	_check(not _save.reload_save() and not _save.is_using_backup(), "foreign world save is protected")
	var invalid_weather: Dictionary = JSON.parse_string(v3)
	invalid_weather["weather"]["wetness"] = -0.4
	_write(SAVE, JSON.stringify(invalid_weather))
	_check(_save.reload_save() and _save.is_using_backup(), "invalid v3 state selects valid recovery file")

	_write(SAVE, "{broken")
	var game: Node2D = await _continue_game(true)
	if game == null:
		return
	_check(FileAccess.get_file_as_string(SAVE) == "{broken", "backup restore never rewrites primary on read")
	_check(_save.save_game(), "replace corrupt primary with verified v3")
	_check(FileAccess.get_file_as_string(BACKUP) == v3, "recovery preserves the last good backup")
	unload_current_scene()

	_write(SAVE, "{broken")
	_write(BACKUP, "{broken too")
	_check(not _save.reload_save(), "reject primary and backup when both are invalid")
	_write(BACKUP, v3)
	_check(DirAccess.remove_absolute(SAVE) == OK, "remove primary in isolated recovery fixture")
	_check(_save.reload_save() and _save.is_using_backup() and _save.has_save_file(), "recover backup-only slot")
	_check(_save.begin_new_game() and not _save.has_save_file(), "new game clears primary and recovery slot")
	_check(FileAccess.file_exists(V2_ARCHIVE), "new game retains the separate migration archive")


func _continue_game(from_backup: bool = false) -> Node2D:
	if not _save.reload_save() or change_scene_to_file(MENU) != OK:
		_check(false, "load fixture through main menu")
		return null
	await scene_changed
	var button: Button = current_scene.get("continue_button")
	_check(not button.disabled, "Continue enabled")
	if from_backup:
		_check(not button.tooltip_text.is_empty() and _save.is_using_backup(), "Continue identifies backup source")
	button.pressed.emit()
	await scene_changed
	await physics_frame
	await physics_frame
	await physics_frame
	if current_scene == null or current_scene.scene_file_path != GAME:
		_check(false, "outdoor gameplay started")
		return null
	return current_scene as Node2D


func _write(path: String, value: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "write isolated fixture " + path)
	if file != null:
		file.store_string(value)
		file.close()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 5: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 5 smoke could not finish.")
		quit(2)
