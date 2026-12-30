extends SceneTree

var failures := 0
var last := 0
var peak := 0
var stage := ""
var checking_exit := false


func _initialize() -> void:
	_run.call_deferred()


func _finalize() -> void:
	if checking_exit:
		print("Menu exit failures: ", int(FileAccess.file_exists("user://savegame.json")))


func _frame() -> void:
	var now := Time.get_ticks_usec()
	if last:
		peak = maxi(peak, now - last)
		if now - last > 50000:
			print(stage, " stall ms ", (now - last) / 1000.0)
	last = now


func _run() -> void:
	var folder := OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	var user := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not folder.get_file().begins_with("story-test-") or not user.begins_with(folder + "/") or FileAccess.file_exists("user://savegame.json"):
		quit(2)
		return
	var timeout := func() -> void: quit(2)
	var watchdog := create_timer(45)
	if not watchdog.timeout.is_connected(timeout):
		watchdog.timeout.connect(timeout)
	if not process_frame.is_connected(_frame):
		process_frame.connect(_frame)
	for fresh: bool in [true, false]:
		stage = "menu"
		last = 0
		peak = 0
		change_scene_to_file("res://MainMenu.tscn")
		await scene_changed
		if OS.get_cmdline_user_args().has("--early-quit"):
			await process_frame
			checking_exit = true
			current_scene.quit_button.pressed.emit()
			return
		var entered := Time.get_ticks_usec()
		while Time.get_ticks_usec() - entered < 1000000:
			await process_frame
		print("menu peak ms ", peak / 1000.0, " elapsed ms ", (Time.get_ticks_usec() - entered) / 1000.0)
		stage = "new" if fresh else "continue"
		peak = 0
		var start := Time.get_ticks_usec()
		var button: Button = current_scene.new_game_button if fresh else current_scene.continue_button
		if button.disabled:
			quit(1)
			return
		button.pressed.emit()
		button.pressed.emit()
		await scene_changed
		if current_scene.scene_file_path != "res://scenes/neighborhood_gameplay.tscn":
			quit(1)
			return
		if not current_scene.interaction_manager.is_gameplay_input_locked() or root.get_node("SaveManager")._gameplay_active:
			push_error("Input or save enabled before startup completed")
			failures += 1
		while current_scene.interaction_manager.is_gameplay_input_locked():
			await process_frame
		if not root.get_node("SaveManager")._gameplay_active or not current_scene.world_clock.is_processing():
			push_error("Startup did not restore saves and the clock")
			failures += 1
		var ready_ms := (Time.get_ticks_usec() - start) / 1000.0
		await create_timer(0.65).timeout
		print(stage, " ready ms ", ready_ms, " peak ms ", peak / 1000.0)
		var wallet := root.get_node("WalletManager")
		if fresh:
			wallet.add_money(1234)
			if not root.get_node("SaveManager").save_game():
				failures += 1
		elif wallet.get_balance() != 1234:
			failures += 1
	process_frame.disconnect(_frame)
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Startup D9 failures: ", failures)
	quit(int(failures > 0))
