extends SceneTree
## Capture the actual world from fixed, walkable positions in an isolated test profile.
const OUT := "res://docs/images/graphics-overhaul/"
const LIGHT_STOPS := [
	["morning", Vector2(112, 547), 435, 0.0],
	["noon", Vector2(432, 192), 720, 0.0],
	["dusk", Vector2(112, 547), 1060, 0.0],
	["porch", Vector2(112, 547), 1210, 0.0],
	["night", Vector2(432, 192), 1230, 0.0],
	["rain", Vector2(432, 192), 900, 0.86],
	["noodles", Vector2(1392, 496), 1170, 0.9],
	["market", Vector2(2220, 580), 1130, 0.0],
	["school", Vector2(-364, 656), 1030, 0.0],
	["player_house", Vector2(112, 534), 660, 0.0],
	["co_hoa_shop", Vector2(432, 176), 660, 0.0],
]
const DISTRICT_STOPS := [
	["lane", Vector2(1010, 230), 600, 0.00],
	["tea", Vector2(475, 580), 600, 0.00],
	["alley", Vector2(1056, 553), 600, 0.00],
	["home", Vector2(145, 590), 600, 0.00],
	["market", Vector2(1732, 128), 600, 0.00],
	["fish", Vector2(2890, 210), 600, 0.00],
	["fruit", Vector2(2020, 127), 600, 0.00],
	["school", Vector2(-224, 585), 600, 0.00],
	["yard", Vector2(-364, 656), 600, 0.00],
	["park", Vector2(-564, 1439), 600, 0.00],
	["play", Vector2(-853, 1424), 600, 0.00],
	["plaza", Vector2(786, 1656), 600, 0.00],
	["shops", Vector2(1248, 1470), 600, 0.00],
	["bus", Vector2(2350, 1169), 600, 0.00],
	["fields", Vector2(-578, -526), 600, 0.00],
	["farm", Vector2(-400, -238), 600, 0.00],
	["orchard", Vector2(575, -553), 600, 0.00],
	["village", Vector2(314, -538), 600, 0.00],
	["pier", Vector2(2650, -397), 600, 0.00],
	["bank", Vector2(2445, -550), 600, 0.00],
	["rain", Vector2(1010, 230), 890, 0.85],
	["night", Vector2(-564, 1439), 1160, 0.00],
]
const PROP_STOPS := [
	["lane", Vector2(1010, 230), 642, 0.0],
	["garden", Vector2(334, 385), 570, 0.0],
	["tea", Vector2(475, 580), 600, 0.0],
	["noodles", Vector2(1392, 496), 615, 0.0],
	["parking", Vector2(1720, 373), 553, 0.0],
	["produce", Vector2(1732, 128), 569, 0.0],
	["baskets", Vector2(1776, 528), 550, 0.0],
	["fish", Vector2(2890, 210), 555, 0.0],
	["dry", Vector2(2240, 98), 556, 0.0],
	["park", Vector2(-564, 1439), 560, 0.0],
	["school", Vector2(-364, 656), 608, 0.0],
	["station", Vector2(2350, 1169), 601, 0.0],
	["river", Vector2(2370, -404), 630, 0.0],
	["orchard", Vector2(575, -553), 645, 0.0],
	["fields", Vector2(-730, -441), 547, 0.0],
	["cafe", Vector2(786, 1656), 683, 0.0],
	["night", Vector2(1000, 640), 1160, 0.0],
	["rain", Vector2(1047, 912), 820, 0.85],
]
const TERRAIN_STOPS := [
	["junction", Vector2(721, 259), 630, 0.0],
	["market", Vector2(1752, 318), 572, 0.0],
	["square", Vector2(857, 1626), 638, 0.0],
	["school", Vector2(-230, 749), 655, 0.0],
	["park", Vector2(-547, 1425), 583, 0.0],
	["field", Vector2(-578, -526), 565, 0.0],
	["path", Vector2(-453, -164), 776, 0.0],
	["bridge", Vector2(728, -662), 590, 0.0],
	["pier", Vector2(2650, -397), 650, 0.0],
	["bank", Vector2(2445, -550), 620, 0.0],
	["alley", Vector2(1056, 553), 602, 0.0],
	["bus", Vector2(2322, 1145), 664, 0.0],
	["pilot", Vector2(145, 590), 565, 0.0],
	["night", Vector2(1248, 1470), 1170, 0.0],
	["rain", Vector2(1540, 263), 900, 0.86],
]
const ARCH_STOPS := [
	["school", Vector2(-224, 585), 650, 0.0],
	["shops", Vector2(1248, 1470), 660, 0.0],
	["bus", Vector2(2432, 1270), 595, 0.0],
	["houses", Vector2(960, 215), 600, 0.0],
	["pho", Vector2(1376, 470), 560, 0.0],
	["gate", Vector2(2000, 221), 560, 0.0],
	["market", Vector2(2211, 40), 555, 0.0],
	["river", Vector2(1910, -550), 655, 0.0],
	["village", Vector2(314, -538), 605, 0.0],
	["post", Vector2(856, 1757), 632, 0.0],
	["fields", Vector2(-400, -238), 640, 0.0],
	["tea", Vector2(475, 580), 600, 0.0],
	["rain", Vector2(1020, 950), 920, 0.86],
	["night", Vector2(1248, 1470), 1170, 0.0],
]
const CAST_STOPS := [
	["lan", Vector2(142, 204), 480, 0.0],
	["neighbors", Vector2(596, 172), 510, 0.0],
	["market", Vector2(1732, 155), 570, 0.0],
	["cat", Vector2(-844, 1424), 585, 0.0],
	["rain", Vector2(599, 176), 620, 0.88],
	["shop", Vector2(432, 176), 644, 0.0],
]
const STOPS := [
	["grocer", Vector2(432, 192), 660, 0.0],
	["home", Vector2(112, 547), 660, 0.0],
	["street", Vector2(320, 304), 480, 0.0],
	["dusk", Vector2(112, 547), 1060, 0.0],
	["night", Vector2(432, 192), 1230, 0.0],
	["rain", Vector2(432, 192), 900, 0.86],
	["alley", Vector2(307, 202), 590, 0.0],
	["garden", Vector2(145, 590), 565, 0.0],
	["porch", Vector2(145, 590), 1190, 0.0],
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if args.size() != 1 or args[0] not in ["before", "after", "2x", "3x", "cast-before", "cast-after", "arch-before", "arch-after", "terrain-before", "terrain-after", "district-before", "district-after", "props-before", "props-after", "rooms-before", "rooms-after", "light-before", "light-after", "motion-before", "motion-after"] or not profile.get_file().begins_with("block-test-") or not user_dir.begins_with(profile + "/"):
		push_error("Pass a capture name and isolate APPDATA in a new block-test- profile.")
		quit(2)
		return
	seed(320640)
	var scale := 2 if args[0] == "2x" else (3 if args[0] == "3x" else 1)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(640, 360) * scale
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if not root.get_node("SaveManager").begin_new_game() or change_scene_to_file("res://scenes/neighborhood_gameplay.tscn") != OK:
		quit(1)
		return
	await scene_changed
	await create_timer(0.45).timeout
	var area := current_scene.get_node("AreaManager")
	var clock := current_scene.get_node("WorldClock")
	clock.set_process(false)
	var weather: Node = area.get("_street_weather")
	if root.size != Vector2i(640, 360) * scale:
		root.mode = Window.MODE_WINDOWED
		await process_frame
		root.size = Vector2i(640, 360) * scale
		await RenderingServer.frame_post_draw
	print("Window ", root.size, " viewport ", root.get_visible_rect())
	if root.size != Vector2i(640, 360) * scale or root.get_visible_rect().size != Vector2(640, 360):
		push_error("Unexpected window or gameplay size")
		quit(1)
		return
	var cast_view := args[0].begins_with("cast-") or args[0] in ["2x", "3x"]
	var stops: Array = ARCH_STOPS if args[0].begins_with("arch-") else (CAST_STOPS if cast_view else STOPS)
	if args[0].begins_with("terrain-"):
		stops = TERRAIN_STOPS
	if args[0].begins_with("props-"):
		stops = PROP_STOPS.duplicate()
		if args[0] == "props-after":
			stops.append(["canopy", Vector2(624, -586), 645, 0.0])
	if args[0].begins_with("district-"):
		stops = DISTRICT_STOPS
	if args[0].begins_with("rooms-"):
		stops = [["player_house", Vector2(112, 534), 660, 0.0], ["co_hoa_shop", Vector2(432, 176), 660, 0.0]]
	if args[0].begins_with("light-"):
		stops = LIGHT_STOPS
	var output := OUT
	if args[0].begins_with("motion-"):
		output = "res://docs/screenshots/graphics/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
		stops = [["pier", Vector2(2650,-397), 600, 0.0], ["fields", Vector2(-578,-526), 600, 0.0], ["noodles", Vector2(1392,496), 1170, 0.9]]
	for stop: Array in stops:
		if args[0] == "before" and stop[0] == "alley":
			break
		if not await area.teleport_player(stop[1]):
			var safe: Vector2 = area.nearest_walkable_position(current_scene.player, stop[1], area.region_at_world_position(stop[1]))
			if not await area.teleport_player(safe):
				push_error("Blocked " + str(stop))
				quit(1)
				return
		clock.restore_minutes(stop[2])
		var state: Dictionary = weather.get_save_data()
		for key: String in ["rain", "rain_goal", "wetness"]:
			state[key] = stop[3]
		weather.restore_save_data(state, stop[2])
		await create_timer(0.5).timeout
		if stop[0] in ["player_house", "co_hoa_shop"]:
			if not await _capture_room(area.get_node("Interiors"), args[0], stop[0]):
				push_error("Room capture failed: " + stop[0])
				quit(1)
				return
			continue
		if stop[0] == "shop":
			var key := InputEventKey.new()
			key.keycode = KEY_E
			key.physical_keycode = KEY_E
			key.pressed = true
			Input.parse_input_event(key)
			await create_timer(0.75).timeout
			key.pressed = false
			Input.parse_input_event(key)
			await process_frame
			Input.action_press("ui_up")
			await create_timer(0.26).timeout
			Input.action_release("ui_up")
			Input.action_press("ui_right")
			await create_timer(0.25).timeout
			Input.action_release("ui_right")
			await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		var file: String = output + args[0] + "-" + stop[0] + ".png"
		if shot.save_png(file) != OK:
			quit(1)
			return
		if args[0] == "motion-after":
			await create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(output + "later-" + stop[0] + ".png") != OK:
				quit(1)
				return
		if args[0] == "district-after" and stop[0] == "fields":
			await create_timer(0.75).timeout
			await RenderingServer.frame_post_draw
			var breeze := root.get_texture().get_image()
			var crop := Rect2i(242,51,201,50)
			var path := Rect2i(355,157,107,35)
			if (shot.get_region(crop).get_data() == breeze.get_region(crop).get_data()
					or shot.get_region(path).get_data() != breeze.get_region(path).get_data()):
				push_error("Expected moving rice and a stationary dirt track")
				quit(1)
				return
			if breeze.save_png(OUT + "district-rice-motion.png") != OK:
				quit(1)
				return
		if args[0] == "terrain-after" and stop[0] == "bridge":
			# Compare open water and the middle of the deck away from actors.
			await create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			var later := root.get_texture().get_image()
			var water := Rect2i(16, 95, 202, 52)
			var deck := Rect2i(302, 211, 50, 45)
			if (shot.get_region(water).get_data() == later.get_region(water).get_data()
					or shot.get_region(deck).get_data() != later.get_region(deck).get_data()):
				push_error("Expected moving river glints and a stationary wooden deck")
				quit(1)
				return
			if later.save_png(OUT + "terrain-water-motion.png") != OK:
				quit(1)
				return
		print(file, " ", shot.get_size(), " camera ", root.get_camera_2d().get_screen_center_position(), " calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " nodes ", get_node_count())
		if args[0] in ["2x", "3x"]:
			break
	if args[0] == "light-after":
		var views := {"porch": Vector2i.ZERO, "noodles": Vector2i.ZERO, "upgrade": Vector2i.ZERO}
		if not _compare("light", views, Vector2i(640, 360), 1):
			quit(1)
			return
	if args[0] == "rooms-after" and not _compare("rooms", {"bed": Vector2i.ZERO, "counter": Vector2i.ZERO}, Vector2i(640, 360), 1):
		quit(1)
		return
	if args[0] == "district-after" and not _compare_districts():
		push_error("Cannot compare district captures.")
		quit(1)
		return
	if args[0] == "props-after" and not _compare_props():
		push_error("Cannot compare prop captures.")
		quit(1)
		return
	if args[0] == "terrain-after" and not _compare_terrain():
		push_error("Could not pair the terrain captures.")
		quit(1)
		return
	if args[0] == "arch-after" and not _compare_architecture():
		push_error("Could not pair the architecture captures.")
		quit(1)
		return
	if args[0] == "cast-after" and not _compare_cast():
		push_error("Could not pair the two sets of gameplay captures.")
		quit(1)
		return
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var end := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < end:
		await process_frame
	await process_frame
	quit()


func _door_input() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.physical_keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key.pressed = false
	Input.parse_input_event(key)
	await create_timer(0.8).timeout


func _capture_room(interiors: Node, prefix: String, id: String) -> bool:
	await _door_input()
	if interiors.capture_location().get("id") != id:
		return false
	var room: Node2D = interiors.get("_room")
	var player: CharacterBody2D = current_scene.player
	var views := {"bed": Vector2(72, 126), "storage": Vector2(308, 103),
			"upgrade": Vector2(249, 148), "home": Vector2(140, 75)} if id == "player_house" else {
			"shelves": Vector2(104, 104), "counter": Vector2(273, 121), "shop": Vector2(224, 192)}
	var lighting := prefix.begins_with("light-")
	if lighting:
		views = {"window": Vector2(140, 75), "evening": Vector2(140, 75),
				"upgrade": Vector2(140, 75)} if id == "player_house" else {
				"counter": Vector2(273, 121), "late": Vector2(273, 121), "cooler": Vector2(104, 104)}
	views[id + "-exit"] = room.exit.position - Vector2(0, 8)
	for label: String in views:
		if not room.is_walkable(player, views[label]):
			push_error("Blocked view " + label)
			return false
		if lighting and label in ["evening", "late"]:
			current_scene.world_clock.restore_minutes(1210)
		if label == "upgrade":
			current_scene.get_node("LifeRpg").state.house_upgraded = true
			room.get_node("UpgradeDisplay").queue_redraw()
		player.global_position = room.to_global(views[label])
		player.set_facing("right" if label in ["counter", "late"] else ("down" if lighting or label.ends_with("exit") or label == "home" else "up"))
		await create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		if shot.save_png(OUT + prefix + "-" + label + ".png") != OK:
			return false
	await _door_input()
	return not interiors.is_inside()


func _compare_districts() -> bool:
	var crops := {"alley": Vector2i(72,80), "park": Vector2i(125,74),
		"bus": Vector2i(190,130), "pier": Vector2i(301,74)}
	return _compare("district", crops, Vector2i(332,141), 2)


func _compare_props() -> bool:
	var crops := {"orchard": Vector2i(145,90), "baskets": Vector2i(140,93),
		"park": Vector2i(123,72), "lane": Vector2i(94,74)}
	return _compare("props", crops, Vector2i(320,156), 2)


func _compare_terrain() -> bool:
	var crops := {"bridge": Vector2i(147, 90), "field": Vector2i(147, 91),
		"junction": Vector2i(204, 90), "square": Vector2i(158, 90)}
	return _compare("terrain", crops, Vector2i(336, 186), 2)


func _compare_architecture() -> bool:
	var crops := {"shops": Vector2i(176, 28), "school": Vector2i(207, 27),
		"tea": Vector2i(151, 39), "bus": Vector2i(108, 41)}
	return _compare("arch", crops, Vector2i(288, 170), 2)


func _compare_cast() -> bool:
	# The paired crops use identical native pixel coordinates, no added artwork.
	var crops := {"shop": Vector2i(239, 90), "market": Vector2i(190, 78), "cat": Vector2i(125, 119)}
	return _compare("cast", crops, Vector2i(200, 126), 3)


func _compare(group: String, crops: Dictionary, size: Vector2i, scale: int) -> bool:
	var pitch := size + Vector2i(4,4)
	var board := Image.create_empty(pitch.x*2-4, pitch.y*crops.size()-4, false, Image.FORMAT_RGB8)
	board.fill(Color("#291e2c"))
	for column in 2:
		var row := 0
		for key: String in crops:
			var source := OUT + group + ("-before-" if column == 0 else "-after-") + key + ".png"
			var shot := Image.load_from_file(ProjectSettings.globalize_path(source))
			if shot == null or shot.get_size() != Vector2i(640, 360):
				return false
			shot.convert(Image.FORMAT_RGB8)
			board.blit_rect(shot, Rect2i(crops[key], size), Vector2i(column, row) * pitch)
			row += 1
	board.resize(board.get_width()*scale, board.get_height()*scale, Image.INTERPOLATE_NEAREST)
	return board.save_png(OUT + group + "-comparison.png") == OK
