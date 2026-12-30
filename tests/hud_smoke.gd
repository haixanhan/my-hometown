extends "res://tools/capture_ui.gd"
## Run with a fresh block-test- profile. Use -- before on the old HUD.

var _profile: String


func _output_dir() -> String:
	return _profile + "/"


func _run() -> void:
	_profile = OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var user_dir := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not _profile.get_file().begins_with("block-test-") or not user_dir.begins_with(_profile + "/"):
		quit(2)
		return
	_prefix = "before" if "before" in OS.get_cmdline_user_args() else "after"
	seed(320640)
	root.size = Vector2i(640, 360)
	if not root.get_node("SaveManager").begin_new_game() or change_scene_to_file("res://scenes/neighborhood_gameplay.tscn") != OK:
		quit(1)
		return
	await scene_changed
	await create_timer(0.7).timeout
	var game := current_scene
	if _prefix == "after":
		await _key(KEY_E)
		var life := game.get_node("LifeRpg")
		_check(life._current == "board" and life._panel._detail_text.contains("Tìm bảng chào"), "job board guides newcomers")
		await _shot("welcome", true)
		var action := root.gui_get_focus_owner() as Button
		var chart: Control = game.screen_ui.get_node("WorldMap")
		var waypoint: Vector2 = game.area_manager._map_data.waypoint
		_check(action != null and action.text.contains("Bảng chào"), "guidance before paid work")
		await _pad(JOY_BUTTON_A)
		_check(chart.visible and chart._canvas.preview == Vector2(616, 440), "map shows welcome sign")
		_check(chart._close_button.text.begins_with("Về bảng"), "map identifies the correct return destination")
		await _shot("notice", true)
		await _pad(JOY_BUTTON_B)
		_check(not chart.visible and root.gui_get_focus_owner() == action and game.interaction_manager.is_gameplay_input_locked(), "back to board")
		_check(game.area_manager._map_data.waypoint == waypoint and life.state.energy == 100, "preview preserves waypoint and energy")
		await _key(KEY_ESCAPE)
		_check(not game.interaction_manager.is_gameplay_input_locked(), "board returns control")
	game.world_clock.restore_minutes(660)
	_check(await game.area_manager.teleport_player(Vector2(112, 547)), "home door")
	for id: String in ["banh_trung_thu", "trai_cay", "nuoc_mia", "banh_bao", "tra_da"]:
		root.get_node("InventoryManager").add_item(id, 3)
	await _key(KEY_3)
	await _shot("hud")
	if _prefix == "after":
		var screen := game.get_node("UI/ScreenUI")
		var objective: Label = screen.get_node("QuestHUD/QuestObjective")
		var prompt: Label = screen.get_node("InteractionPrompt/PromptContents/PromptText")
		_check(objective.text == "Đọc bảng chào khu phố", "objective leaves action key to nearby target")
		_check(prompt.is_visible_in_tree() and prompt.text == "Vào nhà", "door owns the prompt")
		var energy_panel := screen.get_node("LifePanel")
		var shortcuts := screen.get_node("QuestPanel")
		_check(energy_panel._strip.visible and shortcuts._strip.visible, "initial guidance")
		await create_timer(12.1).timeout
		_check(not energy_panel._strip.visible and not shortcuts._strip.visible, "quiet HUD")
		await _shot("quiet")
		await _key(KEY_F1)
		_check(shortcuts._strip.visible and shortcuts.shortcuts.text.contains("J  Nhiệm vụ"), "F1 shows all keys")
		await _shot("controls")
		await _key(KEY_F1)
		_check(not shortcuts._strip.visible, "F1 dismisses help")
		_check_notices(game)
		var wallet := screen.get_node("WalletHUD")
		var money := root.get_node("WalletManager")
		_check(wallet.modulate.a == 0.0, "quiet wallet")
		_check(not money.spend_money(money.get_balance() + 1) and wallet.modulate.a == 1.0, "short balance reveals wallet")
		wallet._collapse()
		money.add_money(1000)
		_check(wallet.modulate.a == 1.0 and wallet.balance_label.text == money.format_vnd(money.get_balance()), "income reveals updated balance")
		money.spend_money(1000)
		_check(screen.hotbar.modulate.a < 1.0, "idle hotbar")
		for row: Array in [[KEY_J, "journal"], [KEY_K, "notebook"], [KEY_L, "life"], [KEY_M, "map"]]:
			await _key(row[0])
			_check(game.interaction_manager.is_gameplay_input_locked(), row[1])
			await _shot(row[1], true)
			if row[0] == KEY_K:
				var roll: Button = shortcuts._actions.get_child(0)
				_check(roll.text == "Lưu bút khu phố" and shortcuts._scroll.get_global_rect().encloses(roll.get_global_rect()), "empty notebook shows memory roll")
			await _key(KEY_ESCAPE)
			_check(not game.interaction_manager.is_gameplay_input_locked(), "close " + row[1])
		for lesson in ["journal","collection","life","map"]:
			_check(game.interaction_manager.guidance.learned(lesson), "Successful screen visit "+lesson)
		await _journal_trip(game, "street")
	await _key(KEY_E)
	await create_timer(0.6).timeout
	if _prefix == "after":
		await _journal_trip(game, "house")
	await _key(KEY_I)
	await _shot("bag", true)
	await _key(KEY_ESCAPE)
	await _measure()
	if "--benchmark" in OS.get_cmdline_user_args():
		await _measure()
		await _measure()
		var previous := DisplayServer.window_get_vsync_mode()
		if previous != DisplayServer.VSYNC_DISABLED:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			await create_timer(1.0).timeout
			print("Diagnostic vsync mode ", DisplayServer.window_get_vsync_mode())
			await _measure()
			DisplayServer.window_set_vsync_mode(previous)
	if _prefix == "after":
		await _exercise(game)
	await _finish_ui()


