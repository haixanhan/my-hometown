extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const MENU := "res://MainMenu.tscn"
const WORLD := "res://data/world/world.json"
const SAVE := "user://savegame.json"
const DOCK := Vector2(2896, -400)
const DEEP_WATER := Vector2(2960, -400)
const PADDING := Vector2(-1072, -880)
const LANDMARK_REGIONS: Array[String] = [
	"truong_hoc", "cong_vien", "trung_tam", "ben_xe", "canh_dong", "ngoai_o", "bo_song",
]

var _failures: int = 0
var _finishing: bool = false
var _save: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_PHASE9_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("phase9-test-") or not user_dir.begins_with(sandbox + "/"):
		push_error("Phase 9 smoke requires an isolated user-data directory.")
		quit(2)
		return
	create_timer(150.0).timeout.connect(_on_timeout)
	_save = root.get_node("SaveManager")
	_check(_save.begin_new_game(), "clear isolated save")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await _wait(0.25)
	var game: Node2D = await _continue_from_v2()
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORLD))
	_check(definition["seams"].size() == 13, "the outdoor network includes the garden alley shortcut")
	_check_dividers(game)
	_check_vehicle_surfaces()
	await _check_street_bends(game)
	await _check_seams(game, definition)
	await _check_suburb(game)
	await _check_landmarks_and_water(game)
	await _check_continue(game)
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 9 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _continue_from_v2() -> Node2D:
	var quests: Node = root.get_node("QuestManager")
	_check(quests.start_quest("deliver_bread"), "start the bread quest for the v2 fixture")
	root.get_node("InventoryManager").add_item("banh_mi")
	_check(_save.save_game(), "produce an active-quest fixture through gameplay")
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	fixture["version"] = 2
	for field: String in ["world_id", "location_type", "weather", "world_changes", "world_map", "life"]:
		fixture.erase(field)
	unload_current_scene()
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(fixture))
	file.close()
	_check(_save.reload_save(), "read the previous world save before the nine-Region trip")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _wait(0.35)
	var game: Node2D = current_scene
	var quest_hud: Panel = game.get_node("UI/ScreenUI/QuestHUD")
	_check(quest_hud.visible and quest_hud.quest_title.text == quests.get_quest_title("deliver_bread"),
		"Continue shows the old active quest in the compact HUD")
	return game


func _check_vehicle_surfaces() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunks/index.json"))
	var cells: PackedByteArray = Marshalls.base64_to_raw(index["minimap"])
	var origin := Vector2i(int(index["bounds"]["origin"][0]), int(index["bounds"]["origin"][1]))
	var width: int = index["bounds"]["size"][0]
	for id: String in ["neighborhood/lanes/0", "neighborhood/lanes/1", "trung_tam/lanes/0"]:
		var points: Array = index["routes"][id]["points"]
		var columns := Vector2i(29, 47) if id.begins_with("trung_tam") else Vector2i(10, 22)
		var off_road: Dictionary = {}
		for segment in range(1, points.size()):
			var start := Vector2(points[segment - 1][0], points[segment - 1][1])
			var finish := Vector2(points[segment][0], points[segment][1])
			var steps: int = maxi(1, ceili(start.distance_to(finish) / 4.0))
			for step in range(steps + 1):
				var point: Vector2 = start.lerp(finish, float(step) / steps) / 32.0
				var tile := Vector2i(floori(point.x), floori(point.y))
				if tile.x < columns.x or tile.x > columns.y:
					continue
				var local: Vector2i = tile - origin
				if cells[local.y * width + local.x] not in [3, 4]:
					off_road[tile] = true
		_check(off_road.is_empty(), "%s stays on asphalt and road crossings at its bends: %s" % [id, str(off_road.keys())])


