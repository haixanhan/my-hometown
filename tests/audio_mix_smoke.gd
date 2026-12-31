extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _run() -> void:
	var folder := OS.get_environment("APPDATA").replace("\\", "/")
	if not folder.get_file().begins_with("sound-test-") or not ProjectSettings.globalize_path("user://").replace("\\", "/").begins_with(folder + "/"):
		quit(2)
		return
	var audio := root.get_node("AudioManager")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 6.0
	var index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, capture)
	for bus: String in ["Rain", "Riverside", "Voice"]:
		var id := AudioServer.get_bus_index(bus)
		check(id >= 0 and AudioServer.get_bus_send(id) == &"SFX", bus)
	audio.enter_gameplay()
	for row: Array in [["neighborhood",480,0.0,false],["cho",480,0.0,false],["cho",480,1.0,false],["bo_song",1220,0.0,false],["neighborhood",480,0.0,true]]:
		audio.set_indoors(row[3])
		audio.update_outdoor_sound(row[0],row[1],row[2])
		await create_timer(1.7).timeout
		capture.clear_buffer()
		await create_timer(4.0).timeout
		var frames := capture.get_buffer(capture.get_frames_available())
		var power := 0.0
		var peak := 0.0
		for v: Vector2 in frames:
			power += v.length_squared() / 2
			peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
		print("Mix ", row, " peak %.1f RMS %.1f" % [linear_to_db(peak), linear_to_db(sqrt(power / maxi(1,frames.size())))])
		check(peak > 0 and peak < 1.0 and frames.size() > AudioServer.get_mix_rate() * 2, "Master signal")
		if row[0] == "bo_song":
			check(audio._music_player.volume_linear < 0.01, "Music rest")
		if row[3]:
			check(peak > db_to_linear(-40), "Indoor ambience too faint")
	audio.update_footsteps(0.4,true)
	var walk: float = audio._footstep_timer
	audio.update_footsteps(0.4,true,true)
	check(audio._footstep_timer < walk, "Sprint cadence")
	audio.exit_gameplay()
	check(is_equal_approx(audio._music_player.volume_linear,1.0), "Menu music restored")
	AudioServer.remove_bus_effect(0,index)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Mix failures: ", failures)
	quit(int(failures > 0))
