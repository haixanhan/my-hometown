extends "res://tests/pho_smoke.gd"

# Use a disposable story-test- profile, 640x360, same as intro_capture.
func _test() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_game.get_node("UI").hide()
	_game.world_clock.set_process(false)
	_game.world_clock.restore_minutes(660)
	var cam: Camera2D = _game.get_node("Player/Camera2D")
	var weather: Node = _area._street_weather
	var views := {
		"town": Vector2(320,304),
		"school": Vector2(-485,288),
		"market": Vector2(1792,200),
		"station": Vector2(2440,1424),
		"village": Vector2(420,-365),
		"bridge": Vector2(760,-440),
		"farm": Vector2(-440,-350),
		"lane": Vector2(32,-366),
		"river": Vector2(1920,-416),
		"rain": Vector2(416,-366),
		"dusk": Vector2(678,-75),
	}
	for id: String in views:
		var center: Vector2 = views[id]
		var zone: String = _area.region_at_world_position(center)
		var at: Vector2 = _area.nearest_walkable_position(_game.player,center,zone)
		cam.offset = Vector2.ZERO
		_check(await _area.teleport_player(at),id)
		cam.offset = center-_game.player.global_position
		cam.force_update_scroll()
		weather._rain_goal = 0.85 if id=="rain" else 0.0
		weather._rain = weather._rain_goal
		if id=="dusk":
			_game.world_clock.restore_minutes(1080)
		await _wait(0.75)
		await _shot(id)
