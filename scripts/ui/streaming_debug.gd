extends PanelContainer

var _streamer: Node
var _area: Node
var _player: Node2D
var _clock: Node
var _weather: Node
var _label: Label
var _refresh_in: float = 0.0


func configure(streamer: Node, area: Node, player: Node2D, clock: Node, weather: Node) -> void:
	_streamer = streamer
	_area = area
	_player = player
	_clock = clock
	_weather = weather
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(367, 84)
	z_index = 80
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 10)
	add_child(_label)
	hide()
	set_process(false)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible
		_refresh_in = 0.0
		set_process(visible)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_refresh_in -= delta
	if _refresh_in > 0.0:
		return
	_refresh_in = 0.2
	var stats: Dictionary = _streamer.status_counts()
	var entities: Dictionary = _area.entity_status()
	var npcs: Dictionary = entities["npcs"]
	var street: Dictionary = entities["street"]
	var atmosphere: Dictionary = entities["atmosphere"]
	var minutes: int = _clock.call("get_minutes")
	var frame_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physics_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var memory_mib: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var rain: float = _weather.get("_rain")
	_label.text = (
		"%d FPS · %.2f ms · physics %.2f ms\n"
		+ "Vị trí %s · %s\n"
		+ "Chunk %s · %s\n"
		+ "Đang dùng %d · Chờ %d · Lỗi %d\n"
		+ "Nạp %d (%.1f ms) · Gỡ %d (%.1f ms)\n"
		+ "NPC %d gần / %d đệm / %d xa · Lỗi %d\n"
		+ "Xe gần %d · Tổng %d · Mức sinh %d · Thú và chim %d\n"
		+ "Khách qua đường %d · Đèn %d · Lớp âm %d\n"
		+ "Đi bộ %d · Sinh vật %d · Lời thoại %d\n"
		+ "Bộ nhớ %.1f MiB · Lượt vẽ %d\n"
		+ "Node %d · Mưa %.0f%% · %02d:%02d"
	) % [
		Engine.get_frames_per_second(), frame_ms, physics_ms, str(_player.global_position.round()),
		_area.get_current_area_id(), str(_streamer.player_chunk()), stats["job"],
		stats["active"], stats["queued"], stats["failed"], _streamer.loaded_total,
		_streamer.last_load_ms, _streamer.unloaded_total, _streamer.last_unload_ms,
		npcs["near"], npcs["medium"], npcs["far"], npcs["failed"],
		street["near_vehicles"], street["vehicles"], street["traffic_limit"], street["near_animals"],
		street["near_visitors"], atmosphere["lights"], entities["sound_layers"],
		street.walkers, street.wildlife, street.talk,
		memory_mib, draw_calls, get_tree().get_node_count(), rain * 100.0,
		floori(minutes / 60.0), minutes % 60,
	]
