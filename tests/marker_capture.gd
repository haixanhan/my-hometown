extends "res://tools/capture_block.gd"

var output := "res://.godot/markers/"

func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	if not profile.get_file().begins_with("block-test-") or not ProjectSettings.globalize_path("user://").replace("\\", "/").begins_with(profile + "/"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	seed(320640)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(640,360)
	root.position = DisplayServer.screen_get_usable_rect().get_center() - Vector2i(640,360)
	root.get_node("SaveManager").begin_new_game()
	change_scene_to_file("res://MainMenu.tscn")
	await scene_changed
	current_scene.settings_button.pressed.emit()
	await snap("settings")
	var options := current_scene.find_child("InteractionMarkers", true, false) as OptionButton
	assert(options.selected == 0 and options.item_count == 3)
	assert(current_scene.sfx_volume_slider.find_valid_focus_neighbor(SIDE_BOTTOM) == options)
	options.grab_focus()
	assert(root.gui_get_focus_owner() == options)
	assert(options.find_valid_focus_neighbor(SIDE_BOTTOM) == current_scene.settings_back_button)
	for mode: int in [2,3,0]:
		var index := options.get_item_index(mode)
		options.select(index)
		options.item_selected.emit(index)
		var saved := ConfigFile.new()
		assert(saved.load("user://settings.cfg") == OK)
		assert(saved.get_value("ui","interaction_markers") == mode)
	current_scene._close_modal()
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await create_timer(0.9).timeout
	var game := current_scene
	var area: Node = game.area_manager
	game.world_clock.set_process(false)
	var state: RefCounted = root.get_node("QuestManager").story
	var layer: Node = game.interaction_manager.get_node("InteractionMarkers")
	assert(not layer._offers.has("NPC_KhachHang") and not layer._offers.has("wallet"))
	assert(layer._icons[0].get_size() == Vector2(7,11) and layer._icons[1].get_size() == Vector2(8,12))
	state.set_tracked(true, "notice")
	for row: Array in [["street",300,220,480],["lan",178,170,480],["market",1780,180,550],["wallet",2016,270,550],["night",300,220,1160],["festival",460,585,1150],["door",432,176,660]]:
		game.world_clock.restore_minutes(row[3])
		await area.teleport_player(Vector2(row[1],row[2]))
		await create_timer(0.5).timeout
		if row[0] == "festival":
			var story: Node = game.get_node("QuestActivities/MainStory")
			for id: String in ["flags","food","game","festival","shared_yard"]:
				story.points[id].present(true,id == "festival",true,true)
			story.yard.present(story.points,"night",1)
		await snap(row[0])
		if row[0] == "market":
			var slice: RefCounted = root.get_node("QuestManager").slice
			assert(layer._offers.has("NPC_CoMai"))
			assert(slice.start("q05",550).is_empty())
			await process_frame
			assert(layer._offers.get("NPC_CoMai") == "q13")
			assert(slice.start("q13",550).is_empty())
			await create_timer(0.2).timeout
			assert(not layer._offers.has("NPC_CoMai"))
			await snap("accepted")
		if row[0] == "lan":
			assert(layer._offers["NPC_CoLan"] == "deliver_bread")
			game.get_node("NPC_CoLan").start_conversation()
			await create_timer(0.15).timeout
			assert(not game.interaction_manager.get_node("InteractionMarkers").visible)
			game.get_node("UI").close_dialogue()
			await create_timer(0.2).timeout
			assert(game.interaction_manager.get_node("InteractionMarkers").visible)
			assert(layer._offers["NPC_CoLan"] != "deliver_bread")
		if row[0] == "street":
			state.finish("read_welcome")
			state.set_tracked(true, "lan")
			await area.teleport_player(Vector2(260,160))
			await create_timer(0.6).timeout
			await snap("neighbors")
			state.finish("meet_lan")
			state.finish("meet_sau")
			state.set_tracked(true)
			print("STAGE ",state.current().get("legacy")," LAN ",area.npc_map_position("NPC_CoLan"))
	await _door_input()
	if not area.is_player_indoors():
		quit(1)
		return
	await snap("shop_entry")
	var room: Node2D = area.get_node("Interiors")._room
	game.player.global_position = room.to_global(Vector2(273,121))
	game.player.set_facing("right")
	await create_timer(0.6).timeout
	await snap("shop")
	_closeups()
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await create_timer(0.5).timeout
	print("Marker checks complete.")
	quit()

func snap(label: String) -> void:
	for factor: int in [1,2]:
		root.size = Vector2i(640,360)*factor
		await create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		assert(root.size == Vector2i(640,360)*factor)
		var shot := root.get_texture().get_image()
		if shot.get_width() == 640 and factor == 2:
			var bounds := Rect2i(root.position, root.size)
			if root.has_focus() and DisplayServer.screen_get_usable_rect().encloses(bounds):
				var client := DisplayServer.screen_get_image_rect(bounds)
				if client != null and client.get_size() == root.size and _matches(client, shot):
					print("Window capture ", label)
					shot = client
			if shot.get_width() == 640:
				print("Viewport 2x ", label)
				shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
		shot.save_png(output + label + str(factor) + ".png")
		if label == "street" and factor == 1:
			var layer: Node = current_scene.interaction_manager.get_node("InteractionMarkers")
			for mode: int in [1,2,3,0]:
				root.get_node("AudioManager").set_marker_mode(mode)
				await process_frame
				await RenderingServer.frame_post_draw
				assert(layer.visible == (mode != 3))
				root.get_texture().get_image().save_png(output + "mode" + str(mode) + ".png")
			current_scene.interaction_manager.set_gameplay_input_locked(true)
			await process_frame
			await RenderingServer.frame_post_draw
			assert(not layer.visible)
			current_scene.interaction_manager.set_gameplay_input_locked(false)


func _matches(client: Image, frame: Image) -> bool:
	var hits := 0
	for y: int in range(5,360,10):
		for x: int in range(5,640,10):
			var diff := client.get_pixel(x*2,y*2) - frame.get_pixel(x,y)
			if absf(diff.r) + absf(diff.g) + absf(diff.b) < 0.04:
				hits += 1
	return hits > 2200


func _closeups() -> void:
	var board := Image.create(300,136,false,Image.FORMAT_RGB8)
	var index := 0
	for crop: Array in [["lan",204,112],["market",202,62],["shop",312,64]]:
		var shot := Image.load_from_file(output + crop[0] + "1.png")
		shot.convert(Image.FORMAT_RGB8)
		board.blit_rect(shot, Rect2i(crop[1],crop[2],100,136),Vector2i(index * 100,0))
		index += 1
	board.resize(900,408,Image.INTERPOLATE_NEAREST)
	board.save_png(output + "closeup.png")