func _check_street_bends(game: Node2D) -> void:
	var area: Node = game.area_manager
	var player: CharacterBody2D = game.player
	_check(await area.teleport_player(Vector2(437, 256)), "reach the former direct road")
	await _walk("ui_right", 0.85)
	_check(player.position.x < 479.0, "the flower shop interrupts the old straight road")
	await _walk_bend(player, [
		Vector2(384, 256), Vector2(384, 384), Vector2(672, 384),
		Vector2(672, 256), Vector2(741, 256),
	], "flower shop")

	var center: Vector2 = area.region_origin("trung_tam")
	_check(await area.teleport_player(center + Vector2(1032, 385)), "reach the former road to the bus station")
	await _walk("ui_right", 0.72)
	_check(player.position.x < center.x + 1152.0, "the bookstore interrupts the straight route to the bus station")
	var turn: Array[Vector2] = []
	for point: Vector2 in [Vector2(993, 385), Vector2(993, 480), Vector2(1442, 480), Vector2(1442, 418), Vector2(1573, 418)]:
		turn.append(center + point)
	await _walk_bend(player, turn, "bookstore")
	_check(area.get_current_area_id() == "ben_xe", "the detour still leads through the bus station seam")

	var station: Vector2 = area.region_origin("ben_xe")
	_check(await area.teleport_player(station + Vector2(1200, 183)), "reach the market approach to the bus station")
	await _walk("ui_down", 0.65)
	_check(player.position.y < station.y + 224.0, "the grocery stops the old straight route from the market")
	var market_turn: Array[Vector2] = []
	for point: Vector2 in [Vector2(1200, 184), Vector2(1072, 184), Vector2(1072, 370), Vector2(1095, 370)]:
		market_turn.append(station + point)
	await _walk_bend(player, market_turn, "bus station grocery")


func _walk_bend(player: CharacterBody2D, points: Array[Vector2], label: String) -> void:
	for point: Vector2 in points:
		for horizontal: bool in [true, false]:
			var span := (point - player.global_position).abs()
			var pixels := span.x if horizontal else span.y
			var budget := ceili(pixels * Engine.physics_ticks_per_second / float(player.get_script().SPEED))
			for attempt in budget + 4:
				var offset: Vector2 = point - player.global_position
				var distance: float = offset.x if horizontal else offset.y
				if absf(distance) <= 3.5:
					break
				var action: StringName = (&"ui_right" if distance > 0 else &"ui_left") if horizontal else (&"ui_down" if distance > 0 else &"ui_up")
				Input.action_press(action)
				await physics_frame
				Input.action_release(action)
		if player.global_position.distance_to(point) > 6.0:
			_check(false, "%s bend is walkable to %s, reached %s" % [label, point, player.global_position])
			return


func _check_dividers(game: Node2D) -> void:
	var layout: RefCounted = game.area_manager.get("_world")
	var perimeter := game.get_node("Boundaries/OutdoorPerimeter")
	var space := game.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	var count := 0
	for wall: Rect2 in layout.perimeter_walls():
		if not layout.is_divider_wall(wall):
			continue
		var step := Vector2.DOWN if wall.size.x == 2.0 else Vector2.RIGHT
		var length := int(maxf(wall.size.x, wall.size.y)) - 2
		for offset in range(16, length, 32):
			query.position = wall.position + Vector2.ONE + step * offset
			var blocked := false
			for hit: Dictionary in space.intersect_point(query):
				if hit.collider == perimeter:
					blocked = true
					break
			_check(blocked, "outdoor divider collision at " + str(query.position))
			count += 1
	print("Closed divider cells checked: ", count)


