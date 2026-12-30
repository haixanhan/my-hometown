extends "res://tests/pho_smoke.gd"


func _run() -> void:
	folder = OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\","/")
	if not folder.get_file().begins_with("story-test-") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(folder+"/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	create_timer(140).timeout.connect(func() -> void: quit(2))
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	await _menu()
	current_scene.play_intro = true
	await _shot("menu")
	current_scene._style_title(true)
	await _shot("sign")
	current_scene._style_title(false)
	current_scene.settings_button.pressed.emit()
	_check(not current_scene.petals.visible, "Static menu by default")
	current_scene.motion_toggle.button_pressed = true
	await _shot("settings")
	_check(current_scene.petals.visible and current_scene.drift.is_running(), "Petal motion enabled")
	current_scene.motion_toggle.button_pressed = false
	_check(not current_scene.petals.visible and not current_scene.drift.is_valid(), "Stop petal motion")
	await _key(KEY_ESCAPE)
	current_scene.replay.pressed.emit()
	_check(not current_scene.film.special,"First replay cannot reveal P7")
	await _key(KEY_ESCAPE)
	_check(current_scene.film == null and current_scene.replay.has_focus(),"Replay skip returns focus")
	current_scene.new_game_button.pressed.emit()
	var film: Control = current_scene.film
	_check(not film.special and not film.replay,"Clean start")
	await _frame_at(film,3.9,"dream")
	await _frame_at(film,13.4,"bus")
	await _frame_at(film,22.6,"tag")
	_check(film.waiting == "name","Name pause")
	film.field.text = "  Hải Anh "
	film.field.text_changed.emit(film.field.text)
	for direction: JoyButton in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
		var press := InputEventJoypadButton.new()
		press.button_index = direction
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		press.pressed = false
		Input.parse_input_event(press)
		await process_frame
		if direction == JOY_BUTTON_DPAD_RIGHT:
			_check(film.field.text == "An" and film.send.has_focus(), "D-pad suggests a name")
			await _shot("suggestion")
	_check(film.field.text == "  Hải Anh ", "D-pad restores typed name")
	film.send.pressed.emit()
	await _frame_at(film,36.5,"choice")
	_check(film.waiting == "reply","Reply pause")
	film.answers[1].pressed.emit()
	await _frame_at(film,39.15,"phone")
	_check(film.rows[5].text == film.REPLIES[1],"Reply rendered")
	for i in 9:
		await _frame_at(film,film.art.CUTS[i]+0.74,film.art.SHOTS[i])
	await _frame_at(film,61.5,"named")
	_check(film.luggage.text == "Hải Anh","Name tag visible")
	await _frame_at(film,65.6,"logo")
	await scene_changed
	await _bind_game()
	_check(_game.world_clock.get_minutes()==420 and _state.p7.capture().is_empty(),"No advance")
	_check(_save.opening == {"name":"Hải Anh","reply":1},"New profile")
	_check(_save.save_game(),"Save")
	await _menu()
	var bytes := FileAccess.get_file_as_bytes(SAVE)
	current_scene.replay.pressed.emit()
	film = current_scene.film
	_check(film.profile.reply == 1 and not film.special,"Normal replay")
	await _frame_at(film,36.9,"saved")
	_check(film.waiting == "" and film.rows.size()>5 and film.rows[5].text == film.REPLIES[1],"Read only")
	film.skip.pressed.emit()
	await _wait(0.1)
	_check(FileAccess.get_file_as_bytes(SAVE)==bytes,"Replay preserves save")
	current_scene.play_intro = true
	current_scene.continue_button.pressed.emit()
	await scene_changed
	await _bind_game()
	_check(_save.opening.name == "Hải Anh","Continue preserves name")
	_state.p7.clues.assign([1,2,3,4,8])
	_state.p7.stage = 15
	_save.save_game()
	await _menu()
	current_scene.replay.pressed.emit()
	film = current_scene.film
	await _frame_at(film,3.9,"special")
	_check(film.special and film.subtitle.text.contains("Tí"),"Special replay")
	await _frame_at(film,62.5,"return")
	_check(film.subtitle.text.contains("trở về nhà"),"Special ending")
	film.skip.pressed.emit()
	current_scene.play_intro = true
	current_scene.new_game_button.pressed.emit()
	current_scene.confirm_button.pressed.emit()
	_check(not current_scene.film.special,"No spoiler on restart")
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_B
	event.pressed = true
	Input.parse_input_event(event)
	await scene_changed
	await _bind_game()
	_check(_save.opening.name == "" and _state.p7.capture().is_empty(),"B skip resets profile")
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("P10 smoke failures: ",_failures)
	quit(int(_failures>0))


func _frame_at(film: Control,t: float,id: String) -> void:
	if DisplayServer.get_name() != "headless" or film.replay:
		film.elapsed = t
		# A timer can expire on the same long frame that mounted the replay.
		# Let the film process the seek before inspecting the generated rows.
		await process_frame
		await process_frame
	else:
		while film.elapsed < t and film.waiting.is_empty():
			await process_frame
	await _wait(0.1)
	await _shot(id)