func _journal_trip(game: Node, location: String) -> void:
	var screen: Control = game.screen_ui
	var panel := screen.get_node("QuestPanel")
	var chart := screen.get_node("WorldMap")
	var data: RefCounted = game.area_manager._map_data
	var original: Vector2 = data.waypoint
	var mark: Vector2 = game.area_manager.player_map_position()
	_check(data.set_waypoint(mark), "place personal mark")
	await _key(KEY_J)
	await _key(KEY_L)
	_check(screen.get_node("LifePanel")._overlay.visible and not panel._overlay.visible, "J to L")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_check(panel._heading.text == "Sổ tay khu phố" and panel._overlay.visible, "L to RB")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	_check(panel._heading.text == "Nhật ký nhiệm vụ", "RB to LB")
	await _pad(JOY_BUTTON_A)
	var preview: Button
	for action: Node in panel._actions.get_children():
		if action is Button and action.text.begins_with("Xem bản đồ"):
			preview = action
	if preview == null:
		_fail("story preview missing")
		await _key(KEY_ESCAPE)
		return
	preview.grab_focus()
	await process_frame
	var scroll: int = panel._scroll.scroll_vertical
	await _pad(JOY_BUTTON_A)
	_check(chart.visible and not panel._overlay.visible and chart._canvas.preview.is_finite(), "preview destination")
	_check(not chart._place_button.visible and not chart._clear_button.visible, "preview has no waypoint tools")
	await _click(chart._canvas, MOUSE_BUTTON_RIGHT)
	await _click(chart._canvas)
	_check(data.waypoint == mark, "preview ignores edit clicks")
	await _shot("destination-" + location, true)
	await _pad(JOY_BUTTON_B)
	_check(not chart.visible and panel._overlay.visible and game.interaction_manager.is_gameplay_input_locked(), "return to journal")
	_check(root.gui_get_focus_owner() == preview and panel._scroll.scroll_vertical == scroll, "restore focus and scroll")
	_check(data.waypoint == mark, "preview preserves personal mark")
	await _key(KEY_ESCAPE)
	_check(not game.interaction_manager.is_gameplay_input_locked(), "resume after journal")
	await _key(KEY_M)
	_check(chart.visible and chart._place_button.visible and chart._clear_button.visible, "normal map restores editing")
	_check(not chart._canvas.preview.is_finite(), "normal map clears preview")
	await _key(KEY_ESCAPE)
	if original.is_finite():
		data.set_waypoint(original)
	else:
		data.clear_waypoint()


func _click(control: Control, button := MOUSE_BUTTON_LEFT) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.position = control.get_global_rect().get_center()
	await _tap(click)


