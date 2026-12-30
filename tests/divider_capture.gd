extends SceneTree

const STOPS := {
	"ridge": Vector2(-72, -640),
	"fields": Vector2(-80, -356),
	"grove": Vector2(-461, -48),
	"garden": Vector2(472, 48),
	"canal": Vector2(1488, -646),
	"palms": Vector2(2224, -48),
	"school": Vector2(52, 445),
	"market": Vector2(1480, 255),
	"park": Vector2(-648, 1075),
	"flowers": Vector2(-46, 1490),
	"alley": Vector2(1120, 969),
	"station": Vector2(2432, 848),
	"corner": Vector2(1470, 976),
	"rain": Vector2(1476, 541),
}
const FIELD_STOPS := {
	"rice": Vector2(-578, -526),
	"paddy": Vector2(-817, -151),
	"meadow": Vector2(408, -478),
	"pasture": Vector2(278, -177),
	"rain": Vector2(408, -478),
	"street": Vector2(534, 245),
}
const LIGHT_STOPS := {
	"shop": Vector2(408, 221),
	"bakery": Vector2(142, 236),
	"alley": Vector2(995, 656),
	"market": Vector2(1992, 205),
	"food": Vector2(2220, 580),
	"station": Vector2(2470, 1220),
	"square": Vector2(860, 1598),
	"books": Vector2(1248, 1470),
	"school": Vector2(-275, 605),
	"park": Vector2(-564, 1439),
	"pier": Vector2(2650, -397),
	"meadow": Vector2(392, -449),
	"fields": Vector2(-387, -313),
	"rain": Vector2(1392, 496),
	"day": Vector2(408, 221),
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/")
	var fields := args.size() == 2 and args[1] == "fields"
	var lights := args.size() == 2 and args[1] in ["lights", "posts"]
	if (args.size() != 1 and not fields and not lights) or args[0] not in ["before", "after", "bench"] \
			or not profile.get_file().begins_with("block-test-") or not user_dir.begins_with(profile + "/"):
		push_error("Use before, after or bench with an isolated block-test- profile.")
		quit(2)
		return
	seed(320640)
	root.size = Vector2i(640, 360)
	if not root.get_node("SaveManager").begin_new_game() or change_scene_to_file("res://scenes/neighborhood_gameplay.tscn") != OK:
		quit(1)
		return
	await scene_changed
	await create_timer(0.5).timeout
	var area := current_scene.get_node("AreaManager")
	var clock := current_scene.get_node("WorldClock")
	var weather: Node = area.get("_street_weather")
	var wildlife: Node2D
	if fields and args[0] == "after":
		wildlife = area.get("_street_life").get_node("FieldWildlife")
		wildlife.get("_rng").seed = 6412
	clock.set_process(false)
	if lights and args[1] == "posts":
		await _inspect_posts(area, clock, profile)
		return
	var samples: Array[int] = []
	var calls := 0
	var memory := 0
	var slow := 0
	var stops := FIELD_STOPS if fields else STOPS
	if lights:
		stops = LIGHT_STOPS
	for id: String in stops:
		var point: Vector2 = stops[id]
		if not await area.teleport_player(point):
			point = area.nearest_walkable_position(current_scene.player, point, area.region_at_world_position(point))
			if not await area.teleport_player(point):
				push_error("Blocked " + id)
				quit(1)
				return
		var minute := 1140 if id == "rain" else 600
		if lights and id != "day":
			minute = 1230
		clock.restore_minutes(minute)
		var state: Dictionary = weather.get_save_data()
		for key: String in ["rain", "rain_goal", "wetness"]:
			state[key] = 0.85 if id == "rain" else 0.0
		weather.restore_save_data(state, minute)
		await create_timer(2.4 if fields else 0.4).timeout
		await RenderingServer.frame_post_draw
		if lights:
			var details: Node = area.get("_street_details")
			print(id, " lights ", details.effect_counts()["lights"], " view ", details.get("_view").position)
		if args[0] == "bench":
			var last := Time.get_ticks_usec()
			for frame in range(120 if fields else 60):
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				samples.append(now - last)
				if now - last > 33333:
					slow += 1
				last = now
				calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				memory = maxi(memory, OS.get_static_memory_usage())
		else:
			var shot := root.get_texture().get_image()
			if shot.get_size() != Vector2i(640, 360) or shot.save_png(profile + "/" + args[0] + "-" + id + ".png") != OK:
				quit(1)
				return
			print("Captured ", id, " ", current_scene.player.global_position)
			if wildlife:
				for animal in wildlife.get("_animals"):
					print("  row ", animal.row, " screen ", (wildlife.get_global_transform_with_canvas() * animal.point).round())
				if id in ["rice", "meadow"]:
					for frame in range(1, 49 if id == "meadow" else 13):
						for step in range(5):
							await RenderingServer.frame_post_draw
						var file := profile + "/" + id + "-%02d.png" % frame
						if root.get_texture().get_image().save_png(file) != OK:
							quit(1)
							return
	if not samples.is_empty():
		samples.sort()
		var total := 0
		for us in samples:
			total += us
		print("Frames %d, %.2f fps, p95 %.2f ms, >33ms %d, max calls %d, static %.2f MiB" % [
			samples.size(), 1e6 * samples.size() / total, samples[int(samples.size() * 0.95)] / 1000.0,
			slow, calls, memory / 1048576.0])
	quit(0)


func _inspect_posts(area: Node, clock: Node, profile: String) -> void:
	var posts: Array = area.get("_street_details").get("_electric").get("_posts")
	var board := Image.create(8 * 96, ceili(posts.size()/8.0) * 112, false, Image.FORMAT_RGB8)
	clock.restore_minutes(660)
	for index in posts.size():
		var point: Vector2 = posts[index]
		var spot: Vector2 = area.nearest_walkable_position(current_scene.player, point + Vector2(60, 0), area.region_at_world_position(point))
		if not await area.teleport_player(spot):
			quit(1)
			return
		await create_timer(0.28).timeout
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		var center := Vector2i((current_scene.get_canvas_transform() * point).round())
		board.blit_rect(shot, Rect2i(center-Vector2i(48, 86), Vector2i(96, 112)), Vector2i(index%8*96, (index>>3)*112))
		print("Post ", index, " ", point)
	quit(int(board.save_png(profile + "/posts.png") != OK))
