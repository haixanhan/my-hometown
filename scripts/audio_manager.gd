extends Node

const SETTINGS_PATH: String = "user://settings.cfg"
const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
const DEFAULT_MUSIC_VOLUME: float = 0.8
const DEFAULT_SFX_VOLUME: float = 1.0
const MUSIC_PATH: String = \
	"res://assets/audio/music/neighborhood_theme.ogg"
const AMBIENCE_PATH: String = \
	"res://assets/audio/sfx/vietnam_street_ambience.ogg"
const OUTDOOR_LOOPS := {
	&"Rain": "res://assets/audio/sfx/outdoor_rain.wav",
	&"Market": "res://assets/audio/sfx/outdoor_market.wav",
	&"Evening": "res://assets/audio/sfx/outdoor_evening.wav",
	&"Riverside": "res://assets/audio/sfx/outdoor_river.wav",
}
const AMBIENCE_FADE_SECONDS := 1.4
const FOOTSTEP_PATH: String = "res://assets/audio/sfx/footstep.ogg"
const PURCHASE_PATH: String = "res://assets/audio/sfx/purchase.ogg"
const FOOTSTEP_INTERVAL: float = 0.36

signal marker_mode_changed(mode: int)

enum MarkerMode { ALL, QUEST, NEARBY, OFF }
var density := 2
var chatter := true
const READING_SPEEDS: Array[float] = [24.0, 45.0, 80.0, 0.0]
var large_text := false
var menu_motion := false
var reading_speed := 1

var _music_volume: float = DEFAULT_MUSIC_VOLUME
var _sfx_volume: float = DEFAULT_SFX_VOLUME
var _settings: ConfigFile = ConfigFile.new()
var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _ambience_players: Dictionary[StringName, AudioStreamPlayer] = {}
var _ambience_targets: Dictionary[StringName, float] = {}
var _ambience_levels: Dictionary[StringName, float] = {}
var _ambience_indoors := false
var _footstep_player: AudioStreamPlayer
var _purchase_player: AudioStreamPlayer
var _footstep_timer: float = 0.0
var _step_index := 0
var _music_elapsed := 0.0


func _ready() -> void:
	_load_settings()
	var sync: Variant = _settings.get_value("display", "vsync", "default")
	if sync is bool and not OS.get_cmdline_args().has("--disable-vsync"):
		_apply_vsync(sync)
	_load_reading_options()
	menu_motion = _settings.get_value("ui", "menu_motion", false) == true
	var level: Variant = _settings.get_value("environment","density",2)
	density = level if level is int and level in [0,1,2] else 2
	chatter = _settings.get_value("environment","chatter",true) != false
	_apply_bus_volume(MUSIC_BUS, _music_volume)
	_apply_bus_volume(SFX_BUS, _sfx_volume)

	_music_player = _create_player("MusicPlayer", MUSIC_BUS)
	_ambience_player = _create_player("StreetAmbiencePlayer", SFX_BUS)
	_footstep_player = _create_player("FootstepPlayer", SFX_BUS)
	_purchase_player = _create_player("PurchasePlayer", SFX_BUS)

	_music_player.stream = _load_optional_stream(MUSIC_PATH)
	_set_stream_looping(_music_player.stream)
	if _music_player.stream != null:
		_music_player.play()

	_ambience_player.stream = _load_optional_stream(AMBIENCE_PATH)
	_set_stream_looping(_ambience_player.stream)
	_ambience_players[&"Street"] = _ambience_player
	for layer: StringName in OUTDOOR_LOOPS:
		var player := _create_player(String(layer) + "AmbiencePlayer", SFX_BUS)
		if layer in [&"Rain", &"Riverside"] and AudioServer.get_bus_index(layer) >= 0:
			player.bus = layer
		player.stream = _load_optional_stream(OUTDOOR_LOOPS[layer])
		_set_stream_looping(player.stream)
		_ambience_players[layer] = player
	for layer: StringName in _ambience_players:
		_ambience_levels[layer] = 0.0
		_ambience_targets[layer] = 0.0
	set_process(false)
	_footstep_player.stream = _load_optional_stream(FOOTSTEP_PATH)
	_purchase_player.stream = _load_optional_stream(PURCHASE_PATH)
	_purchase_player.volume_db = -5.0


