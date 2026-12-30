extends SceneTree

## Compare the same menu in both states. Run alone with --max-fps 60.
const FRAMES := 300


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var folder := OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var profile := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not folder.get_file().begins_with("block-test-") or not profile.begins_with(folder + "/"):
		quit(2)
		return
	if DisplayServer.get_name() == "headless" or FileAccess.file_exists("user://settings.cfg"):
		quit(2)
		return
	root.size = Vector2i(640, 360)
	change_scene_to_file("res://MainMenu.tscn")
	await scene_changed
	print("Renderer ", RenderingServer.get_video_adapter_name(), " pads ", Input.get_connected_joypads().size())
	var failures := 0
	for enabled: bool in [false, true, true, false, false, true]:
		current_scene.motion_toggle.button_pressed = enabled
		if current_scene.petals.visible != enabled:
			failures += 1
		await create_timer(1.0).timeout
		await _measure(enabled)
	unload_current_scene()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Menu benchmark failures: ", failures)
	quit(int(failures > 0))


func _measure(enabled: bool) -> void:
	var samples: Array[int] = []
	var calls := 0
	await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var last := start
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(now - last)
		last = now
		calls = maxi(calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	samples.sort()
	print("Menu motion=%s %d frames %.2f FPS p95 %.2f ms max calls %d" % [
		enabled, FRAMES, FRAMES * 1e6 / (last - start), samples[ceili(FRAMES * 0.95) - 1] / 1000.0, calls])
