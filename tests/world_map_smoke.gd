extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const MENU := "res://MainMenu.tscn"
const SAVE := "user://savegame.json"
const HOME := Vector2(112, 534)
const DESTINATION := Vector2(2200, -55)

var _failures: int = 0
var _finishing: bool = false
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_root: String = OS.get_environment("MYHOMETOWN_PHASE7_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not test_root.contains("phase7-test-") or not user_dir.begins_with(test_root + "/"):
		push_error("Phase 7 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(150.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	_check(_save.begin_new_game(), "clear isolated save")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await _wait(0.18)
	var game: Node2D = current_scene as Node2D
	await _check_map_input(game)
	await _check_quests(game)
	await _check_discovery_and_continue(game)
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 7 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_map_input(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var data: RefCounted = area.get("_map_data")
	var terrain: Node = area.get_node("ChunkStreamer")
	var screen: Control = game.get_node("UI/ScreenUI")
	var map: Control = screen.get_node("WorldMap")
	var radar: Control = screen.get_node("Minimap")
	var clock: Node = game.get_node("WorldClock")
	var player: CharacterBody2D = game.get_node("Player")
	var interaction: Node = game.get_node("UI/InteractionManager")
	var material: ShaderMaterial = radar.get("_material")
	var time_hud: Control = screen.get_node("TimeHUD")
	var wallet: Control = screen.get_node("WalletHUD")
	_check(time_hud.get_global_rect().end.x < wallet.get_global_rect().position.x
		and is_equal_approx(time_hud.position.y, wallet.position.y)
		and wallet.get_global_rect().end.x <= screen.size.x, "time and wallet fit in one HUD row")
	clock.restore_minutes(1200)
	var weather_icon: TextureRect = time_hud.get_node("WeatherIcon")
	_check(weather_icon.texture.region.position.x == 12.0, "the time HUD shows a moon at night")
	clock.set_weather_cloud_cover(0.85)
	_check(weather_icon.texture.region.position.x == 24.0, "rain takes priority over the night icon")
	clock.set_weather_cloud_cover(0.0)
	clock.restore_minutes(420)
	_check(data.get("texture") == material.get_shader_parameter("map_texture"), "both maps share the compiled texture")
	_check(not terrain.is_active(Vector2i(2, -1)) and data.get("texture").get_size() == area.outdoor_bounds().size / 32.0, "chart covers unloaded land")
	_check(data.is_discovered("neighborhood") and not data.is_discovered("cho"), "only spawn region is discovered at first")
	_check(data.get("landmarks").has("player_house") and data.get("landmarks").has("co_hoa_shop"), "both interior entrances are charted")

	screen.open_inventory()
	await _tap(KEY_M)
	_check(not map.visible and screen.is_inventory_open() and not radar.visible, "the maps respect the inventory lock")
	screen.close_inventory()
	await _tap(KEY_K)
	_check(not radar.visible and interaction.is_gameplay_input_locked(), "the radar clears under the discovery journal")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_N)
	_check(not radar.visible and not data.get("minimap_visible"), "N hides the minimap")
	await _tap(KEY_N)
	_check(radar.visible and data.get("minimap_visible"), "N restores the minimap")

	await _tap(KEY_M)
	var canvas: Control = map.get("_canvas")
	_check(map.visible and interaction.is_gameplay_input_locked() and not radar.visible, "M opens a modal map")
	_check(canvas.size.x > 350 and canvas.size.y > 210, "map has usable space at native resolution")
	_check(map.get("_region_buttons")["cho"].tooltip_text == "Chưa khám phá", "market discovery is shown")
	_check(canvas.map_to_world(canvas.world_to_map(DESTINATION)).distance_to(DESTINATION) < 0.01, "projection handles negative world rows")

	var hotbar_before: int = screen.get_selected_hotbar_index()
	var middle: Vector2 = canvas.size * 0.5
	var anchor: Vector2 = canvas.map_to_world(middle)
	await _mouse_button(canvas, middle, MOUSE_BUTTON_WHEEL_UP)
	_check(float(canvas.get("_zoom")) > 1.0 and canvas.map_to_world(middle).distance_to(anchor) < 2.0, "wheel zoom keeps map center")
	_check(screen.get_selected_hotbar_index() == hotbar_before, "map wheel does not scroll the hotbar")
	canvas.fit_world()
	await _click(canvas, canvas.world_to_map(DESTINATION))
	var first_waypoint: Vector2 = data.get("waypoint")
	_check(first_waypoint.distance_to(DESTINATION) < 10.0, "mouse click places a waypoint over a negative row")
	_check(not data.is_discovered("cho"), "placing a waypoint does not discover its region")
	await _click(canvas, canvas.world_to_map(Vector2(-1072, -880)))
	_check(data.get("waypoint") == first_waypoint, "camera padding is not a valid waypoint")
	await _mouse_button(canvas, middle, MOUSE_BUTTON_WHEEL_UP)
	var before_pan: Vector2 = canvas.get("_center")
	var end: Vector2 = middle + Vector2(44, 0)
	await _mouse_button(canvas, middle, MOUSE_BUTTON_LEFT)
	_drag(canvas, middle, end)
	await _mouse_button(canvas, end, MOUSE_BUTTON_LEFT, false)
	_check(Vector2(canvas.get("_center")).distance_to(before_pan) > 40.0, "drag pans a zoomed chart")
	_check(data.get("waypoint") == first_waypoint, "drag release does not place a marker")
	await _mouse_button(canvas, middle, MOUSE_BUTTON_RIGHT)
	_check(not Vector2(data.get("waypoint")).is_finite(), "right click clears the waypoint")
	_check(data.set_waypoint(DESTINATION), "restore a marker for save and reload checks")

	var time_before: int = clock.get_minutes()
	var player_before: Vector2 = player.global_position
	Input.action_press("ui_right")
	await _wait(1.2)
	Input.action_release("ui_right")
	_check(player.global_position == player_before and clock.get_minutes() == time_before, "modal map pauses movement and clock")
	await _tap(KEY_ESCAPE)
	_check(not map.visible and not interaction.is_gameplay_input_locked() and radar.visible, "Esc closes the map and restores controls")
	await _click(radar, Vector2(49, 49))
	_check(map.visible, "clicking the circular minimap opens the world map")
	await _tap(KEY_M)


func _check_quests(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var data: RefCounted = area.get("_map_data")
	var quests: Node = root.get_node("QuestManager")
	var npcs: Dictionary = data.get("npc_positions")
	_check(data.quest_markers().is_empty(), "unstarted quests have no objective pins")
	_check(quests.start_quest("deliver_bread"), "start bread quest")
	_check(quests.start_quest("buy_fish_sauce"), "start grocery quest")
	_check(quests.start_quest("find_lost_cat"), "start cat quest")
	var radar: Control = game.get_node("UI/ScreenUI/Minimap")
	var player: Vector2 = area.player_map_position()
	var saved_waypoint: Vector2 = data.waypoint
	var edge: Dictionary = radar.edge_marker(player, data.quest_markers())
	_check(edge.get("position") == saved_waypoint, "a distant waypoint has priority over the quest on the rim")
	data.clear_waypoint()
	edge = radar.edge_marker(player, data.quest_markers())
	_check(edge.get("position") == game.get_node("LostCat").global_position, "the rim points toward the active distant quest without a waypoint")
	_check(data.set_waypoint(saved_waypoint), "preserve the waypoint for Continue")
	await _tap(KEY_M)
	var targets: Dictionary = _quest_targets(data)
	_check(targets.size() == 3 and targets.get("deliver_bread") == npcs["NPC_KhachHang"], "bread target starts at customer")
	_check(targets.get("buy_fish_sauce") == Vector2(432, 176), "fish sauce points to store door")
	_check(targets.get("find_lost_cat") == game.get_node("LostCat").global_position, "cat objective appears at outdoor cat")
	quests.set_ready_to_complete("deliver_bread")
	_check(quests.set_objective_progress("buy_fish_sauce", "has_fish_sauce"), "advance fish sauce objective")
	_check(quests.set_objective_progress("find_lost_cat", "following"), "advance cat objective")
	targets = _quest_targets(data)
	_check(targets.get("deliver_bread") == npcs["NPC_CoLan"], "bread return points to Cô Lan")
	_check(targets.get("buy_fish_sauce") == npcs["NPC_BaSau"] and targets.get("find_lost_cat") == npcs["NPC_BacTu"], "return objectives follow quest state")
	quests.complete_quest("deliver_bread")
	var map: Control = game.get_node("UI/ScreenUI/WorldMap")
	_check(not _quest_targets(data).has("deliver_bread") and not map.get("_quest_buttons")["deliver_bread"].visible, "completed quest disappears from map and sidebar")
	await _tap(KEY_M)


func _check_discovery_and_continue(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var data: RefCounted = area.get("_map_data")
	_check(await area.teleport_player(Vector2(1495, 255)), "start on the road to market")
	Input.action_press("ui_right")
	await _wait(0.5)
	Input.action_release("ui_right")
	_check(area.get_current_area_id() == "cho" and data.is_discovered("cho"), "walking across the seam discovers the market")
	_check(await area.teleport_player(HOME), "return to the house")
	await _wait(0.12)
	await _tap(KEY_E, 0.56)
	_check(area.is_player_indoors(), "enter the house for indoor map coverage")
	await _tap(KEY_M)
	var map: Control = game.get_node("UI/ScreenUI/WorldMap")
	_check(map.visible and area.player_map_position() == HOME, "indoor map anchors at outdoor door")
	_check(map.get("_location").text.begins_with("Trong nhà") and map.get("_region_buttons")["cho"].tooltip_text == "Đã khám phá", "indoor context and known region appear")
	await _tap(KEY_N)
	await _tap(KEY_M)
	_check(_save.save_game(), "save chart state inside the house")
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var marker: Dictionary = snapshot["world_map"]["waypoint"]
	_check(snapshot["world_map"]["discovered_regions"] == ["cho", "neighborhood"] and not snapshot["world_map"]["minimap_visible"], "save both regions and minimap preference")
	_check(Vector2(marker["x"], marker["y"]) == DESTINATION, "save world waypoint")
	var legacy: Dictionary = snapshot.duplicate(true)
	legacy.erase("world_map")
	var format: GDScript = load("res://scripts/save_format.gd")
	_check(format.is_valid(legacy), "earlier v3 remains valid without map fields")
	legacy["world_map"] = {"discovered_regions": [], "minimap_visible": true, "waypoint": {"x": "bad", "y": 5}}
	_check(not format.is_valid(legacy), "invalid waypoint data is rejected")
	unload_current_scene()
	_check(_save.reload_save(), "reload saved chart")
	if change_scene_to_file(MENU) != OK:
		_on_timeout()
		return
	await scene_changed
	var button: Button = current_scene.get("continue_button")
	button.pressed.emit()
	await scene_changed
	await _wait(0.15)
	game = current_scene as Node2D
	area = game.get_node("AreaManager")
	data = area.get("_map_data")
	_check(area.is_player_indoors() and data.get("waypoint") == DESTINATION, "Continue restores the room and waypoint")
	_check(data.is_discovered("cho") and not data.get("minimap_visible"), "Continue restores exploration and minimap")


func _quest_targets(data: RefCounted) -> Dictionary:
	var targets: Dictionary = {}
	for marker: Dictionary in data.quest_markers():
		targets[marker["id"]] = marker["position"]
	return targets


func _tap(key: Key, seconds: float = 0.05) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(seconds)
	event = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	Input.parse_input_event(event)
	await process_frame


func _click(canvas: Control, local: Vector2) -> void:
	await _mouse_button(canvas, local, MOUSE_BUTTON_LEFT)
	await _mouse_button(canvas, local, MOUSE_BUTTON_LEFT, false)


func _mouse_button(canvas: Control, local: Vector2, button: MouseButton, pressed: bool = true) -> void:
	var event := InputEventMouseButton.new()
	event.position = canvas.get_global_transform_with_canvas() * local
	event.global_position = event.position
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame


func _drag(canvas: Control, from: Vector2, to: Vector2) -> void:
	var transform: Transform2D = canvas.get_global_transform_with_canvas()
	var event := InputEventMouseMotion.new()
	event.position = transform * to
	event.global_position = event.position
	event.relative = event.position - transform * from
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 7: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 7 smoke could not finish.")
		quit(2)
