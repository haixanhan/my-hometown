extends "res://tests/story_walk.gd"
## Probe all scheduled actors with real prompt selection and input. Never enter a live save.
const OUT := "res://docs/screenshots/quest_exploration/"
const GUIDES := ["NPC_CoDiep","NPC_BacTu","NPC_AnhKhoa","NPC_ChiVan","NPC_BacNam","NPC_ChiLua","NPC_ChuLoc"]

func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_WALK_ROOT").replace("\\","/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\","/")
	if not profile.get_file().begins_with("pacing-test-") or not directory.begins_with(profile + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	var capture := DisplayServer.get_name() != "headless"
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		root.size = Vector2i(1280,720)
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	seed(1431)
	await _menu()
	await _wait(0.35)
	await _enter_game()
	_game.world_clock.set_process(false)
	var weather: Node = _area._street_weather
	var data: RefCounted = _area._map_data
	var ids: Array = data.npc_positions.keys()
	_check(ids.size() == 14, "All residents indexed")
	var regions := {}
	var prompts := 0
	for i: int in 3:
		var minute: int = [540, 1170, 900][i]
		_game.world_clock.restore_minutes(minute)
		var state: Dictionary = weather.get_save_data()
		for key: String in ["rain", "rain_goal", "wetness"]:
			state[key] = 0.9 if i == 2 else 0.0
		state.minutes_until_change = 240
		weather.restore_save_data(state, minute)
		await _wait(0.42)
		for id: String in ids:
			var pos: Vector2 = _area.npc_map_position(id)
			var region: String = _area.region_at_world_position(pos)
			regions[region] = true
			var found := false
			for offset: Vector2 in [Vector2(-22,5), Vector2(22,5), Vector2(0,17), Vector2(-14,4), Vector2(14,6), Vector2.ZERO, Vector2(0,-12)]:
				pos = _area.npc_map_position(id)
				var goal: Vector2 = _area.nearest_walkable_position(_game.player, pos + offset, region)
				if not await _area.teleport_player(goal):
					continue
				await _wait(0.27)
				var actor := _game.get_node_or_null(NodePath(id)) as Area2D
				if actor == null or not _game.interaction_manager.can_interact_with(actor):
					continue
				_check(_game.interaction_manager._anchor(actor).distance_to(_area.npc_map_position(id)) < 1, "Anchor " + id)
				_check(_game.interaction_manager.interaction_prompt.visible, "E " + id)
				prompts += 1
				found = true
				if capture and (id in GUIDES or id in ["NPC_BaSau","NPC_CoHanh"]):
					await _shot_region(region + ["", "_night", "_rain"][i])
				if i == 0 and id in GUIDES and id != "NPC_BacTu":
					await _key(KEY_E)
					_check(_game.get_node("UI").dialogue_active, "Dialogue " + id)
					_check(not _game.interaction_manager.get_node("InteractionMarkers").visible, "Hide marker")
					if capture and id in ["NPC_ChiLua", "NPC_ChuLoc"]:
						await _wait(3.2)
						await _shot_region(id)
					await _finish_dialogue()
				break
			_check(found, "Unreachable " + id + " at " + str(minute))
	_check(regions.size() == 9, "All nine Regions")
	# An NPC waypoint should follow the scheduled position, even with the actor unloaded.
	_check(await _area.teleport_player(Vector2(2648,1168)), "Stand at the opposite bus station")
	await _wait(0.55)
	var target := "NPC_CoDiep"
	var original: Vector2 = _area.npc_map_position(target)
	_activities._guide(target)
	var snapshot: Dictionary = data.capture()
	_check(snapshot.get("waypoint_npc") == target, "Waypoint stable ID")
	data.clear_waypoint()
	data.restore(snapshot)
	var clear: Dictionary = weather.get_save_data()
	for key: String in ["rain","rain_goal","wetness"]:
		clear[key] = 0.0
	weather.restore_save_data(clear, 480)
	_game.world_clock.restore_minutes(480)
	await _wait(0.75)
	_check(_game.get_node_or_null(NodePath(target)) == null, "Guide streamed out")
	_check(data.waypoint == _area.npc_map_position(target) and data.waypoint != original, "Offscreen waypoint")
	print("Exploration probes: ", prompts, "/42, regions ", regions.size(), ", failures ", _failures)
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(int(_failures > 0))


func _shot_region(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(OUT + label + ".png") == OK, "Write " + label)
