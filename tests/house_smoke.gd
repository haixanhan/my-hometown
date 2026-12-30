extends "res://tests/hud_smoke.gd"


func _run() -> void:
	_profile = OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not _profile.get_file().begins_with("block-test-") or not directory.begins_with(_profile + "/") or FileAccess.file_exists("user://savegame.json"):
		quit(2)
		return
	root.size = Vector2i(640, 360)
	_prefix = "home"
	if not root.get_node("SaveManager").begin_new_game() or change_scene_to_file("res://scenes/neighborhood_gameplay.tscn") != OK:
		quit(1)
		return
	await scene_changed
	await create_timer(0.7).timeout
	var game := current_scene
	_check(await game.area_manager.teleport_player(Vector2(112, 534)), "door")
	await create_timer(0.2).timeout
	await _key(KEY_E)
	await create_timer(0.65).timeout
	var room: Node2D = game.area_manager.get_node("Interiors").get("_room")
	if room == null:
		quit(1)
		return
	for spot in ["Entrance", "Companion", "RestSpot", "StorageSpot"]:
		_check(room.is_walkable(game.player, room.get_node(spot).position), spot)
	_check(room.is_walkable(game.player, room.exit.position - Vector2(0, 8)), "exit approach")
	game.player.global_position = room.to_global(Vector2(192, 157))
	game.get_node("UI").hide()
	# Frame the entire room for the overview only.
	var overview := Camera2D.new()
	overview.position = Vector2(192, 120)
	overview.zoom = Vector2(1.5, 1.5)
	room.add_child(overview)
	overview.make_current()
	for minute in [600, 1210]:
		game.world_clock.restore_minutes(minute)
		await _shot("day" if minute == 600 else "night")
	game.player.global_position = room.to_global(room.exit.position - Vector2(0, 8))
	await create_timer(0.2).timeout
	await _key(KEY_E)
	await create_timer(0.65).timeout
	_check(not game.area_manager.is_player_indoors(), "leave home")
	await _finish_ui()