func _exercise(game: Node) -> void:
	var screen: Control = game.screen_ui
	var hud := screen.get_node("GameSettings")
	var gear: Button = hud.get_node("Actions/SETTINGS")
	var home: Button = hud.get_node("Actions/HOME")
	var lock: Node = game.interaction_manager
	_check(screen.hotbar_slot_container.get_child_count() == 5, "five shortcuts")
	_check(screen.item_grid.columns == 7 and screen.item_grid.get_child_count() == 14, "home bag")
	_check(home.get_global_rect().end.x <= 640 and gear.size == Vector2(24, 24), "HUD bounds")
	screen.set_selected_hotbar_index(8)
	await _key(KEY_5)
	_check(screen.hotbar.modulate.a == 1.0, "using a slot restores visibility")
	_check(screen.get_selected_hotbar_index() == 4, "old saves clamp to the fifth shortcut")
	await _click(screen.hotbar, MOUSE_BUTTON_WHEEL_DOWN)
	_check(screen.get_selected_hotbar_index() == 0, "wheel wraps")
	await _key(KEY_4)
	game.get_node("LifeRpg").spend_energy(20)
	await _key(KEY_I)
	_check(not gear.is_visible_in_tree(), "no HUD actions over inventory")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == screen.item_grid.get_child(1), "D-pad selects the next home slot")
	await _key(KEY_ESCAPE)
	await _key(KEY_5)
	await create_timer(3.0).timeout
	_check(root.get_node("InventoryManager").get_item_quantity("tra_da") == 2, "drink from fifth slot")
	screen.set_selected_hotbar_index(3)
	await _click(gear)
	_check(lock.is_gameplay_input_locked() and root.gui_get_focus_owner() == hud._music, "open audio by mouse")
	var minute: int = game.world_clock.get_minutes()
	await _key(KEY_LEFT)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(root.gui_get_focus_owner() == hud._sfx, "D-pad selects effects")
	_check(hud._shortcuts.text.contains("R3"), "settings show controller shortcuts")
	hud._sfx.value = 42
	await _key(KEY_I)
	await _key(KEY_1)
	await _shot("audio", true)
	_check(not screen.is_inventory_open() and screen.get_selected_hotbar_index() == 3, "modal blocks gameplay keys")
	_check(game.world_clock.get_minutes() == minute, "clock paused during settings")
	var audio := root.get_node("AudioManager")
	_check(is_equal_approx(audio.get_music_volume(), 0.79) and is_equal_approx(audio.get_sfx_volume(), 0.42), "live levels")
	var settings := ConfigFile.new()
	_check(settings.load("user://settings.cfg") == OK and settings.get_value("audio", "sfx_volume") == 0.42, "saved volume")
	await _pad(JOY_BUTTON_B)
	_check(not lock.is_gameplay_input_locked(), "B closes audio")
	await _pad(JOY_BUTTON_START)
	_check(root.gui_get_focus_owner() == hud._music, "Start opens audio")
	await _key(KEY_ESCAPE)
	await _click(home)
	await _shot("return", true)
	_check(root.gui_get_focus_owner() == hud._cancel, "cancel selected first")
	await _key(KEY_ESCAPE)
	_check(not lock.is_gameplay_input_locked(), "cancel return")
	root.size = Vector2i(1280, 720)
	await create_timer(0.25).timeout
	await _key(KEY_ESCAPE)
	_check(root.get_visible_rect().size == Vector2(640, 360) and hud._audio.is_visible_in_tree(), "2x viewport")
	await _key(KEY_ESCAPE)
	root.size = Vector2i(640, 360)
	await create_timer(0.25).timeout
	await _click(home)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	await create_timer(0.4).timeout
	if current_scene == game or current_scene == null:
		_fail("return to menu")
		return
	_check(not current_scene.continue_button.disabled, "save available")
	await _shot("menu", true)
	_check(current_scene.music_volume_slider.value == 79 and current_scene.sfx_volume_slider.value == 42, "shared settings")
	current_scene.continue_button.pressed.emit()
	await create_timer(1.0).timeout
	if current_scene == null or not current_scene.has_node("UI/ScreenUI"):
		_fail("resume gameplay")
		return
	_check(current_scene.screen_ui.get_selected_hotbar_index() == 3, "restored selection")
	_check(root.get_node("InventoryManager").get_item_quantity("tra_da") == 2, "restored bag")
	var life := current_scene.get_node("LifeRpg")
	_check(current_scene.interaction_manager.guidance.learned("journal") and current_scene.interaction_manager.guidance.learned("bag"),"Learned controls survive Continue")
	life.spend_energy(life.state.energy - 20)
	_check(life._panel._strip.visible and life._panel._strip_timer.is_stopped(), "low energy stays visible")
	await _shot("energy-low")
	_check(life._panel._notice.visible and life._panel._notice.text.contains("ngồi ghế"), "low energy hint")
	life.spend_energy(20)
	_check(life._panel._strip.visible and life._panel._strip_timer.is_stopped(), "empty energy stays visible")
	await _shot("energy-empty")
	_check(life._panel._notice.text.contains("đi bộ"), "zero energy explains walking")


func _check_notices(game: Node) -> void:
	var queue: Label = game.interaction_manager.notices
	_check(queue == game.screen_ui.get_node("QuestPanel")._notice and queue == game.screen_ui.get_node("LifePanel")._notice, "Only one notice surface")
	queue.post("Mưa",3)
	queue.post("Đã nhận bánh",2)
	queue.post("Đã nhận bánh",2)
	queue.post("Đã nhận trà",2)
	_check(queue.text == "Đã nhận bánh\nĐã nhận trà" and queue.pending.is_empty(),"Deduplicate and merge")
	queue.post("Mở chương",1)
	queue.post("Lỗi",0)
	_check(queue.text == "Lỗi","Critical preemption")
	queue._process(5.1)
	_check(queue.text == "Mở chương","Resume interrupted priority")
	game.interaction_manager.set_gameplay_input_locked(true)
	queue._process(4)
	_check(not queue.visible and queue.current.message == "Mở chương","Pause during modal")
	game.interaction_manager.set_gameplay_input_locked(false)
	queue._process(3.6)
	_check(queue.text.contains("bánh"),"Resume ordinary notice")
	queue.clear_optional()


func _measure() -> void:
	var samples: Array[int] = []
	var calls := 0
	await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var last := start
	for i in 300:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(now - last)
		last = now
		calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	samples.sort()
	print("HUD 300 frames %.2f FPS p95 %.2f ms max calls %d median %.2f ms peak %.2f ms" % [
		300e6 / (last - start), samples[284] / 1000.0, calls, samples[149] / 1000.0, samples.back() / 1000.0])
