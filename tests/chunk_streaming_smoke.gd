extends SceneTree

const GAME := "res://scenes/neighborhood_gameplay.tscn"
const PACK := "res://data/world/chunks"
const BUILDER = preload("res://scripts/area_map_builder.gd")
const CATALOG = preload("res://scripts/chunk_catalog.gd")
const STREAMER = preload("res://scripts/chunk_streamer.gd")
const WEST := Vector2(320, 304)
const EAST := Vector2(2105, 255)
const TREE_CELL := Vector2i(1, 3)
const COURTYARD_CELL := Vector2i(13, 17)

var _failures: int = 0
var _finishing: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox_root: String = OS.get_environment("MYHOMETOWN_PHASE3_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var user_dir: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox_root.contains("phase3-test-") or not user_dir.begins_with(sandbox_root + "/"):
		push_error("Phase 3 smoke requires an isolated user-data directory.")
		quit(2)
		return

	var stress: bool = "--stress" in OS.get_cmdline_user_args()
	create_timer(780.0 if stress else 100.0).timeout.connect(_on_timeout)
	_check(root.get_node("SaveManager").begin_new_game(), "start isolated new game")
	if change_scene_to_file(GAME) != OK:
		_on_timeout()
		return
	await scene_changed
	await physics_frame
	await physics_frame
	await physics_frame
	var game: Node2D = current_scene as Node2D
	var area: Node = game.get_node("AreaManager")
	var streamer: Node = area.get_node("ChunkStreamer")
	var player: CharacterBody2D = game.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	var cat: Node2D = game.get_node("LostCat")
	var props: TileMapLayer = game.get_node("Props")
	var roads: TileMapLayer = game.get_node("Environment/Roads")
	var weather: Node = area.get("_street_weather")
	var radar: Control = game.get_node("UI/ScreenUI/Minimap")
	var material: ShaderMaterial = radar.get("_material")
	var map_texture: Texture2D = material.get_shader_parameter("map_texture")
	_check(streamer.is_active(Vector2i.ZERO) and not streamer.is_active(Vector2i(2, 0)), "only nearby chunks at spawn")
	var courtyard_tile: Vector2i = roads.get_cell_atlas_coords(COURTYARD_CELL)
	_check(roads.get_cell_source_id(COURTYARD_CELL) == 8, "the courtyard material is present at spawn")

	var tree: TileData = props.get_cell_tile_data(TREE_CELL)
	var tree_point: Vector2 = props.to_global(props.map_to_local(TREE_CELL))
	if tree != null and tree.get_collision_polygons_count(0) > 0:
		var points: PackedVector2Array = tree.get_collision_polygon_points(0, 0)
		var offset := Vector2.ZERO
		for point: Vector2 in points:
			offset += point
		tree_point += offset / points.size()
	_check(_has_prop_collision(props, tree_point), "tree has a native physics body at spawn")

	_check(await area.teleport_player(Vector2(1090, 255)), "preload west crossing")
	var speed: float = player.get_script().SPEED
	await _walk(["ui_left"], 90.0 / speed)
	_check(player.position.x < 1024, "walk west across x=1024")
	_check(await area.teleport_player(Vector2(1975, 255)), "preload east crossing")
	await _walk(["ui_right"], 90.0 / speed)
	_check(player.position.x > 2048, "walk east across x=2048")
	_check(await area.teleport_player(Vector2(1580, 65)), "preload north crossing")
	await _walk(["ui_up"], 75.0 / speed)
	_check(player.position.y < 0, "walk north into negative chunk row")
	await _walk(["ui_down"], 75.0 / speed)
	_check(player.position.y > 0, "walk south into chunk row zero")
	_check(await area.teleport_player(Vector2(1985, 60)), "preload corner crossing")
	# A 100 px diagonal clears the 63 px gap on each axis.
	await _walk(["ui_up", "ui_right"], 100.0 / speed)
	_check(player.position.x > 2048 and player.position.y < 0, "walk diagonally across a chunk corner")

	_check(await area.teleport_player(EAST), "preload and teleport east")
	await create_timer(1.15).timeout
	_check(not streamer.is_active(Vector2i.ZERO) and props.get_cell_source_id(TREE_CELL) == -1, "distant tiles removed")
	_check(roads.get_cell_source_id(COURTYARD_CELL) == -1, "courtyard tiles unload with the street")
	_check(not _has_prop_collision(props, tree_point), "distant tile body removed")
	_check(await area.teleport_player(WEST), "preload and teleport back west")
	await physics_frame
	_check(streamer.is_active(Vector2i.ZERO) and props.get_cell_source_id(TREE_CELL) == 4, "distant tiles restored")
	_check(
		roads.get_cell_source_id(COURTYARD_CELL) == 8 and roads.get_cell_atlas_coords(COURTYARD_CELL) == courtyard_tile,
		"the courtyard keeps its compiled material variant after reload"
	)
	_check(_has_prop_collision(props, tree_point), "tile body restored before player movement")
	_check(not await area.teleport_player(area.outdoor_bounds().position - Vector2(32, 32)) and player.position == WEST, "reject invalid teleport")
	_check(
		radar.get("_npcs")["NPC_CoMai"] == Vector2(1712, 134) and game.get_node("LostCat") == cat
		and area.get("_street_weather") == weather, "NPC marker, quest cat, and weather survive unload and reload"
	)
	_check(material.get_shader_parameter("map_texture") == map_texture, "minimap texture retained")
	_check(streamer.unloaded_total > 0 and int(streamer.status_counts()["failed"]) == 0, "live streaming counts")

	var panel: Control = game.get_node_or_null("UI/ScreenUI/StreamingDebug")
	if OS.is_debug_build():
		var toggle := InputEventKey.new()
		toggle.keycode = KEY_F3
		toggle.pressed = true
		panel._unhandled_key_input(toggle)
		await process_frame
		await process_frame
		_check(panel.visible and not panel.get_child(0).text.is_empty(), "F3 debug overlay shows streaming state")
		panel._unhandled_key_input(toggle)
		_check(not panel.visible, "F3 hides debug overlay")
	_check_bad_pack(sandbox_root, area, props, player, cat, camera)
	if stress and _failures == 0:
		await _profile(game, area, streamer, player)
	_finishing = true
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var drained_at: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drained_at:
		await process_frame
	print("Phase 3 smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _walk(actions: Array[String], seconds: float) -> void:
	for action: String in actions:
		Input.action_press(action)
	await create_timer(seconds, true, true).timeout
	for action: String in actions:
		Input.action_release(action)
	await physics_frame


func _has_prop_collision(props: TileMapLayer, point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = props.tile_set.get_physics_layer_collision_layer(0)
	for hit: Dictionary in props.get_world_2d().direct_space_state.intersect_point(query):
		if hit["collider"] == props:
			return true
	return false


func _check_bad_pack(
	sandbox_root: String, area: Node, props: TileMapLayer, player: Node2D, cat: Node2D, camera: Camera2D
) -> void:
	var fixture: String = sandbox_root.path_join("invalid-pack")
	_check(DirAccess.make_dir_recursive_absolute(fixture) == OK, "create invalid pack fixture directory")
	_check(DirAccess.copy_absolute(PACK.path_join("index.json"), fixture.path_join("index.json")) == OK, "copy fixture index")
	var file := FileAccess.open(fixture.path_join("chunk_0_0.json"), FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var definition: Dictionary = BUILDER.load_area_data("res://data/world/world.json")
	var catalog := CATALOG.new()
	_check(catalog.open(definition, props.tile_set, fixture), "valid catalog opens before inspecting chunk contents")
	_check(catalog.read_chunk(Vector2i(1, 0)).is_empty(), "missing chunk detected on demand")
	var probe := STREAMER.new()
	area.add_child(probe)
	_check(probe.configure(catalog, {}, definition, player, cat, camera), "initialize isolated motion guard")
	var start: Vector2 = player.global_position
	var step: Vector2 = start + Vector2(3, 0)
	_check(not probe.allows_motion(start, step, false), "motion waits for geometry")
	probe._physics_process(1.0 / 60.0)
	_check(probe.status_counts()["failed"] == 1, "checksum mismatch marks chunk failed")
	_check(not probe.allows_motion(start, step, false), "failed chunk remains blocked")
	probe.queue_free()


func _profile(game: Node2D, area: Node, streamer: Node, player: Node2D) -> void:
	_check(await area.teleport_player(Vector2(970, 255)), "start patrol on main road")
	var initial_loads: int = streamer.loaded_total
	var initial_unloads: int = streamer.unloaded_total
	var start: int = Time.get_ticks_msec()
	var first_memory: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	var peak_memory: float = first_memory
	var initial_nodes: int = get_node_count()
	var peak_nodes: int = initial_nodes
	var low_active: int = streamer.status_counts()["active"]
	var peak_near_npcs: int = 0
	var peak_street_sprites: int = 0
	var peak_vehicles: int = 0
	var peak_lights: int = 0
	var peak_sound: int = 0
	var peak_visitors: int = 0
	var frame_stats := {"last_us": Time.get_ticks_usec(), "max_us": 0, "count": 0, "slow": 0}
	var sample_frame := func() -> void:
		var now: int = Time.get_ticks_usec()
		var frame_us: int = now - int(frame_stats["last_us"])
		frame_stats["last_us"] = now
		frame_stats["max_us"] = maxi(frame_stats["max_us"], frame_us)
		frame_stats["count"] += 1
		frame_stats["slow"] += int(frame_us > 16667)
	process_frame.connect(sample_frame)
	for leg in range(100):
		var eastbound: bool = leg % 2 == 0
		var actions: Array[String] = ["ui_right" if eastbound else "ui_left"]
		await _walk(actions, 5.7)
		var x: float = player.global_position.x
		if (eastbound and x <= 2048.0) or (not eastbound and x >= 1024.0):
			_check(false, "patrol reached opposite chunk at leg %d, x=%.2f" % [leg + 1, x])
			break
		peak_memory = maxf(peak_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
		peak_nodes = maxi(peak_nodes, get_node_count())
		var entities: Dictionary = area.entity_status()
		var street: Dictionary = entities["street"]
		peak_near_npcs = maxi(peak_near_npcs, entities["npcs"]["near"])
		peak_street_sprites = maxi(peak_street_sprites, int(street["near_vehicles"]) + int(street["near_animals"]))
		peak_vehicles = maxi(peak_vehicles, street["vehicles"])
		peak_visitors = maxi(peak_visitors, street["near_visitors"])
		peak_lights = maxi(peak_lights, entities["atmosphere"]["lights"])
		peak_sound = maxi(peak_sound, entities["sound_layers"])
		await create_timer(0.85, true, true).timeout
		low_active = mini(low_active, streamer.status_counts()["active"])
	process_frame.disconnect(sample_frame)
	var elapsed: float = (Time.get_ticks_msec() - start) / 1000.0
	var final_memory: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	_check(streamer.loaded_total - initial_loads >= 100, "patrol repeatedly loaded terrain")
	_check(streamer.unloaded_total - initial_unloads >= 100, "patrol repeatedly unloaded terrain")
	_check(peak_nodes <= initial_nodes + 20 and area.entity_status()["npcs"]["failed"] == 0, "node count stays bounded")
	_check(peak_lights <= 9 and peak_sound <= 5 and peak_visitors <= 4, "visible light, sound and visitor counts stay bounded")
	print(
		"Phase 3 patrol (100 legs, 655 simulated s): %.2f wall s, loads %d, unloads %d, active %d–%d, peak nodes %d, static MiB start %.2f peak %.2f end %.2f"
		% [elapsed, streamer.loaded_total - initial_loads, streamer.unloaded_total - initial_unloads, low_active,
			streamer.peak_active, peak_nodes, first_memory / 1048576.0, peak_memory / 1048576.0, final_memory / 1048576.0]
	)
	print(
		"Phase 3 headless frame intervals: %d samples, max %.2f ms, %d above 16.67 ms"
		% [frame_stats["count"], frame_stats["max_us"] / 1000.0, frame_stats["slow"]]
	)
	print(
		"Phase 4 sampled peaks on patrol: near NPCs %d, street sprites %d, simulated scooters %d"
		% [peak_near_npcs, peak_street_sprites, peak_vehicles]
	)
	print("Atmosphere sampled peaks on patrol: %d lights, %d sound layers, %d visitors"
		% [peak_lights, peak_sound, peak_visitors])


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("Phase 3: " + message)


func _on_timeout() -> void:
	if _finishing:
		return
	push_error("Phase 3 smoke could not finish.")
	quit(2)
