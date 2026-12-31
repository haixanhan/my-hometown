extends "res://tools/capture_ui.gd"
const GUIDE_OUT := "res://docs/screenshots/controller/"
var pad: Node


func _run() -> void:
	var folder := OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\","/")
	if not folder.get_file().begins_with("block-test-") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(folder+"/"):
		quit(2)
		return
	create_timer(900).timeout.connect(func() -> void: quit(2))
	pad = root.get_node("PadControls")
	print("Controller pads ", Input.get_connected_joypads())
	root.size = Vector2i(640,360)
	change_scene_to_file("res://MainMenu.tscn")
	await scene_changed
	var menu := current_scene
	menu.settings_button.pressed.emit()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner().name == "Controller", "Reach controller options from main menu")
	await _capture("settings")
	await _pad(JOY_BUTTON_A)
	_check(menu.has_node("PadGuide") and paused,"Title screen guide pauses background")
	if not paused:
		quit(1)
		return
	await _pad(JOY_BUTTON_X)
	await _capture("xbox")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_Y)
	_check(pad.key("use") == "Y" and pad.key("bag") == "X","Button conflict swaps instead of duplicating")
	await _capture("bindings")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _capture("options")
	pad.load_profile()
	_check(pad.sony and pad.key("use") == "△" and pad.vibration == 60 and pad.sensitivity == 105 and pad.deadzone == 15,"Saved profile")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_A)
	await _capture("playstation")
	await _pad(JOY_BUTTON_B)
	_check(not paused and root.gui_get_focus_owner().name == "Controller","Return focus")
	await _pad(JOY_BUTTON_B)
	menu.new_game_button.pressed.emit()
	await scene_changed
	await create_timer(0.7).timeout
	var game := current_scene
	var ui: Control = game.screen_ui
	var inv := root.get_node("InventoryManager")
	var life: Node = game.player.life_rpg
	inv.add_item("tra_da",2)
	inv.add_item("banh_bao",2)
	inv.move_stack(1,4)
	life.spend_energy(44)
	var pos: Vector2 = game.player.global_position
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(ui.get_selected_hotbar_index() == 4, "Skip three empty slots")
	_check(not ui._hotbar_slots[4].slot_number_label.visible, "No number hints")
	await _capture("items")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(ui.get_selected_hotbar_index() == 0,"Wrap to first item")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(ui.get_selected_hotbar_index() == 4 and game.player.global_position == pos,"D-pad never moves player")
	await _pad(JOY_BUTTON_Y)
	await create_timer(2.2).timeout
	_check(inv.get_item_quantity("banh_bao") == 1 and life.state.energy == 90, "Remapped use consumes exactly one item")
	var map: Control = ui.get_node("WorldMap")
	var initial: bool = map._data.minimap_visible
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(initial != map._data.minimap_visible,"Toggle minimap")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(paused and ui.get_node("GameSettings").has_node("PadGuide"), "Down opens guide")
	await _pad(JOY_BUTTON_X)
	await _pad(JOY_BUTTON_B)
	_check(game.player.global_position == pos and not paused,"Guide consumes actions")
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_DPAD_UP)
	await _capture("pause")
	await _pad(JOY_BUTTON_A)
	_check(paused and ui.get_node("GameSettings").has_node("PadGuide"),"Open controls in pause menu")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	_check(not paused and not game.interaction_manager.gameplay_input_locked,"Return to play")
	pad.reset_profile()
	await _key(KEY_2)
	_check(ui._hotbar_slots[0].slot_number_label.visible and not game.interaction_manager.using_gamepad, "Keyboard restored")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(ui.get_selected_hotbar_index() == 0, "Selected tea")
	await _pad(JOY_BUTTON_X)
	await create_timer(1.9).timeout
	_check(life.state.energy == 100 and inv.get_item_quantity("tra_da") == 1,"Default use")
	await _axis(JOY_AXIS_LEFT_X,0.1)
	_check(pad.movement().is_zero_approx(),"Ignore stick drift")
	await _axis(JOY_AXIS_LEFT_X,1.0)
	await _axis(JOY_AXIS_TRIGGER_RIGHT,0.9)
	_check(Input.is_action_pressed("pad_run") and game.player.velocity.length() > game.player.SPEED, "RT sprints with the left stick")
	await _axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	await _axis(JOY_AXIS_LEFT_X,0.0)
	await _pad(JOY_BUTTON_BACK)
	_check(map.visible, "View opens map")
	var visible_before: bool = map._data.minimap_visible
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(map.visible and not paused and map._data.minimap_visible == visible_before,"Directions only navigate map")
	await _pad(JOY_BUTTON_B)
	_check(await game.area_manager.teleport_player(Vector2(112,534)), "House doorstep")
	await create_timer(0.3).timeout
	await _pad(JOY_BUTTON_A)
	await create_timer(0.7).timeout
	pad.assign("bag", JOY_BUTTON_X)
	inv.add_item("tra_da",1)
	await _pad(JOY_BUTTON_X)
	_check(ui.is_inventory_open(), "Open bag with remapped button")
	ui._carry_slots[0].grab_focus()
	await _pad(JOY_BUTTON_X)
	_check(ui.is_inventory_open() and ui._split_picked, "Split still works when X opens bag")
	ui._inventory_slots[0].grab_focus()
	await _pad(JOY_BUTTON_A)
	_check(inv.slots[5].get("quantity") == 1, "Transfer half to home")
	await _pad(JOY_BUTTON_B)
	_check(not ui.is_inventory_open(), "Close inventory")
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Controller failures: ",_errors)
	quit(int(_errors>0))


func _axis(id: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = id
	event.axis_value = value
	Input.parse_input_event(event)
	await create_timer(0.12).timeout


func _capture(id: String) -> void:
	if DisplayServer.get_name() == "headless" or not "--capture" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GUIDE_OUT))
	_check(root.get_texture().get_image().save_png(GUIDE_OUT+id+".png") == OK,id)
