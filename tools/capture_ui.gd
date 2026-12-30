extends "res://tools/capture_block.gd"
## Phase 09. Use a fresh block-test- user directory and -- ui-before or -- ui-after.
var _prefix: String
var _errors := 0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if args.size() != 1 or args[0] not in ["ui-before", "ui-after", "ui-backdrop", "f6"] or not profile.get_file().begins_with("block-test-") or not user_dir.begins_with(profile + "/"):
		quit(2)
		return
	_prefix = args[0]
	seed(320640)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(640, 360)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output_dir()))
	if not root.get_node("SaveManager").begin_new_game() or change_scene_to_file("res://MainMenu.tscn") != OK:
		quit(1)
		return
	await scene_changed
	if _prefix != "ui-backdrop":
		await _shot("menu", true)
	current_scene.settings_button.pressed.emit()
	if _prefix != "ui-backdrop":
		await _shot("settings", true)
	await _key(KEY_ESCAPE)
	_check(root.gui_get_focus_owner() == current_scene.settings_button, "settings focus return")
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await create_timer(0.7).timeout
	var game := current_scene
	var area: Node = game.area_manager
	var clock: Node = game.world_clock
	clock.set_process(false)
	clock.restore_minutes(660)
	if _prefix == "ui-backdrop":
		game.get_node("UI").hide()
		_check(await area.teleport_player(Vector2(320, 192)), "backdrop")
		await create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if _errors == 0 and frame.get_size() == Vector2i(640, 360):
			_check(frame.save_png("res://assets/ui/menu_neighborhood.png") == OK, "menu backdrop")
		else:
			_fail("backdrop size or location")
		await _finish_ui()
		return
	_check(await area.teleport_player(Vector2(112, 547)), "home door")
	await _shot("home")
	root.get_node("WalletManager").restore_balance(125000)
	var inventory := root.get_node("InventoryManager")
	for id: String in ["banh_mi", "tra_da", "nuoc_mia", "banh_bao", "nuoc_mam"]:
		if inventory.can_add_item(id, 3):
			inventory.add_item(id, 3)
	await _key(KEY_3)
	_check(game.screen_ui.get_selected_hotbar_index() == 2, "hotbar keyboard")
	await _shot("items")
	await _key(KEY_E)
	await create_timer(0.6).timeout
	await _key(KEY_I)
	await _shot("inventory", true)
	await _key(KEY_ESCAPE)
	await _pad(JOY_BUTTON_Y)
	_check(game.screen_ui.is_inventory_open(), "Y opens inventory")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == game.screen_ui.item_grid.get_child(1), "D-pad selects next item")
	await _shot("pad", true)
	await _pad(JOY_BUTTON_B)
	_check(not game.screen_ui.is_inventory_open(), "B closes inventory")
	await _shot("pad-hud")
	var house: Node2D = area.get_node("Interiors").get("_room")
	game.player.global_position = house.get_node("Exit").global_position
	await create_timer(0.2).timeout
	await _key(KEY_E)
	await create_timer(0.6).timeout
	for row: Array in [[KEY_J, "journal"], [KEY_K, "notebook"], [KEY_L, "life"], [KEY_M, "map"]]:
		await _key(row[0])
		_check(game.interaction_manager.is_gameplay_input_locked(), row[1])
		await _shot(row[1], true)
		await _key(KEY_ESCAPE)
		_check(not game.interaction_manager.is_gameplay_input_locked(), "close " + row[1])
	clock.restore_minutes(480)
	_check(await area.teleport_player(Vector2(142, 204)), "bakery")
	await create_timer(0.4).timeout
	game.get_node("NPC_CoLan").start_conversation()
	await create_timer(1.0).timeout
	await _key(KEY_E)
	await create_timer(1.4).timeout
	await _shot("dialogue")
	_check(game.get_node("UI").dialogue_active, "dialogue")
	game.get_node("UI").close_dialogue()
	await create_timer(0.35).timeout
	clock.restore_minutes(660)
	_check(await area.teleport_player(Vector2(432, 176)), "grocer")
	await create_timer(0.4).timeout
	await _door_input()
	var interiors := area.get_node("Interiors")
	if not interiors.is_inside():
		_fail("enter shop")
		quit(1)
		return
	await _shot("door")
	var room: Node2D = interiors.get("_room")
	game.player.global_position = room.to_global(Vector2(273, 121))
	game.player.set_facing("right")
	await _shot("counter")
	await _key(KEY_E)
	_check(game.screen_ui.get_node("ShopWindow").visible, "E at counter")
	await _shot("shop", true)
	await _key(KEY_ESCAPE)
	game.player.global_position = room.to_global(Vector2(224, 216))
	await create_timer(0.25).timeout
	await _door_input()
	_check(not interiors.is_inside(), "exit shop")
	clock.restore_minutes(1230)
	await _shot("night")
	if _prefix == "ui-after":
		await _check_controls(game)
		var views := {"items": Vector2i.ZERO, "dialogue": Vector2i.ZERO, "inventory": Vector2i.ZERO}
		_check(_compare("ui", views, Vector2i(640, 360), 1), "comparison")
	await _finish_ui()


