extends SceneTree

const MENU := "res://MainMenu.tscn"
const CATALOG := "res://data/world/exploration.json"
const SAVE := "user://savegame.json"

var _failures: int = 0
var _finishing := false
var _game: Node2D
var _player: CharacterBody2D
var _area: Node
var _camera: Camera2D
var _interaction: Node
var _activities: Node
var _explore: Node
var _life: Node
var _clock: Node
var _save: Node
var _quests: Node
var _wallet: Node
var _inventory: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_EXPLORATION_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("exploration-test-") or not directory.begins_with(sandbox + "/"):
		push_error("Exploration smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(120.0).timeout.connect(func() -> void:
		if not _finishing:
			push_error("Exploration smoke timed out.")
			quit(2)
	)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	_wallet = root.get_node("WalletManager")
	_inventory = root.get_node("InventoryManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind()
	_check_sites()
	await _check_focus_and_rest()
	await _check_tea_sale()
	await _check_quest_priority()
	await _check_shortcut()
	await _check_continue()
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Exploration smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _bind() -> void:
	await _wait(0.29)
	_game = current_scene as Node2D
	_player = _game.player
	_camera = _player.get_node("Camera2D")
	_area = _game.area_manager
	_interaction = _game.interaction_manager
	_activities = _game.get_node("QuestActivities")
	_explore = _activities.get_node("TownExploration")
	_life = _game.get_node("LifeRpg")
	_clock = _game.world_clock


func _check_sites() -> void:
	_check(_explore.total() == 17, "all authored exploration points load")
	for id: String in _explore.get("_entries"):
		var position: Vector2 = _explore.site_position(id)
		var region: String = _explore.entry(id)["region"]
		var reachable: Vector2 = _area.nearest_walkable_position(_player, position, region)
		_check(reachable == position, "site %s at %s is reachable, nearest %s" % [id, position, reachable])
	var map: RefCounted = _area.get("_map_data")
	_check(not map.landmarks.has("activity/explore_loi_tat_hoa_giay"), "the unvisited shortcut has no discovery marker")
	_check(Vector2(1120, 1024) not in map.junctions, "the secret crossing is not precharted")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	raw["sites"].append(raw["sites"][0].duplicate())
	_check(_explore.get_script().parse_catalog(raw, _area).is_empty(), "the catalog rejects duplicate stable IDs")


func _check_focus_and_rest() -> void:
	await _go(Vector2(435, 578))
	_player.set_facing("right")
	_check(_target() == "ban_tra_da", "facing the tea counter selects it among overlapping points")
	_player.set_facing("left")
	_check(_target() == "san_tra_da", "turning in place selects the bench")
	var wall := StaticBody2D.new()
	wall.position = Vector2(444, 578)
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(4, 30)
	var collider := CollisionShape2D.new()
	collider.shape = rectangle
	wall.add_child(collider)
	_game.add_child(wall)
	await _wait(0.12)
	_player.set_facing("right")
	await _wait(0.1)
	_check(_target() == "san_tra_da", "the selected point skips a tea counter behind a solid wall")
	_check(_interaction.prompt_text.text.begins_with("Ngồi nghỉ"), "the prompt names the selected bench")
	_life.state.energy = 64
	_clock.restore_minutes(1426)
	await _key(KEY_E)
	_check(_activities.get("_selected") == "san_tra_da", "E opens the same point shown in the prompt")
	_press("Ngồi nghỉ")
	await _wait(3.15)
	_check(_life.state.energy == 70, "bench gains two energy per real second")
	await _wait(7.1)
	_check(_life.state.energy == 84 and _life.action.mode == "sit" and _clock.get_minutes() in [1436, 1437], "Remain seated after recovering 20 points")
	await _key(KEY_E)
	await _key(KEY_E)
	_check(not _disabled("Ngồi nghỉ"), "Scenic seating remains available with no allowance")
	await _key(KEY_ESCAPE)
	await _wait(4.2)
	_check(_clock.get_day() == 2 and _life.outdoor_rest_left() == 20, "midnight renews the bench allowance")
	wall.queue_free()
	await _wait(0.12)
	_check("san_tra_da" in _explore.discovered(), "using the bench records its story")


func _check_tea_sale() -> void:
	_quests.start_quest("buy_fish_sauce")
	_wallet.restore_balance(25000)
	await _visit("ban_tra_da")
	_press("Mua trà đá")
	_check(_wallet.get_balance() == 25000 and not _inventory.has_item("tra_da"), "the counter respects the fish-sauce advance")
	_wallet.restore_balance(28000)
	_press("Mua trà đá")
	_check(_wallet.get_balance() == 25000 and _inventory.get_item_quantity("tra_da") == 1, "successful sale spends only the price and awards one tea")
	await _key(KEY_ESCAPE)


func _check_quest_priority() -> void:
	await _go(_area.region_origin("cho") + Vector2(231, 277))
	_player.set_facing("down")
	_check(_target() == "ro_rau_thom", "a market observation wins when the nearby stall has no pending task")
	_check(_quests.slice.start("q01", (_clock.get_day() - 1) * 1440 + _clock.get_minutes()).is_empty(), "start Q01 for interaction priority")
	_check(_target() == "herbs", "the active ingredient objective receives priority")
	await _key(KEY_E)
	_check(_activities.get("_view") == "point" and _activities.get("_selected") == "herbs", "E opens the ingredient stall")
	await _key(KEY_ESCAPE)


func _check_shortcut() -> void:
	await _go(_explore.site_position("loi_tat_hoa_giay"))
	var prompt: PanelContainer = _interaction.interaction_prompt
	_check(prompt.visible and _interaction.prompt_text.text.contains("Hẻm Hoa Giấy")
		and absf(prompt.get_global_rect().get_center().x - prompt.get_parent().size.x / 2.0) <= 1.0,
		"the long Vietnamese alley prompt stays centered")
	await _visit("loi_tat_hoa_giay")
	await _key(KEY_ESCAPE)
	var map: RefCounted = _area.get("_map_data")
	_check(map.landmarks.has("activity/explore_loi_tat_hoa_giay"), "reading the sign reveals the shortcut on the map")
	var size: int = _explore.discovered().size()
	await _key(KEY_E)
	_check(_explore.discovered().size() == size, "reading the same point again produces one record")
	await _key(KEY_ESCAPE)
	await _walk("ui_down", 0.48)
	_check(_area.get_current_area_id() == "trung_tam" and _player.get_node("Camera2D") == _camera, "walk through the new shortcut in the same camera")
	await _walk("ui_up", 0.5)
	_check(_area.get_current_area_id() == "neighborhood", "walk back through the shortcut")
	await _key(KEY_K)
	_press("Lối tắt Hẻm Hoa Giấy")
	_press("Đặt mốc trên bản đồ")
	_check(map.waypoint == _explore.site_position("loi_tat_hoa_giay"), "K can bring a discovered entry back to the map")


func _check_continue() -> void:
	_check(_save.save_game(), "write a combined save with exploration and quests")
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var format: GDScript = load("res://scripts/save_format.gd")
	var bad: Dictionary = snapshot.duplicate(true)
	bad["life"]["discovered_places"].append("san_tra_da")
	_check(not format.is_valid(bad), "the save validator rejects duplicated discoveries")
	bad = snapshot.duplicate(true)
	bad["life"]["outdoor_rest_used"] = 21
	_check(not format.is_valid(bad), "reject an oversized rest allowance")
	bad["life"].erase("outdoor_rest_used")
	_check(format.is_valid(bad), "older v3 rest flags still validate")
	var legacy := preload("res://scripts/life_state.gd").new()
	legacy.restore(bad.life)
	_check(legacy.rest_left(legacy.last_outdoor_rest_day) == 0, "old used flag spends the day")
	bad["life"].erase("discovered_places")
	bad["life"].erase("last_outdoor_rest_day")
	_check(format.is_valid(bad), "save v3 from before Phase 3 still validates")
	var old: PackedStringArray = _explore.discovered()
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind()
	_check(_explore.discovered() == old, "Continue restores the journal and discovery flags")
	_check(_area.get("_map_data").landmarks.has("activity/explore_loi_tat_hoa_giay"), "Continue restores the shortcut marker")
	_check(_life.state.energy == 84 and _life.outdoor_rest_left() == 20, "Continue retains energy and the new day's allowance")
	_check(_quests.slice.status("q01") == 1 and _quests.get_quest_status("buy_fish_sauce") == 1, "new and legacy quests stay active during exploration")


func _target() -> String:
	var point: Area2D = _interaction.get_prompt_target()
	return String(point.name) if point != null else ""


func _visit(id: String) -> void:
	await _go(_explore.site_position(id))
	await _key(KEY_E)
	_check(_activities.get("_view") == "exploration" and _activities.get("_selected") == id, "E opens %s" % id)


func _go(position: Vector2) -> void:
	_check(await _area.teleport_player(position), "reach " + str(position))
	await _wait(0.22)


func _walk(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _button(prefix: String) -> Button:
	for child: Node in _activities.get("_panel").get("_actions").get_children():
		if child is Button and child.text.begins_with(prefix):
			return child
	return null


func _press(prefix: String) -> void:
	var button: Button = _button(prefix)
	_check(button != null and not button.disabled, "enabled action " + prefix)
	if button != null and not button.disabled:
		button.pressed.emit()


func _disabled(prefix: String) -> bool:
	var button: Button = _button(prefix)
	return button != null and button.disabled


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(0.08)
	event = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	Input.parse_input_event(event)
	await _wait(0.08)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(value: bool, reason: String) -> void:
	if not value:
		_failures += 1
		push_error("Exploration: " + reason)
