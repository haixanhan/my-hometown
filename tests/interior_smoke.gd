extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
const HOME_DOOR := Vector2(112, 534)
const SHOP_DOOR := Vector2(432, 176)
const CAT_QUEST := "find_lost_cat"
const FISH_QUEST := "buy_fish_sauce"

var _failures: int = 0
var _finishing: bool = false
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_root: String = OS.get_environment("MYHOMETOWN_PHASE6_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not test_root.contains("phase6-test-") or not user_dir.begins_with(test_root + "/"):
		push_error("Phase 6 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(150.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	_check(_save.begin_new_game(), "clear isolated save")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await _wait(0.15)
	var game: Node2D = current_scene as Node2D
	await _check_home(game)
	var written: Dictionary = await _check_shop(game)
	if not written.is_empty():
		await _check_continue(written)
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 6 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_home(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var interiors: Node = area.get_node("Interiors")
	var terrain: Node = area.get_node("ChunkStreamer")
	var player: CharacterBody2D = game.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	var clock: Node = game.get_node("WorldClock")
	var cat: CharacterBody2D = game.get_node("LostCat")
	var cat_spawn: Vector2 = cat.global_position
	var radar: Control = game.get_node("UI/ScreenUI/Minimap")
	var interaction: Node = game.get_node("UI/InteractionManager")
	clock.restore_minutes(19 * 60)
	_check(await area.teleport_player(HOME_DOOR), "reach house door on foot-accessible paving")
	player.set_facing("left")
	await _wait(0.15)
	_check(interaction.get("prompt_text").text == "Vào nhà", "house door shows E prompt")
	_interact(true)
	await _wait(0.06)
	_check(interiors.is_transitioning() and interaction.is_gameplay_input_locked(), "door locks gameplay during fade")
	_check(not _save.save_game(), "transition cannot write a partial location")
	await _wait(0.5)
	_interact(false)
	_check(interiors.capture_location().get("id") == "player_house", "E opens the house")
	if not interiors.is_inside():
		return
	var room: Node2D = interiors.get("_room")
	_check(camera.zoom == Vector2(2, 2) and camera.limit_right - camera.limit_left == 384, "house camera bounds and zoom")
	_check(not radar.visible and not area.get("_street_weather").visible, "indoor scene hides outdoor minimap and rain")
	_check(not cat.visible and cat.global_position == cat_spawn, "stationary quest cat remains outdoors")
	Input.action_press("ui_up")
	await _wait(0.55)
	Input.action_release("ui_up")
	var stopped_y: float = room.to_local(player.global_position).y
	_check(stopped_y >= 133.0 and stopped_y < 151.0, "table collision stops player")
	Input.action_press("ui_down")
	await _wait(0.55)
	Input.action_release("ui_down")
	await _wait(0.1)
	_check(clock.get_minutes() > 19 * 60, "time progresses indoors")
	terrain.get("_failed")[Vector2i.ZERO] = true
	await _press_interact()
	_check(interiors.is_inside() and not interaction.is_gameplay_input_locked(), "failed outdoor load keeps room usable")
	terrain.get("_failed").erase(Vector2i.ZERO)
	_interact(true)
	await _wait(0.75)
	_check(not interiors.is_inside() and player.global_position == HOME_DOOR, "exit restores exact outdoor position")
	_check(player.get("last_facing") == &"left", "exit restores outdoor facing")
	_check(camera.zoom == Vector2.ONE and camera.limit_right == 3072 and terrain.is_active(Vector2i.ZERO), "outdoor view and collision are ready")
	_check(radar.visible and area.get("_street_weather").visible, "outdoor effects return")
	await _wait(0.25)
	_check(not interiors.is_inside(), "held E does not immediately reopen door")
	_interact(false)


func _check_shop(game: Node2D) -> Dictionary:
	var area: Node = game.get_node("AreaManager")
	var interiors: Node = area.get_node("Interiors")
	var player: CharacterBody2D = game.get_node("Player")
	var cat: CharacterBody2D = game.get_node("LostCat")
	var co_hoa: Area2D = game.get_node("NPC_CoHoa")
	var co_hoa_outdoor: Vector2 = co_hoa.global_position
	var quests: Node = root.get_node("QuestManager")
	var wallet: Node = root.get_node("WalletManager")
	var shop: Control = game.get_node("UI/ScreenUI/ShopWindow")
	var interaction: Node = game.get_node("UI/InteractionManager")
	_check(await area.teleport_player(SHOP_DOOR), "reach grocery entrance")
	player.set_facing("up")
	_check(quests.start_quest(CAT_QUEST) and quests.set_objective_progress(CAT_QUEST, "following"), "set up following quest cat")
	var cat_state: Dictionary = cat.get_save_data()
	cat_state["is_following"] = true
	cat_state["position"] = {"x": 459, "y": 201}
	_check(cat.restore_save_data(cat_state), "place following cat near the door")
	_check(quests.start_quest(FISH_QUEST) and wallet.restore_balance(25000), "set up fish sauce purchase")
	await _wait(0.12)
	_check(interaction.get("prompt_text").text == "Vào tiệm Cô Hoa", "shop entrance wins over overlapping NPC prompt")
	await _press_interact()
	_check(interiors.capture_location().get("id") == "co_hoa_shop" and not shop.visible, "E enters grocery instead of opening checkout")
	if not interiors.is_inside():
		return {}
	var room: Node2D = interiors.get("_room")
	_check(co_hoa.global_position == room.get_node("Keeper").global_position and co_hoa.can_process(), "same Cô Hoa now operates indoors")
	_check(cat.visible and bool(cat.get("is_following")) and interiors.contains_position(cat.global_position), "single following cat transfers indoors")
	_check(get_nodes_in_group("lost_cat").size() == 1, "quest cat is never duplicated")
	player.global_position = room.to_global(Vector2(284, 139))
	await _wait(0.15)
	await _press_interact(0.15)
	_check(shop.visible, "E opens existing checkout from inside")
	_check(shop.purchase_item("nuoc_mam") and wallet.get_balance() == 0, "purchase uses existing stock and wallet")
	_check(quests.get_objective_progress(FISH_QUEST) == "has_fish_sauce", "purchase advances original quest")
	shop.close_shop()
	player.set_facing("right")
	_check(_save.save_game(), "save from the interior")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(written["version"] == 3 and written.get("location_type") == "interior", "write interior extension to v3")
	_check(written["player_position"] == {"x": 432.0, "y": 176.0}, "save true outdoor return point")
	_check(written["interior_position"] == {"x": 284.0, "y": 139.0} and written["cat"].has("interior_position"), "save local indoor positions")
	var saved_keeper: Dictionary = written["world_changes"]["npcs"]["NPC_CoHoa"]["position"]
	_check(Vector2(saved_keeper["x"], saved_keeper["y"]) == co_hoa_outdoor, "save keeper's outdoor anchor")
	return written


func _check_continue(written: Dictionary) -> void:
	unload_current_scene()
	_write_fixture(written)
	var game: Node2D = await _continue_game()
	if game == null:
		return
	var player: CharacterBody2D = game.get_node("Player")
	var area: Node = game.get_node("AreaManager")
	var interiors: Node = area.get_node("Interiors")
	var cat: CharacterBody2D = game.get_node("LostCat")
	_check(interiors.is_inside() and interiors.capture_location().get("id") == "co_hoa_shop", "Continue resumes inside the shop")
	if not interiors.is_inside():
		return
	var room: Node2D = interiors.get("_room")
	_check(room.to_local(player.global_position) == Vector2(284, 139) and player.get("last_facing") == &"right", "restore local player position and direction")
	_check(bool(cat.get("is_following")) and interiors.contains_position(cat.global_position), "restore following cat indoors")
	_check(root.get_node("InventoryManager").has_item("nuoc_mam"), "indoor purchase survives reload")
	player.global_position = room.get_node("Exit").global_position - Vector2(0, 15)
	await _wait(0.16)
	await _press_interact(0.75)
	_check(not interiors.is_inside() and player.global_position == SHOP_DOOR, "shop exit restores original entry point")
	_check(player.get("last_facing") == &"up" and area.region_at_world_position(cat.global_position) == "neighborhood", "restore outdoor facing and cat position")
	_check(game.get_node("NPC_CoHoa").global_position == Vector2(430, 190), "keeper returns to outdoor position")
	unload_current_scene()
	written["interior_id"] = "retired_room"
	_write_fixture(written)
	game = await _continue_game()
	if game != null:
		area = game.get_node("AreaManager")
		_check(not area.get_node("Interiors").is_inside() and game.get_node("Player").global_position == SHOP_DOOR, "unavailable room falls back to recorded outdoor entrance")


func _continue_game() -> Node2D:
	if not _save.reload_save() or change_scene_to_file(MENU) != OK:
		_check(false, "open Continue")
		return null
	await scene_changed
	var button: Button = current_scene.get("continue_button")
	_check(not button.disabled, "Continue recognizes the location")
	button.pressed.emit()
	await scene_changed
	await _wait(0.12)
	if current_scene == null or current_scene.scene_file_path != GAME:
		_check(false, "resume gameplay")
		return null
	return current_scene as Node2D


func _write_fixture(data: Dictionary) -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "", true, true))
	file.close()


func _press_interact(seconds: float = 0.55) -> void:
	_interact(true)
	await _wait(seconds)
	_interact(false)
	await process_frame


func _interact(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = pressed
	Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 6: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 6 smoke could not finish.")
		quit(2)