func _check_controls(game: Node) -> void:
	await _pad(JOY_BUTTON_BACK)
	_check(game.interaction_manager.is_gameplay_input_locked(), "Back opens map")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _shot("waypoint", true)
	await _pad(JOY_BUTTON_B)
	_check(game.interaction_manager.is_gameplay_input_locked(), "B leaves waypoint selection")
	await _pad(JOY_BUTTON_B)
	_check(not game.interaction_manager.is_gameplay_input_locked(), "B closes map")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	await _shot("pad-journal", true)
	await _pad(JOY_BUTTON_B)
	var click := InputEventMouseButton.new()
	click.position = game.screen_ui.hotbar_slot_container.get_child(0).get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	await _tap(click)
	_check(game.screen_ui.get_selected_hotbar_index() == 0, "mouse selects hotbar slot")
	await create_timer(1.6).timeout
	_check(await game.area_manager.teleport_player(Vector2(112, 547)), "home for 2x inventory")
	await create_timer(0.25).timeout
	await _key(KEY_E)
	await create_timer(0.6).timeout
	root.size = Vector2i(1280, 720)
	await create_timer(0.25).timeout
	_check(root.get_visible_rect().size == Vector2(640, 360), "2x native viewport")
	await _key(KEY_I)
	await _shot("inventory-2x", true)
	await _key(KEY_ESCAPE)
	_check(not game.interaction_manager.is_gameplay_input_locked(), "2x close inventory")


func _finish_ui() -> void:
	unload_current_scene()
	for child: Node in root.get_node("AudioManager").get_children():
		if child is AudioStreamPlayer:
			child.stop()
	var end := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < end:
		await process_frame
	print("Interface captures complete. Failures: ", _errors)
	quit(int(_errors > 0))


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	await _tap(event)


func _pad(code: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	await _tap(event)


func _tap(event: InputEvent) -> void:
	event.set("pressed", true)
	Input.parse_input_event(event)
	await process_frame
	await physics_frame
	event.set("pressed", false)
	Input.parse_input_event(event)
	await create_timer(0.15).timeout


func _shot(label: String, focus := false) -> void:
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if focus:
		_check(root.gui_get_focus_owner() != null, label + " focus")
	_check(shot.get_size() == Vector2i(640, 360), label + " size")
	_check(shot.save_png(_output_dir() + _prefix + "-" + label + ".png") == OK, label + " write")


func _output_dir() -> String:
	return "res://docs/screenshots/mid_autumn/" if _prefix == "f6" else OUT


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fail(label)


func _fail(label: String) -> void:
	_errors += 1
	push_error("UI capture: " + label)