func _check_seams(game: Node2D, world: Dictionary) -> void:
	var area: Node = game.get_node("AreaManager")
	var player: CharacterBody2D = game.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	var bounds := Rect2(-1088, -896, 4160, 2752)
	_check(area.outdoor_bounds() == bounds, "camera includes the new north, west, and south districts")
	for seam: Dictionary in world["seams"]:
		var a: Array = seam["edge"][0]
		var b: Array = seam["edge"][1]
		var midpoint := Vector2(float(a[0] + b[0]), float(a[1] + b[1])) * 16.0
		var vertical: bool = a[0] == b[0]
		var direction: Vector2 = Vector2.RIGHT if vertical else Vector2.DOWN
		var home: String = area.region_at_world_position(midpoint - direction * 40.0)
		var destination: String = area.region_at_world_position(midpoint + direction * 40.0)
		_check(home in seam["regions"] and destination in seam["regions"] and home != destination, "the entrance matches its two declared Regions")
		_check(await area.teleport_player(midpoint - direction * 40.0), "stand on the approach from " + home)
		await _walk("ui_right" if vertical else "ui_down", 0.46)
		_check(area.get_current_area_id() == destination, "walk %s → %s at %s" % [home, destination, player.position])
		await _walk("ui_left" if vertical else "ui_up", 0.46)
		_check(area.get_current_area_id() == home, "walk back %s → %s" % [destination, home])
	_check(camera.limit_left == bounds.position.x and camera.limit_top == bounds.position.y and camera.limit_bottom == bounds.end.y, "camera bounds remain continuous across all seams")
	_check(current_scene == game and get_nodes_in_group("lost_cat").size() == 1, "the scene and the quest cat are shared by all districts")
	var stream: Node = area.get_node("ChunkStreamer")
	await _wait(1.6)
	var active: int = stream.status_counts()["active"]
	_check(active <= 9 and stream.unloaded_total > 0 and not stream.is_active(Vector2i(-2, -1)), "distant chunks unload after the route")
	print("Phase 9 seam route. Loads: %d, unloads: %d, active after settling: %d, transient peak: %d" % [
		stream.loaded_total, stream.unloaded_total, active, stream.peak_active,
	])


func _check_suburb(game: Node2D) -> void:
	var area: Node = game.area_manager
	var player: CharacterBody2D = game.player
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	var origin: Vector2 = area.region_origin("ngoai_o")
	_check(await area.teleport_player(Vector2(672, 65)), "stand below the northern seam")
	await _walk("ui_up", 0.82)
	_check(area.get_current_area_id() == "ngoai_o" and player.position.y < 0 and sprite.is_visible_in_tree(),
		"the same player sprite stays active after crossing into the suburbs")
	for layer: String in ["Ground", "Roads", "Buildings"]:
		var terrain: CanvasItem = game.get_node("Environment/" + layer)
		_check(_effective_z(terrain) < _effective_z(sprite), layer + " must draw below actors at negative world Y")
	var foreground: CanvasItem = game.get_node("Environment/Foreground")
	_check(_effective_z(foreground) > _effective_z(sprite), "roof details stay above actors")
	_check(player.get_global_transform_with_canvas().origin.is_finite(), "camera projection stays finite across the north seam")

	var landing: Vector2 = origin + Vector2(736, 354)
	_check(await area.teleport_player(landing), "reach the south landing of the new bridge")
	await _walk_bend(player, [origin + Vector2(736, 160)], "suburb bridge")
	await _walk_bend(player, [landing], "suburb bridge return")
	var bank: Vector2 = origin + Vector2(784, 344)
	_check(await area.teleport_player(bank), "reach the rice field beside the river")
	await _walk("ui_up", 0.44)
	_check(player.position.y >= origin.y + 319.0, "deep river water blocks walking beside the bridge")
	_check(not await area.teleport_player(origin + Vector2(791, 270)), "outdoor placement rejects the river channel")

	_check(await area.teleport_player(origin + Vector2(417, 486)), "reach the commons uphill from the fields")
	await _wait(0.26)
	var visible: Dictionary = {}
	var life: Node = area.get("_street_life")
	for actor: RefCounted in life.get("_actors"):
		if actor.mode in [&"buffalo", &"cow"] and actor.sprite != null:
			visible[actor.mode] = true
			_check(actor.sprite.texture.resource_path.ends_with("suburb_livestock.png"), "livestock uses its own atlas")
			for segment in range(1, actor.route.size()):
				var start: Vector2 = actor.route[segment - 1]
				var end: Vector2 = actor.route[segment]
				for step in 13:
					var point: Vector2 = start.lerp(end, float(step) / 12.0)
					_check(area._is_walkable(point, Rect2(-8, -2, 16, 8)), "livestock route stays on dry unobstructed ground")
	_check(visible.has(&"buffalo") and visible.has(&"cow"), "both species materialize around the pasture")