func _load_reading_options() -> void:
	var size_option: Variant = _settings.get_value("ui", "large_text", false)
	var speed_option: Variant = _settings.get_value("ui", "reading_speed", 1)
	large_text = size_option is bool and size_option
	reading_speed = speed_option if speed_option is int and speed_option >= 0 and speed_option < READING_SPEEDS.size() else 1


func _apply_vsync(enabled: bool) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)


func set_vsync(enabled: bool) -> void:
	_apply_vsync(enabled)
	_settings.set_value("display", "vsync", enabled)
	_save_settings()


func set_menu_motion(enabled: bool) -> void:
	menu_motion = enabled
	_settings.set_value("ui", "menu_motion", enabled)
	_save_settings()


func set_reading_options(large: bool, speed: int) -> void:
	if speed < 0 or speed >= READING_SPEEDS.size():
		return
	large_text = large
	reading_speed = speed
	_settings.set_value("ui", "large_text", large_text)
	_settings.set_value("ui", "reading_speed", reading_speed)
	_save_settings()


func set_environment_option(choice: int, option: int) -> void:
	if option == 0:
		density = clampi(choice,0,2)
	else:
		chatter = choice != 0
	_settings.set_value("environment","density",density)
	_settings.set_value("environment","chatter",chatter)
	_save_settings()


func marker_mode() -> int:
	var value: Variant = _settings.get_value("ui", "interaction_markers", MarkerMode.ALL)
	return value if value is int and value in MarkerMode.values() else MarkerMode.ALL


func set_marker_mode(mode: int) -> void:
	if mode in MarkerMode.values():
		_settings.set_value("ui", "interaction_markers", mode)
		_save_settings()
		marker_mode_changed.emit(mode)


func get_music_volume() -> float:
	return _music_volume


func get_sfx_volume() -> float:
	return _sfx_volume


func set_music_volume(volume: float) -> void:
	_music_volume = clampf(volume, 0.0, 1.0)
	_apply_bus_volume(MUSIC_BUS, _music_volume)
	_save_settings()


func set_sfx_volume(volume: float) -> void:
	_sfx_volume = clampf(volume, 0.0, 1.0)
	_apply_bus_volume(SFX_BUS, _sfx_volume)
	_save_settings()


func pause_menu_music(paused: bool) -> void:
	_music_player.stream_paused = paused


func stop_menu_music() -> void:
	_music_player.stop()


func enter_gameplay() -> void:
	_music_elapsed = 0.0
	set_process(true)


func exit_gameplay() -> void:
	set_process(false)
	_music_player.volume_db = 0.0
	_footstep_player.stop()
	for layer: StringName in _ambience_players:
		_ambience_players[layer].stop()
		_ambience_levels[layer] = 0.0
		_ambience_targets[layer] = 0.0
	_footstep_timer = 0.0
	_ambience_indoors = false


func set_indoors(value: bool) -> void:
	_ambience_indoors = value


func update_outdoor_sound(region: String, minute: int, rain: float) -> void:
	if region.is_empty():
		return
	var night: float = maxf(1.0 - smoothstep(300.0, 400.0, minute), smoothstep(1050.0, 1170.0, minute))
	var morning: float = smoothstep(310.0, 380.0, minute) * (1.0 - smoothstep(600.0, 710.0, minute))
	var supper: float = smoothstep(1000.0, 1050.0, minute) * (1.0 - smoothstep(1270.0, 1340.0, minute))
	var quiet_area: bool = region in ["bo_song", "canh_dong", "ngoai_o", "cong_vien"]
	var crowd: float = 0.0
	if region == "cho":
		crowd = maxf(morning * 0.82, supper * 0.49)
	elif region in ["trung_tam", "neighborhood"]:
		crowd = supper * 0.25
	_ambience_targets[&"Street"] = (0.27 if quiet_area else 0.70) * lerpf(1.0, 0.42, maxf(rain, night))
	_ambience_targets[&"Market"] = crowd * lerpf(1.0, 0.41, rain)
	_ambience_targets[&"Evening"] = night * (0.91 if quiet_area else 0.63) * (1.0 - rain)
	_ambience_targets[&"Riverside"] = (0.86 if region == "bo_song" else 0.0) * lerpf(1.0, 0.50, rain)
	_ambience_targets[&"Rain"] = smoothstep(0.05, 0.98, rain) * 0.91


