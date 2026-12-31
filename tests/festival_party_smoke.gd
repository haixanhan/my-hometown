extends "res://tests/main_story_smoke.gd"

const OUT := "res://docs/screenshots/mid_autumn/f5_"
var _record := false
var _preview := false
var _rep := 0


func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not profile.get_file().begins_with("story-test-") or not directory.begins_with(profile + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	_record = DisplayServer.get_name() != "headless"
	_preview = _record and OS.get_cmdline_user_args().has("--reputation")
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
	if OS.get_cmdline_user_args().has("--pho"):
		var kitchen: RefCounted = _game.player.life_rpg.state.pho
		kitchen.flags["started"] = true
		kitchen.basket.assign(LIFE.PHO.INGREDIENTS)
		kitchen.cooking = 3
		kitchen.flags["festival"] = true
	_check(_save.save_game(), "Save before opening")
	var start := FileAccess.get_file_as_string(SAVE)
	var cases := {0: 6, 19: 1, 20: 0, 49: 5, 50: 3, 80: 6}
	for rep: int in ([19, 20, 50] if _preview else ([80] if _record else cases.keys())):
		_rep = rep
		await _continue(start)
		await _route(cases[rep])
		if _failures:
			break
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("F5 party smoke failures: ", _failures)
	quit(1 if _failures else 0)


func _route(score: int) -> void:
	var fest: RefCounted = _quests.festival
	var life: Node = _game.get_node("LifeRpg")
	var level := 0 if _rep < 20 else (1 if _rep < 50 else 2)
	var fine := 1 if _rep in [19, 49] and not _record else 0
	var before := _rep + fine
	var earned: int = _quests.get_earned_reputation()
	life.state.reputation_bonus = maxi(0, before - earned)
	life.state.fines = maxi(0, earned - before)
	_check(life.reputation() == before and fest.program == -1, "Live total before opening")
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
	await _key(KEY_J)
	_press("Trung thu · Bảng Chuẩn bị")
	await _check_program_panel(before)
	await _key(KEY_ESCAPE)
	await _point("festival")
	_press("Xem Bảng Chuẩn bị")
	_press("Đợi chút nữa")
	_check(fest.pending_step("fest_14").id == "check_board", "Wait without advancing")
	await _point("festival")
	_press("Đã đủ mọi thứ")
	_press("Chuẩn bị thêm")
	_check(fest.program == -1 and fest.pending_step("fest_14").id == "open_party", "Postpone without locking")
	if fine:
		life.orchard.apply_fine(1)
	await _point("festival")
	await _check_program_panel(_rep)
	_press("Đợi tới 19 giờ" if score == 6 else "Khai hội ngay")
	_check(fest.program == level and life.reputation() == _rep, "Correct program at %d" % _rep)
	if _story.film == null:
		_check(false, "E opens the festival")
		return
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(fest.capture()))
	_check(fest.can_restore(snapshot), "JSON round trip during party")
	snapshot.program = -1
	_check(not fest.can_restore(snapshot), "Reject missing program after opening")
	snapshot.version = 3
	snapshot.erase("program")
	var legacy := preload("res://scripts/festival_state.gd").new()
	_check(legacy.configure(_state, root.get_node("WalletManager")) and legacy.can_restore(snapshot), "v3 party loads")
	legacy.restore(snapshot)
	_check(legacy.program == 2, "Legacy party keeps full program")
	var balance: int = root.get_node("WalletManager").get_balance()
	var items: Dictionary = root.get_node("InventoryManager").get_all_items()
	var mid := ""
	var seen: Array[int] = []
	var last := -1
	var captured_stage := -1
	var reflected := false
	var sparklers := false
	var toast := false
	var hero_frames: Dictionary = {}
	var player_frames: SpriteFrames = _game.player.animated_sprite.sprite_frames
	var minute: int = _game.world_clock.get_minutes()
	if score == 6:
		_check(minute == 1140, "Later begins at 19:00")
	while _story.film != null:
		if _story.film.stage == 5 and _story.film.elapsed > 1.9 and _story.film.photo.scene.countdown < 0:
			var lens: Control = _story.film.photo
			_check(lens.scene.get_parent() == _story.yard and lens.scene.get_world_2d() == _game.player.get_world_2d(), "Group stays in the real banquet yard")
			_check(lens.camera == _game.player.get_node("Camera2D") and _story.yard.show.posing, "Portrait uses gameplay camera and banquet tables")
			_check(lens.scene.lion == (level >= 1) and lens.scene.fireworks == (level == 2), "Portrait reflects the locked festival program")
			var aim: Vector2 = lens.camera.offset
			await _key(KEY_RIGHT)
			await _key(KEY_UP)
			await _key(KEY_EQUAL)
			_check(lens.pan == Vector2(4,-4) and lens.zoom_step == 1, "Portrait camera moves and zooms")
			_check(lens.camera.offset != aim and lens.camera.zoom.is_equal_approx(Vector2.ONE * 2.04), "Lens controls change actual world framing")
			await _key(KEY_LEFT)
			await _key(KEY_DOWN)
			await _key(KEY_MINUS)
			_check(lens.pan == Vector2.ZERO and lens.zoom_step == 0, "Portrait camera resets")
			await _key(KEY_SPACE)
			_check(lens.scene.countdown >= 0, "Space starts timer")
		var film: Node = _story.film
		var i: int = film.stage
		var hero: AnimatedSprite2D = _story.yard.show.hero
		if hero != null:
			hero_frames.get_or_add(hero.animation, {})[hero.frame] = true
		if i != last:
			last = i
			seen.append(i)
			if i in [1, 5]:
				_check(_story.yard.has_node("BacNam") == OS.get_cmdline_user_args().has("--pho"), "Bác Năm invitation at %d, stage %d" % [_rep, i])
			var clip: StringName = [&"hold_down", &"mooncake_down", &"parade_right", &"clap_left", &"", &"greet_down"][i]
			_check(not _game.player.visible, "Real player hidden during film")
			if clip == &"":
				_check(hero == null, "Sky cutaway has no duplicate player")
			else:
				_check(hero != null and hero.animation == clip and hero.is_visible_in_tree(), "Hero plays " + String(clip))
			if i == 1:
				_check(not fest.claim("fest_14").is_empty() and _save.save_game(), "No mid-scene reward")
				mid = FileAccess.get_file_as_string(SAVE)
			if i == 3:
				if score == 3:
					await _pad(JOY_BUTTON_A)
				else:
					await _key(KEY_ESCAPE if score == 0 else KEY_E)
				_check(film.skipped if score == 0 else film.hits > 0, "Skip or play")
			if i == 4:
				_check(_story.yard.phase == ("fireworks" if level == 2 else "moonlight"), "Night sky matches reputation")
				for n in score % 3:
					if score == 5:
						await _pad(JOY_BUTTON_DPAD_RIGHT)
					else:
						await _key(KEY_RIGHT)
				await _key(KEY_E)
		if _story.yard.phase == "banquet" and not toast and film.elapsed >= 5.28:
			toast = true
			_check(film._line.text.contains("Chúc tụi nhỏ"), "Bà Sáu leads the toast before the next act")
			if _preview:
				await _shot("toast")
		if _story.yard.phase == "sparkler_run":
			sparklers = true
			if _preview and captured_stage == 1 and _story.yard.show.time > 1.45:
				await _shot("sparkler_run")
				captured_stage = -2
		elif _story.yard.phase == "watch_sky":
			reflected = true
			if _preview and captured_stage == 4 and _story.yard.show.time > 2.25:
				await _shot("watch_sky")
				captured_stage = -2
		# Keep sampling animation frames while waiting for the capture pose.
		elif _record and captured_stage != i and film.elapsed >= [3.6, 1.56, 2.4, 1.45, 0.96, 1.8][i]:
			captured_stage = i
			await _shot(_story.yard.phase)
		await process_frame
	for clip: StringName in [&"hold_down", &"mooncake_down", &"parade_right", &"clap_left", &"greet_down"]:
		if level == 0 and clip in [&"parade_right", &"clap_left"]:
			continue
		_check(hero_frames.get(clip, {}).size() == 8, "All frames of " + String(clip))
	_check(hero_frames.has(&"idle_down"), "Return to idle for the photo")
	_check(_game.player.visible and _game.player.animated_sprite.sprite_frames == player_frames, "Restore original player")
	var expected := [0,1,4,5] if level == 0 else [0,1,2,3,4,5]
	_check(seen == expected and fest.party_done and fest.wish == fest.WISHES[score%3], "All scenes and wish")
	_check(_activities.memories.book.has("group_photo") and _activities.memories.book.has("lantern_parade") == (level >= 1), "Album matches actual procession")
	_check(reflected == (level == 2), "Firework lighting only at 50+")
	_check(sparklers == (level >= 1), "Running children with sparklers only at 20+")
	_check(toast, "Every program includes the banquet toast")
	var old_ending: Dictionary = fest.capture()
	old_ending.version = 3
	old_ending.erase("program")
	_check(legacy.can_restore(old_ending), "v3 ending validates")
	legacy.restore(old_ending)
	_check(legacy.program == 2 and legacy.party_done and legacy.wish == fest.wish, "v3 ending keeps its wish and fireworks")
	_check(not paused and not _game.interaction_manager.is_gameplay_input_locked() and _game.get_node("UI").visible, "HUD and control")
	_check(_game.world_clock.get_minutes() == minute and _story.yard.phase == "after_party", "Clock and yard")
	_check(root.get_node("WalletManager").get_balance() == balance, "No auto-claim")
	await _shot("control")
	if _rep in [0, 20, 50] and not _record:
		await _continue(mid)
		_check(fest.watching_pending() and not fest.party_done and fest.program == level, "Mid-scene Continue")
		_check(not _activities.memories.book.has("group_photo"), "No unfinished party photographs")
		await _point("festival")
		_press("Xem Đêm Rằm")
		while _story.film != null:
			if _story.film.stage == 5 and _story.film.elapsed > 1.9 and _story.film.photo.scene.countdown < 0:
				await _key(KEY_SPACE)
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
	if _record:
		await _verify_print()
	if score == 6 or _rep == 20:
		var new_life: Node = _game.get_node("LifeRpg")
		new_life.state.reputation_bonus = 80 if level != 2 else 0
		new_life.state.fines = 0
		await _point("festival")
		_press("Xem lại Đêm Rằm")
		_check(_story.film != null and fest.program == level, "Replay after reputation changes")
		await process_frame
		_check(not _game.get_node("UI").visible, "Replay hides HUD")
		while _story.film != null:
			if _story.film.stage == 5 and _story.film.elapsed > 1.9 and _story.film.photo.scene.countdown < 0:
				await _pad(JOY_BUTTON_B)
			_check(_story.film._program == level, "Replay program stays locked")
			await process_frame
		_check(_game.get_node("UI").visible and not _game.interaction_manager.is_gameplay_input_locked(), "Replay restores HUD and controls")
		await _shot("replay")
		await _go(Vector2(2105,255))
		await _wait(1.0)
		_check(_story.yard.phase.is_empty(), "Unload")
		await _go(Vector2(464,560))
		_check(_story.yard.phase == "after_party", "Reload")
	_check(not fest.claim("fest_14").is_empty() and root.get_node("WalletManager").get_balance() == balance + 20000 and items == root.get_node("InventoryManager").get_all_items(), "Reward and items stable")
	print("Party score ",score," reputation ",_rep," checked")