func _effective_z(item: CanvasItem) -> int:
	var value: int = item.z_index
	var parent: CanvasItem = item.get_parent() as CanvasItem
	if item.z_as_relative and parent != null:
		value += _effective_z(parent)
	return value


func _check_landmarks_and_water(game: Node2D) -> void:
	var area: Node = game.get_node("AreaManager")
	var player: CharacterBody2D = game.get_node("Player")
	var data: RefCounted = area.get("_map_data")
	var map: Control = game.get_node("UI/ScreenUI/WorldMap")
	_check(data.get("texture").get_size() == Vector2(130, 86), "compiled minimap covers the expanded world")
	for region: String in LANDMARK_REGIONS:
		var landmark: Dictionary = data.get("landmarks").get("area/" + region, {})
		_check(not landmark.is_empty() and data.is_discovered(region), region + " has a charted landmark and is discovered on foot")
		if not landmark.is_empty():
			_check(await area.teleport_player(landmark["position"]), region + " landmark is reachable")
	_check(not data.set_waypoint(PADDING), "the map rejects waypoints in the camera padding")

	_check(await area.teleport_player(DOCK), "the wooden landing over water is walkable")
	await _walk("ui_right", 0.55)
	_check(player.global_position.x >= DOCK.x and player.global_position.x < 2912, "native water collision stops the player at the edge of the landing")
	_check(not await area.teleport_player(DEEP_WATER), "spawn validation rejects a point in the river")
	_check(await area.teleport_player(DOCK) and data.set_waypoint(DOCK), "set a waypoint on the new riverside path")
	map.open_map()
	await _wait(0.15)
	var scroll: ScrollContainer = map.find_child("RegionList", true, false) as ScrollContainer
	_check(map.visible and map.get("_region_buttons").size() == 9, "all nine Regions are in the map")
	_check(scroll != null and scroll.get_v_scroll_bar().max_value > scroll.size.y, "the Region list scrolls inside the map overlay")
	if scroll != null:
		scroll.scroll_vertical = 999
		await _wait(0.08)
		_check(scroll.scroll_vertical > 0 and map.get("_close_button").global_position.y < 80.0, "the list scrolls while the map controls stay visible")
	map.close_map()


func _check_continue(game: Node2D) -> void:
	_check(_save.save_game(), "save the player on the new riverside landing")
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(snapshot["version"] == 3 and snapshot["area_id"] == "bo_song" and snapshot["cat"]["area_id"] == "cong_vien", "save uses separate Regions for the player and the quest cat")
	unload_current_scene()
	_check(_save.reload_save(), "reload expanded world save")
	if change_scene_to_file(MENU) != OK:
		_on_timeout()
		return
	await scene_changed
	var button: Button = current_scene.get("continue_button")
	button.pressed.emit()
	await scene_changed
	await _wait(0.2)
	game = current_scene as Node2D
	var area: Node = game.get_node("AreaManager")
	var data: RefCounted = area.get("_map_data")
	_check(area.get_current_area_id() == "bo_song" and game.get_node("Player").position == DOCK, "Continue restores the precise position in the new Region")
	_check(data.get("waypoint") == DOCK and data.capture()["discovered_regions"].size() == 9, "Continue restores exploration and the new waypoint")
	var quests: Node = root.get_node("QuestManager")
	_check(quests.get_quest_status("deliver_bread") == quests.QuestStatus.ACTIVE
		and root.get_node("InventoryManager").has_item("banh_mi"),
		"the migrated bread objective and item survive the full trip and Continue")


func _walk(action: StringName, duration: float) -> void:
	Input.action_press(action)
	await _wait(duration)
	Input.action_release(action)
	await _wait(0.16)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 9: " + message)


func _on_timeout() -> void:
	if not _finishing:
		push_error("Phase 9 smoke could not finish.")
		quit(2)