func outdoor_sound_layers() -> int:
	var count := 0
	for player: AudioStreamPlayer in _ambience_players.values():
		count += int(player.playing)
	return count


func _process(delta: float) -> void:
	# Leave room for the neighbourhood between phrases of the short theme.
	_music_elapsed += delta
	var phase := fmod(_music_elapsed, 91.0)
	var presence := 1.0 - smoothstep(12.0, 17.0, phase) + smoothstep(87.0, 91.0, phase)
	var music_gain := lerpf(0.075, 0.24, presence) if _ambience_indoors else 0.40 * presence
	_music_player.volume_linear = move_toward(_music_player.volume_linear, music_gain, delta * 0.45)
	for layer: StringName in _ambience_players:
		var player: AudioStreamPlayer = _ambience_players[layer]
		if player.stream == null:
			continue
		var indoors_gain: float = (0.19 if layer == &"Rain" else 0.08) if _ambience_indoors else 1.0
		if _ambience_indoors and layer == &"Street":
			indoors_gain = 0.22
		var target: float = _ambience_targets[layer] * indoors_gain
		var level: float = move_toward(_ambience_levels[layer], target, delta / AMBIENCE_FADE_SECONDS)
		_ambience_levels[layer] = level
		if level > 0.002:
			player.volume_linear = level
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()


func update_footsteps(delta: float, is_moving: bool, sprinting := false) -> void:
	if _footstep_player.stream == null:
		return
	if not is_moving:
		_footstep_timer = 0.0
		return

	_footstep_timer -= delta
	if _footstep_timer > 0.0:
		return

	_step_index = (_step_index + 1) % 6
	_footstep_player.pitch_scale = [0.97, 1.04, 0.94, 1.02, 0.99, 1.06][_step_index] * (1.1 if sprinting else 1.0)
	_footstep_player.volume_db = (-4.0 if sprinting else -6.0) - (_step_index % 2) * 1.4
	_footstep_player.play()
	_footstep_timer = 0.24 if sprinting else FOOTSTEP_INTERVAL


func play_purchase_sfx() -> void:
	if _purchase_player.stream != null:
		_purchase_player.play()


func _create_player(player_name: String, bus_name: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus_name
	add_child(player)
	return player


func _load_optional_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path, "AudioStream"):
		print("Optional audio file not found; skipped: ", path)
		return null

	var resource: Resource = ResourceLoader.load(path)
	if not resource is AudioStream:
		push_warning("Audio file is not a playable AudioStream: " + path)
		return null

	return resource as AudioStream


func _set_stream_looping(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		var ogg_stream: AudioStreamOggVorbis = \
			stream as AudioStreamOggVorbis
		ogg_stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return

	var load_error: Error = _settings.load(SETTINGS_PATH)
	if load_error != OK:
		push_warning(
			"Could not load audio settings: "
			+ error_string(load_error)
		)
		return

	_music_volume = _read_volume(
		"music_volume",
		DEFAULT_MUSIC_VOLUME
	)
	_sfx_volume = _read_volume(
		"sfx_volume",
		DEFAULT_SFX_VOLUME
	)


func _read_volume(setting_name: String, default_value: float) -> float:
	var value: Variant = _settings.get_value("audio", setting_name, default_value)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		push_warning("Invalid audio setting; using default: " + setting_name)
		return default_value

	var numeric_value: float = float(value)
	if not is_finite(numeric_value):
		push_warning("Invalid audio setting; using default: " + setting_name)
		return default_value

	return clampf(numeric_value, 0.0, 1.0)


func _save_settings() -> void:
	_settings.set_value("audio", "music_volume", _music_volume)
	_settings.set_value("audio", "sfx_volume", _sfx_volume)
	var save_error: Error = _settings.save(SETTINGS_PATH)
	if save_error != OK:
		push_warning(
			"Could not save audio settings to "
			+ SETTINGS_PATH
			+ ": "
			+ error_string(save_error)
		)


func _apply_bus_volume(bus_name: StringName, volume: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_error("Audio bus is not configured: " + String(bus_name))
		return

	var volume_db: float = -80.0
	if volume > 0.0:
		volume_db = linear_to_db(volume)
	AudioServer.set_bus_volume_db(bus_index, volume_db)
