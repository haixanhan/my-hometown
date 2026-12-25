extends "res://tests/main_story_smoke.gd"

const OUT := "res://docs/screenshots/mid_autumn/f5_"
var _record := false


func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not profile.get_file().begins_with("story-test-") or not directory.begins_with(profile + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	_record = DisplayServer.get_name() != "headless"
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	var fixture: Dictionary = _quests.get_save_data()
	for core: Dictionary in fixture.quests.values():
		core.status = 3
	_check(_quests.restore_save_data(fixture), "Core prerequisites")
	for i in 100:
		var step: Dictionary = _state.current().steps[0]
		if step.id == "start_festival":
			break
		var option: String = step.get("answer", step.options[0].id if step.has("options") else "")
		_check(_state.finish(step.id, option), step.id)
	_check(not _state.finish("start_festival"), "No bypass")
	_game.world_clock.restore_minutes(1060)
	_check(_save.save_game(), "Save before opening")
	var start := FileAccess.get_file_as_string(SAVE)
	for score: int in ([6] if _record else [0,1,3,5,6]):
		await _continue(start)
		await _route(score)
		if _failures:
			break
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("F5 party smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _route(score: int) -> void:
	var fest: RefCounted = _quests.festival
	var extra := score
	for quest: Dictionary in fest.quests:
		if quest.id == "fest_14":
			continue
		if quest.type == "P":
			if extra <= 0:
				continue
			extra -= 1
		_check(fest.start(quest.id), "Start " + quest.id)
		for step: Dictionary in quest.steps:
			var answer: String = step.get("answer", step.options[0].id if step.has("options") else "")
			_check(fest.advance(quest.id, step.id, answer).is_empty(), "Advance " + step.id)
		_check(fest.claim(quest.id).is_empty(), "Claim " + quest.id)
	_check(fest.can_open() and fest.sparkle() == score, "Real prerequisite chain")
	var complete: Dictionary = fest.capture()
	for pillar: Dictionary in fest.pillars.values():
		var missing := complete.duplicate(true)
		missing.records.erase(pillar.required[0])
		fest.restore(missing)
		_check(not fest.start("fest_14"), "Missing pillar")
	fest.restore(complete)
	await _point("festival")
	_press("Xem Bảng Chuẩn bị")
	_press("Đợi chút nữa")
	_check(fest.pending_step("fest_14").id == "check_board", "Wait without advancing")
	await _point("festival")
	_press("Đã đủ mọi thứ")
	_press("Đợi tới 19 giờ" if score == 6 else "Khai hội ngay")
	if _story.film == null:
		_check(false, "E opens six scenes")
		return
	var balance: int = root.get_node("WalletManager").get_balance()
	var items: Dictionary = root.get_node("InventoryManager").get_all_items()
	var mid := ""
	var seen: Array[int] = []
	var last := -1
	var captured_stage := -1
	var hero_frames: Dictionary = {}
	var player_frames: SpriteFrames = _game.player.animated_sprite.sprite_frames
	var minute: int = _game.world_clock.get_minutes()
	if score == 6:
		_check(minute == 1140, "Later begins at 19:00")
	while _story.film != null:
		var film: Node = _story.film
		var i: int = film.stage
		var hero: AnimatedSprite2D = _story.yard.show.hero
		if hero != null:
			hero_frames.get_or_add(hero.animation, {})[hero.frame] = true
		if i != last:
			last = i
			seen.append(i)
			var clip: StringName = [&"hold_down", &"mooncake_down", &"parade_right", &"clap_left", &"", &"greet_down"][i]
			_check(not _game.player.visible, "Real player hidden during film")
			if clip == &"":
				_check(hero == null, "Sky cutaway has no duplicate player")
			else:
				_check(hero != null and hero.animation == clip and hero.is_visible_in_tree(), "Hero plays " + String(clip))
			if i == 2:
				_check(not fest.claim("fest_14").is_empty() and _save.save_game(), "No mid-scene reward")
				mid = FileAccess.get_file_as_string(SAVE)
			if i == 3:
				if score == 3:
					await _pad(JOY_BUTTON_A)
				else:
					await _key(KEY_ESCAPE if score == 0 else KEY_E)
				_check(film.skipped if score == 0 else film.hits > 0, "Skip or play")
			if i == 4:
				for n in score % 3:
					if score == 5:
						await _pad(JOY_BUTTON_DPAD_RIGHT)
					else:
						await _key(KEY_RIGHT)
				await _key(KEY_E)
		# Keep sampling animation frames while waiting for the capture pose.
		if _record and captured_stage != i and film.elapsed >= [3.6, 1.56, 2.4, 1.45, 0.96, 0.72][i]:
			captured_stage = i
			await _shot(film.PHASES[i])
		await process_frame
	for clip: StringName in [&"hold_down", &"mooncake_down", &"parade_right", &"clap_left", &"greet_down"]:
		_check(hero_frames.get(clip, {}).size() == 8, "All frames of " + String(clip))
	_check(hero_frames.has(&"idle_down"), "Return to idle for the photo")
	_check(_game.player.visible and _game.player.animated_sprite.sprite_frames == player_frames, "Restore original player")
	_check(seen == [0,1,2,3,4,5] and fest.party_done and fest.wish == fest.WISHES[score%3], "All scenes and wish")
	_check(not paused and not _game.interaction_manager.is_gameplay_input_locked() and _game.get_node("UI").visible, "HUD and control")
	_check(_game.world_clock.get_minutes() == minute and _story.yard.phase == "after_party", "Clock and yard")
	_check(root.get_node("WalletManager").get_balance() == balance, "No auto-claim")
	await _shot("control")
	if score == 0:
		await _continue(mid)
		_check(fest.watching_pending() and not fest.party_done, "Mid-scene Continue")
		await _point("festival")
		_press("Xem Đêm Rằm")
		while _story.film != null:
			await process_frame
	await _key(KEY_J)
	_press("Trung thu · Bảng Chuẩn bị")
	_press("Nhận thưởng · Đêm Rằm")
	_check(fest.did("fest_14") and not fest.claim("fest_14").is_empty(), "Manual reward once")
	await _key(KEY_ESCAPE)
	_check(_save.save_game(), "Save after party")
	await _continue()
	_check(fest.party_done and _story.yard.phase == "after_party", "Continue after party")
	await _shot("continue")
	if score == 6:
		await _point("festival")
		_press("Xem lại Đêm Rằm")
		_check(_story.film != null, "Replay")
		await process_frame
		_check(not _game.get_node("UI").visible, "Replay hides HUD")
		while _story.film != null:
			await process_frame
		_check(_game.get_node("UI").visible and not _game.interaction_manager.is_gameplay_input_locked(), "Replay restores HUD and controls")
		await _shot("replay")
		await _go(Vector2(2105,255))
		await _wait(1.0)
		_check(_story.yard.phase.is_empty(), "Unload")
		await _go(Vector2(464,560))
		_check(_story.yard.phase == "after_party", "Reload")
	_check(not fest.claim("fest_14").is_empty() and root.get_node("WalletManager").get_balance() == balance + 20000 and items == root.get_node("InventoryManager").get_all_items(), "Reward and items stable")
	print("Party score ",score," checked")


func _shot(file: String) -> void:
	if not _record:
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(OUT + file + ".png") == OK, "Capture " + file)

func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(0.06)
