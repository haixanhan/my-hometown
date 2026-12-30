extends "res://tests/main_story_smoke.gd"

# Real renderer, fresh MYHOMETOWN_STORY_TEST_ROOT under APPDATA.
var _last_us := 0
var _frames := 0
var _slow := 0
var _peak_us := 0
var _next := 0
var _phase := "startup"


func _sample() -> void:
	var now := Time.get_ticks_usec()
	var delta := now - _last_us
	_last_us = now
	_frames += 1
	_slow += int(delta > 33333)
	_peak_us = maxi(delta, _peak_us)
	if now < _next:
		return
	_next = now + 5000000
	print("sample ", now, " ", _phase, " ", _frames, " ", _slow, " ", _peak_us,
		" ", Performance.get_monitor(Performance.MEMORY_STATIC),
		" ", get_node_count(), " ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		" ", Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))


func _run() -> void:
	var profile := OS.get_environment("MYHOMETOWN_STORY_TEST_ROOT").replace("\\", "/")
	var directory := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not profile.get_file().begins_with("story-test-") or not directory.begins_with(profile + "/") or FileAccess.file_exists(SAVE):
		quit(2)
		return
	_save = root.get_node("SaveManager")
	_quests = root.get_node("QuestManager")
	await _menu()
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind_game()
	var places := {"neighborhood": Vector2(320,304), "cho": Vector2(1561,255)}
	for region: String in ["truong_hoc","cong_vien","trung_tam","ben_xe","canh_dong","ngoai_o","bo_song"]:
		places[region] = _area._map_data.landmarks["area/" + region].position
	var rooms: Node = _area._interiors
	_last_us = Time.get_ticks_usec()
	var start := _last_us
	if not process_frame.is_connected(_sample):
		process_frame.connect(_sample)
	var cycle := 0
	var short_run := OS.get_cmdline_user_args().has("--five-cycles")
	while Time.get_ticks_usec() - start < 900000000 and not _failures:
		for region: String in places:
			_phase = region
			var rain := 0.9 if cycle % 2 else 0.0
			_game.world_clock.restore_minutes([480,1080,1290][cycle % 3])
			_area._street_weather.restore_save_data({"rain":rain,"wind": 24, "wind_goal": 24, "wind_wait": 12,"rain_goal":rain,"wetness":rain,"minutes_until_change":200}, _game.world_clock.get_minutes())
			await _go(places[region])
			await _wait(1.5)
		for room: String in ["player_house","co_hoa_shop"]:
			_phase = room
			await _go(Vector2(112,534) if room == "player_house" else Vector2(432,176))
			await rooms._transition(room)
			_check(rooms.is_inside(), room)
			await _wait(1.0)
			await rooms._transition("")
			_check(not rooms.is_inside(), "exit")
		if cycle % 4 == 0:
			_phase = "film"
			await _party(cycle == 0)
		cycle += 1
		print("cycle ", cycle, " failures ", _failures)
		if short_run and cycle == 5:
			break
	if short_run:
		_check(cycle == 5, "Five complete cycles including party replay")
	process_frame.disconnect(_sample)
	_next = 0
	_sample()
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("World soak failures: ", _failures)
	quit(int(_failures > 0))


func _party(first: bool) -> void:
	if first:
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
		_prepare_party(6)
	await _point("festival")
	if first:
		await _launch_party()
	else:
		_press("Xem lại Đêm Rằm")
		_check(_story.film != null, "Replay")
		while _story.film != null:
			if _story.film.stage == 5 and _story.film.photo.scene.countdown < 0:
				await _key(KEY_SPACE)
			await process_frame
	_check(not _game.interaction_manager.is_gameplay_input_locked(), "Controls restored")