func _check_program_panel(rep: int) -> void:
	var panel: Control = _activities.get("_panel")
	var bar: ProgressBar = panel.get("_progress")
	var goal := 20 if rep < 20 else 50
	_check(_detail().contains("Danh tiếng %d " % rep), "Preview shows current total")
	_check(bar.visible and bar.max_value == goal and bar.value == mini(rep, goal), "Progress to next milestone")
	var initial_size := root.size
	for size: Vector2i in [Vector2i(640,360), Vector2i(1280,720)]:
		root.size = size
		await process_frame
		await process_frame
		_check(panel.get_global_rect().encloses(panel._panel.get_global_rect()), "Program fits at %s" % size)
		_check(panel._scroll.size.y >= 24, "Room to select an action")
	root.size = initial_size
	if _preview:
		await _shot("board" if _button("Chuẩn bị thêm") == null else "confirm")


func _verify_print() -> void:
	var roll: Control = load("res://scripts/ui/memory_roll.gd").new()
	root.add_child(roll)
	roll.present(_activities.memories.pages(),false,false)
	var found := false
	for page: Dictionary in roll.pages:
		roll._seek(page.center-160,false)
		if page.note.text.contains("PNG"):
			found = true
			await _key(KEY_F)
			_check(is_instance_valid(roll._view),"Portrait opens after Continue")
			if is_instance_valid(roll._view):
				for style in 4:
					var path: String = await roll._view.export_png("user://proofs")
					var print_image := Image.load_from_file(path)
					_check(print_image != null and print_image.get_size() == (Vector2i(640,360) if style == 0 else Vector2i(672,418)), "Export style %d" % style)
					await _key(KEY_RIGHT)
				await _key(KEY_ESCAPE)
			break
	_check(found, "Full resolution picture in album")
	roll.queue_free()
	await process_frame


func _shot(file: String) -> void:
	if not _record:
		return
	if _preview:
		if file not in ["board", "confirm", "watch_sky", "moonlight", "fireworks", "banquet", "toast", "lion_dance", "sparkler_run"]:
			return
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png("res://docs/screenshots/mid_autumn/rep_%d_%s.png" % [_rep, file]) == OK, "Program preview")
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
