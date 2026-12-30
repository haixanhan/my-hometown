extends "res://tools/capture_ui.gd"

var folder: String


func _output_dir() -> String:
	return folder + "/"


func _choose(menu: OptionButton, index: int) -> void:
	menu.select(index)
	menu.item_selected.emit(index)


func _run() -> void:
	folder = OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var user := ProjectSettings.globalize_path("user://").replace("\\", "/")
	var resume := OS.get_cmdline_user_args().has("resume")
	if not folder.get_file().begins_with("block-test-") or not user.begins_with(folder + "/") or (not resume and FileAccess.file_exists("user://savegame.json")):
		quit(2)
		return
	_prefix = "reading"
	root.size = Vector2i(640, 360)
	var prefs := root.get_node("AudioManager")
	_check(prefs.large_text == resume and prefs.reading_speed == (3 if resume else 1), "defaults or saved preferences")
	change_scene_to_file("res://MainMenu.tscn")
	await scene_changed
	var menu := current_scene
	menu.settings_button.pressed.emit()
	var contents: Control = menu.settings_back_button.get_parent()
	if DisplayServer.get_name() == "windows":
		_check(menu.vsync_toggle.button_pressed == resume, "Windows VSync default and restart")
		_check(Engine.max_fps == 60, "Windows frame cap")
	_check(not menu.vsync_toggle.get_global_rect().intersects(menu.motion_toggle.get_global_rect()), "header actions fit")
	var size_menu: OptionButton = contents.get_node("TextSize/Options")
	var speed: OptionButton = contents.get_node("ReadingSpeed/Options")
	_check(size_menu.selected == int(resume) and speed.selected == prefs.reading_speed, "main menu matches preferences")
	if resume:
		menu.vsync_toggle.button_pressed = false
		await _finish_ui()
		return
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(menu.motion_toggle.has_focus(), "focus petals")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	_check(menu.vsync_toggle.has_focus(), "focus VSync")
	menu.vsync_toggle.button_pressed = true
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(menu.music_volume_slider.has_focus(), "return to volume")
	_choose(size_menu, 1)
	_choose(speed, 3)
	size_menu.grab_focus()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(speed.has_focus(), "D-pad reaches reading speed")
	await _shot("menu", true)
	_check(root.get_visible_rect().encloses(menu.settings_panel.get_global_rect()), "settings fit")
	await _key(KEY_ESCAPE)
	_check(menu.settings_button.has_focus(), "return focus")
	menu.new_game_button.pressed.emit()
	await scene_changed
	await create_timer(0.8).timeout
	var screen: Control = current_scene.screen_ui
	var ui := current_scene.get_node("UI")
	var settings := screen.get_node("GameSettings")
	await _key(KEY_ESCAPE)
	var game_speed: OptionButton = settings._audio.get_node("ReadingSpeed/Options")
	var game_size: OptionButton = settings._audio.get_node("TextSize/Options")
	_check(game_size.selected == 1 and game_speed.selected == 3, "both menus agree")
	await _shot("settings", true)
	_check(root.get_visible_rect().encloses(settings._audio.get_parent().get_global_rect()), "game settings fit")
	await _key(KEY_ESCAPE)
	for key: Key in [KEY_J, KEY_K, KEY_L]:
		await _key(key)
		var panel := screen.get_node("LifePanel" if key == KEY_L else "QuestPanel")
		await _shot("book-" + OS.get_keycode_string(key), true)
		_check(panel._description.get_theme_font_size("font_size") == 15, "large book text")
		_check(root.get_visible_rect().encloses(panel._panel.get_global_rect()), "book fits")
		await _key(KEY_ESCAPE)
	var phrase := "Những người hàng xóm rủ Nguyễn đi ngắm trăng ở sân chung. "
	await _key(KEY_J)
	var journal := screen.get_node("QuestPanel")
	journal.display("Ghi chép trong xóm", phrase.repeat(12))
	journal.add_action("Xem bản đồ · Trở về sân chung trước khi bắt đầu Đêm hội Trăng rằm", func() -> void: pass)
	await _shot("pages", true)
	_check(journal._page_button.is_visible_in_tree(), "long journal offers pages")
	_check(root.get_visible_rect().encloses(journal._panel.get_global_rect()), "long journal fits")
	var action: Button = journal._actions.get_child(0)
	_check(journal._scroll.get_global_rect().encloses(action.get_global_rect()), "wrapped action stays visible")
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(journal._page_button.has_focus(), "page button reachable")
	await _pad(JOY_BUTTON_A)
	_check(journal._description.lines_skipped == 5, "next journal page")
	for page in 20:
		if journal._description.lines_skipped == 0:
			break
		journal._page_button.pressed.emit()
	_check(journal._description.lines_skipped == 0, "journal wraps to first page")
	await _key(KEY_ESCAPE)
	var lines: Array[String] = [phrase.repeat(22), "Mai ghé nữa nhé."]
	ui.start_dialogue("Người kể chuyện", lines)
	await _shot("large")
	_check(ui.dialogue_text.visible_ratio == 1.0 and ui.dialogue_lines.size() > 2, "instant and paged")
	var read := ""
	var pages: int = ui.dialogue_lines.size()
	for page in pages:
		if not ui.dialogue_active:
			break
		_check(ui.current_line_index == page, "one page per press")
		_check(root.get_visible_rect().encloses(ui.dialogue_box.get_global_rect()), "dialogue fits")
		read += ui.dialogue_text.text
		await _key(KEY_E)
	await create_timer(0.25).timeout
	_check(read == "".join(lines) and not ui.dialogue_active, "all text preserved")
	for index in 3:
		await _key(KEY_ESCAPE)
		_choose(game_speed, index)
		_choose(game_size, 0)
		await _key(KEY_ESCAPE)
		var sample: Array[String] = [phrase.repeat(3), "Hẹn gặp lại!"]
		ui.start_dialogue("Người kể chuyện", sample)
		await create_timer(0.3).timeout
		_check(ui._rate == [24.0, 45.0, 80.0][index] and ui.dialogue_text.visible_ratio < 1.0, "typing speed")
		await _pad(JOY_BUTTON_A)
		_check(ui.current_line_index == 0 and ui.dialogue_text.visible_ratio == 1.0, "reveal without skipping")
		if index == 1:
			await _shot("standard")
		await _pad(JOY_BUTTON_A)
		_check(ui.current_line_index == 1, "advance once")
		ui.close_dialogue()
		await create_timer(0.3).timeout
	await _key(KEY_ESCAPE)
	_choose(game_size, 1)
	_choose(game_speed, 3)
	await _key(KEY_ESCAPE)
	_check(await current_scene.area_manager.teleport_player(Vector2(112, 547)), "reach house")
	await create_timer(0.35).timeout
	await _key(KEY_E)
	await create_timer(0.6).timeout
	var inventory := root.get_node("InventoryManager")
	_check(inventory.add_item("tra_da", 4), "prepare stack")
	await _key(KEY_I)
	_check(screen.is_inventory_open(), "open storage")
	screen._carry_slots[0].grab_focus()
	await _key(KEY_T)
	await _key(KEY_ESCAPE)
	_check(screen.is_inventory_open() and screen._picked == -1, "cancel split keeps bag open")
	await _key(KEY_T)
	screen._inventory_slots[0].grab_focus()
	await _key(KEY_ENTER)
	_check(inventory.slots[0].get("quantity") == 2 and inventory.slots[5].get("quantity") == 2, "keyboard split")
	await _pad(JOY_BUTTON_X)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _shot("split", true)
	await _pad(JOY_BUTTON_A)
	_check(inventory.slots[5].get("quantity") == 1 and inventory.slots[6].get("quantity") == 1, "controller split")
	await _pad(JOY_BUTTON_B)
	_check(not screen.is_inventory_open(), "controller closes inventory")
	await _finish_ui()
