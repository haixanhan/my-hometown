extends SceneTree

const MENU := "res://MainMenu.tscn"
const MARKET_VIEW := Vector2(480, 289)
const FOOD_VIEW := Vector2(676, 690)
const RIVER_VIEW := Vector2(1112, 493)
const PORCH := Vector2(1390, 513)
const HOUSE := Vector2(112, 534)

var _failures := 0
var _step := "starting a new game"
var _game: Node2D
var _area: Node
var _clock: Node
var _street: Node2D
var _details: Node2D
var _weather: Node2D
var _audio: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sandbox: String = OS.get_environment("MYHOMETOWN_ATMOSPHERE_TEST_ROOT").replace("\\", "/").trim_suffix("/")
	var directory: String = ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not sandbox.contains("atmosphere-test-") or not directory.begins_with(sandbox + "/"):
		push_error("Atmosphere smoke requires an isolated user-data directory.")
		quit(2)
		return
	var watchdog: SceneTreeTimer = create_timer(120.0)
	watchdog.timeout.connect(_on_timeout)
	_audio = root.get_node("AudioManager")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.new_game_button.pressed.emit()
	await scene_changed
	await _bind()
	_step = "visiting the market"
	await _market_morning()
	_step = "checking the bus station lamps and signs"
	await _station_lights()
	_step = "checking evening and rain"
	await _evening_and_rain()
	_step = "entering the player house"
	await _indoors_and_continue()
	_step = "checking street additions"
	await _town_details()
	_step = "returning to the main menu"
	change_scene_to_file(MENU)
	await scene_changed
	_check(_audio.outdoor_sound_layers() == 0, "returning to the menu stops outdoor sound")
	watchdog.timeout.disconnect(_on_timeout)
	root.get_node("AudioManager/MusicPlayer").stop()
	var audio_drain_until: int = Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < audio_drain_until:
		await process_frame
	print("Atmosphere smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _bind() -> void:
	await _wait(0.4)
	_game = current_scene as Node2D
	_area = _game.area_manager
	_clock = _game.world_clock
	_street = _area.get("_street_life")
	_details = _area.get("_street_details")
	_weather = _area.get("_street_weather")


func _market_morning() -> void:
	_clock.restore_minutes(435)
	_set_weather(0.0)
	await _go("cho", MARKET_VIEW)
	await _wait(2.0)
	_check(_details.effect_counts()["lights"] == 0, "market lights fade out on a clear morning")
	_check(_street.status_counts()["near_visitors"] == 3, "three morning visitors render near the stalls")
	_check(_level("Market") > 0.68 and _level("Riverside") < 0.01, "morning sound favors the market")
	_check(_audio.get_node("MarketAmbiencePlayer").stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"the outdoor audio stream loops")
	var visitors: Array = _street.get("_visitors")
	_check(visitors.size() == 4, "all four scheduled visitors configured")
	for visitor: RefCounted in visitors:
		var route: Curve2D = visitor.route
		await _go("cho", route.get_point_position(0) - _area.region_origin("cho"))
		for point: Vector2 in route.get_baked_points():
			if not _area._npc_route_point_is_walkable(point):
				_check(false, "visitor path encounters a prop at %s" % (point - _area.region_origin("cho")))
				break
	await _go("cho", MARKET_VIEW)
	var previous: float = visitors[0].offset
	var distance := 0.0
	for sample in 5:
		await _wait(1.0)
		var current: float = visitors[0].offset
		distance += absf(current - previous)
		previous = current
	_check(distance > 12.0, "a morning visitor advances along the aisle")
	_set_weather(0.87)
	await _wait(0.9)
	_check(_street.status_counts()["near_visitors"] == 0, "downpour sends visitors under cover")
	_check(_level("Rain") > 0.43, "rain fades in over the regional ambience")


func _station_lights() -> void:
	var electric: Node2D = _details.get_node("ElectricLighting")
	_set_weather(0.0)
	_clock.restore_minutes(720)
	await _go("ben_xe", Vector2(976, 432))
	var post: Vector2 = _area.region_origin("ben_xe") + Vector2(815, 455)
	var board: Vector2 = _area.region_origin("ben_xe") + Vector2(896, 401)
	_check(_details.effect_counts()["lights"] == 0 and electric.get("_night") == 0.0,
		"powered signs and lamps are off in clear daylight")
	_clock.restore_minutes(1080)
	await _wait(0.25)
	var dusk: float = _details.reflected_light(post).a
	_clock.restore_minutes(1230)
	await _wait(0.25)
	var night: float = _details.reflected_light(post).a
	var reflection: Color = _details.reflected_light(board)
	_check(dusk > 0.1 and night > dusk and night > 0.4, "the station post casts down onto paving at dusk and night")
	_check(reflection.a > 0.25 and reflection.g > reflection.r, "jade station lightbox illuminates the shelter")
	_check(_details.effect_counts()["lights"] <= 9, "street additions respect the light pool")
	_clock.restore_minutes(420)
	await _wait(0.25)
	_check(_details.reflected_light(post).a == 0.0 and electric.get("_power") == 0.0, "dawn clears the night lighting")


func _evening_and_rain() -> void:
	_clock.restore_minutes(1170)
	_set_weather(0.0)
	await _go("cho", FOOD_VIEW)
	await _wait(0.65)
	var effect: Dictionary = _details.effect_counts()
	_check(effect["lights"] > 0 and effect["lights"] <= 9, "evening lights have a bounded visible pool")
	_check(effect["steam"] > 0 and effect["drips"] == 0, "evening food stalls emit steam in dry weather")
	_check(effect["smoke"] > 0, "cooking smoke rises above the evening stalls")
	_check(_street.status_counts()["near_visitors"] == 1, "evening visitor appears at the food stalls")
	await _go("neighborhood", PORCH)
	_step = "continuing the rainy save"
	_set_weather(0.88)
	await _wait(0.7)
	_check(_details.effect_counts()["drips"] > 0, "runoff appears on the phở awning in rain")
	_check(_details.reflected_light(Vector2(1409, 481)).a > 0.18, "light reaches the rain puddle outside phở")
	_check(_weather.visible_reflections() > 0, "puddles draw a warm reflection")
	_check(_game.get_node("WorldLighting").color.b > _game.get_node("WorldLighting").color.r,
		"night terrain uses cooler sky lighting")
	_set_weather(0.0)
	await _wait(0.35)
	_check(_weather.visible_reflections() == 0, "dry paving clears puddle reflections")
	var before: float = _level("Evening")
	await _go("bo_song", RIVER_VIEW)
	_check(_level("Riverside") < 0.86 and before > 0.10, "leaving the street starts a gradual audio blend")
	await _wait(1.8)
	_check(_level("Riverside") > 0.75 and _level("Evening") > 0.65, "at night the riverside has water and insects")


func _indoors_and_continue() -> void:
	await _go("neighborhood", HOUSE)
	_set_weather(0.83)
	await _wait(1.5)
	var outside_rain: float = _level("Rain")
	await _press_e()
	await _wait(1.7)
	_check(_area.is_player_indoors(), "E opens the player house")
	_check(not _weather.visible and not _weather.get("_puddle_canvas").visible and not _details.visible,
		"indoor view hides exterior lights, rain and puddles")
	_check(_level("Rain") > 0.03 and _level("Rain") < outside_rain * 0.27, "rain is muffled indoors")
	if _area.is_player_indoors():
		var indoor: Color = _game.get_node("WorldLighting").color
		_clock.restore_minutes(0)
		_clock.set_weather_cloud_cover(1.0)
		_check(indoor.g > 0.94 and indoor.is_equal_approx(_game.get_node("WorldLighting").color),
			"the entire indoor canvas stays lit at midnight in heavy rain")
		_clock.restore_minutes(1174)
		_set_weather(0.83)
		Input.action_press("ui_down")
		await _wait(0.55)
		Input.action_release("ui_down")
		await _press_e()
		await _wait(1.7)
		_check(not _area.is_player_indoors() and _weather.visible and _level("Rain") > outside_rain * 0.70,
			"outside weather and volume return through the door")
	await _go("neighborhood", PORCH)
	var save: Node = root.get_node("SaveManager")
	_check(save.save_game(), "save at the rainy evening stall")
	unload_current_scene()
	_check(save.reload_save(), "load the ordinary v3 save")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.continue_button.pressed.emit()
	await scene_changed
	_step = "checking the restored atmosphere"
	await _bind()
	await _wait(1.2)
	_check(_weather.rain_intensity() > 0.78 and _clock.get_minutes() >= 1170, "Continue restores rain and time")
	_check(_details.effect_counts()["lights"] > 0 and _level("Rain") > 0.62, "the atmosphere follows restored world state")


func _town_details() -> void:
	var items: Script = load("res://scripts/item_database.gd")
	for id: String in ["banh_mi", "goi_banh_mi", "nuoc_mam", "tra_da", "nuoc_mia"]:
		var definition: Dictionary = items.get_definition(id)
		var icon: Texture2D = load(definition["icon_path"])
		_check(icon != null and icon.get_size() == Vector2(24, 24), id + " loads its pixel-art icon by item ID")
	var notices: Node2D = _details.get("_notices")
	_check(notices.get_child_count() >= 5, "multiple walls carry advertisements")
	var concrete_notice := false
	for plaque: Node in notices.get_children():
		var words: String = plaque.get_child(0).text
		concrete_notice = concrete_notice or words.replace("\n", " ") == "KHOAN CẮT BÊ TÔNG"
	_check(concrete_notice, "there are readable concrete-cutting advertisements")

	_clock.restore_minutes(480)
	_set_weather(0.0)
	await _go("neighborhood", Vector2(320, 304))
	var seen: Dictionary = {}
	for second in 29:
		await _wait(1.0)
		for actor: RefCounted in _street.get("_actors"):
			if actor.kind == &"vehicle" and is_instance_valid(actor.sprite):
				seen[actor.mode] = true
	_check(seen.has(&"bicycle") and seen.has(&"cyclo") and seen.has(&"car"),
		"new road users reach the camera through ordinary spawning: %s" % str(seen.keys()))
	_check(_street.status_counts()["near_vendors"] >= 1, "a mobile vendor patrols near the neighborhood street")
	for actor: RefCounted in _street.get("_actors"):
		if actor.kind != &"vendor":
			continue
		var region: String = _area.region_at_world_position(actor.route[0])
		await _go(region, actor.route[0] - _area.region_origin(region))
		var clear := true
		for index in range(1, actor.route.size()):
			var start: Vector2 = actor.route[index - 1]
			var finish: Vector2 = actor.route[index]
			var samples: int = maxi(1, ceili(start.distance_to(finish) / 4.0))
			for sample in range(samples + 1):
				var point: Vector2 = start.lerp(finish, float(sample) / samples)
				if not _area._is_walkable(point, Rect2(-17, -4, 34, 12)):
					_check(false, "vendor cart has space at %s in %s" % [point - _area.region_origin(region), region])
					clear = false
					break
			if not clear:
				break

	await _go("cong_vien", Vector2(494, 400))
	_clock.restore_minutes(1250)
	await _wait(4.0)
	var flock: Node2D = _details.get("_fireflies")
	_check(flock.active_count() > 0 and flock.active_count() <= 20, "fireflies spawn in the park at night within the effect budget")
	var before: Array = []
	for fly: RefCounted in flock.get("_flies"):
		before.append(fly.position)
	await _wait(0.8)
	var after: Array = []
	for fly: RefCounted in flock.get("_flies"):
		after.append(fly.position)
	_check(not before.is_empty() and not after.is_empty() and before != after, "fireflies move on independent paths")
	_set_weather(0.90)
	await _wait(1.6)
	_check(flock.active_count() == 0, "fireflies fade out in heavy rain")
	_clock.restore_minutes(660)
	_set_weather(0.0)
	await _wait(1.5)
	_check(flock.active_count() == 0, "fireflies stay absent in daylight")


func _go(region: String, local: Vector2) -> void:
	_check(await _area.teleport_player(_area.region_origin(region) + local), "reachable %s location %s" % [region, local])
	await _wait(0.18)


func _set_weather(rain: float) -> void:
	_weather.restore_save_data({
		"rain": rain, "rain_goal": rain, "wetness": rain,
		"wind": 24.0, "wind_goal": 24.0, "wind_wait": 12.0, "minutes_until_change": 200,
	}, _clock.get_minutes())


func _level(layer: String) -> float:
	var player: AudioStreamPlayer = _audio.get_node(layer + "AmbiencePlayer")
	return player.volume_linear if player.playing else 0.0


func _press_e() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.keycode = KEY_E
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.1)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout
	await physics_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		push_error("Atmosphere: " + label)


func _on_timeout() -> void:
	push_error("Atmosphere smoke timed out while " + _step + ".")
	quit(2)
