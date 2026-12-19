extends Control

signal waypoint_selected(success: bool)

const MAP_DATA = preload("res://scripts/world_map_data.gd")
const SYMBOLS = preload("res://scripts/ui/map_symbols.gd")
const PADDING: float = 18.0
const ZOOM_STEP: float = 1.3
const INK := Color("#142427")
const PAPER := Color("#eddec0")
const WAYPOINT := SYMBOLS.WAYPOINT

var _data: MAP_DATA
var _area: Node
var _center: Vector2
var _zoom: float = 1.0
var _press: Vector2
var _is_pressed: bool = false
var _is_dragging: bool = false
var _captions: Array[Rect2] = []
var _waypoint_candidate: Vector2 = Vector2.INF


func configure(data: MAP_DATA, area: Node) -> void:
	_data = data
	_area = area
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fit_world()
	resized.connect(_clamp_view)


func fit_world() -> void:
	_center = _data.bounds.get_center()
	_zoom = 1.0
	queue_redraw()


func focus_on(position: Vector2, zoom: float) -> void:
	_center = position
	_zoom = zoom
	_clamp_view()


func zoom_at(factor: float, point: Vector2) -> void:
	var anchor: Vector2 = map_to_world(point)
	_zoom = clampf(_zoom * factor, 1.0, 6.0)
	_center = anchor - (point - size * 0.5) / _scale()
	_clamp_view()


func reset_drag() -> void:
	_is_dragging = false
	_is_pressed = false
	mouse_default_cursor_shape = Control.CURSOR_CROSS


func begin_waypoint_selection() -> void:
	_waypoint_candidate = _center
	focus_on(_center, maxf(1.8, _zoom))
	focus_mode = Control.FOCUS_ALL
	grab_focus()


func end_waypoint_selection() -> void:
	_waypoint_candidate = Vector2.INF
	focus_mode = Control.FOCUS_NONE
	queue_redraw()


func map_to_world(point: Vector2) -> Vector2:
	return _center + (point - size * 0.5) / _scale()


func world_to_map(point: Vector2) -> Vector2:
	return size * 0.5 + (point - _center) * _scale()


func _scale() -> float:
	var space: Vector2 = (size - Vector2.ONE * PADDING * 2.0).max(Vector2.ONE)
	return minf(space.x / _data.bounds.size.x, space.y / _data.bounds.size.y) * _zoom


func _clamp_view() -> void:
	var space: Vector2 = (size - Vector2.ONE * PADDING * 2.0).max(Vector2.ONE)
	var inset: Vector2 = (space / (_scale() * 2.0)).min(_data.bounds.size * 0.5)
	_center = _center.clamp(_data.bounds.position + inset, _data.bounds.end - inset)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _waypoint_candidate.is_finite() and _move_waypoint_selection(event):
		accept_event()
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var factor: float = ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP
					zoom_at(factor, event.position)
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					_data.clear_waypoint()
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press = event.position
					_is_pressed = true
				else:
					if _is_pressed and not _is_dragging and Rect2(Vector2.ZERO, size).has_point(event.position):
						_data.set_waypoint(map_to_world(event.position))
					reset_drag()
		accept_event()
	elif event is InputEventMouseMotion and _is_pressed:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			reset_drag()
			return
		if _is_dragging:
			_center -= event.relative / _scale()
		elif _press.distance_squared_to(event.position) > 16.0:
			_is_dragging = true
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			_center -= (event.position - _press) / _scale()
		_clamp_view()
		accept_event()


func _move_waypoint_selection(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept"):
		waypoint_selected.emit(_data.set_waypoint(_waypoint_candidate))
		return true
	var direction := Vector2(
		float(event.is_action_pressed("ui_right", true)) - float(event.is_action_pressed("ui_left", true)),
		float(event.is_action_pressed("ui_down", true)) - float(event.is_action_pressed("ui_up", true))
	)
	if direction == Vector2.ZERO:
		return false
	_waypoint_candidate = (_waypoint_candidate + direction * 7.0 / _scale()).clamp(
		_data.bounds.position, _data.bounds.end - Vector2.ONE
	)
	focus_on(_waypoint_candidate, _zoom)
	return true


func _draw() -> void:
	if _data == null:
		return
	_captions.clear()
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	_draw_grid()
	var map_rect := Rect2(world_to_map(_data.bounds.position), _data.bounds.size * _scale())
	draw_texture_rect(_data.texture, map_rect, false)
	draw_rect(map_rect, Color("#829286"), false, 1.0)
	for id: String in _data.regions:
		_draw_region(id, _data.regions[id])
	for position: Vector2 in _data.junctions:
		SYMBOLS.marker(self, world_to_map(position).round(), "crossing")
	for id: String in _data.landmarks:
		var place: Dictionary = _data.landmarks[id]
		var discovered: bool = _data.is_discovered(place["region"])
		var point: Vector2 = world_to_map(place["position"]).round()
		if not Rect2(Vector2.ZERO, size).grow(5).has_point(point):
			continue
		var kind: String = MAP_DATA.landmark_kind(id)
		SYMBOLS.marker(self, point, kind, not discovered)
		if discovered and (_zoom >= 1.65 or kind == "door"):
			_draw_text(place["name"], point + Vector2(8, 4),
				SYMBOLS.DOOR if kind == "door" else SYMBOLS.SITE, 10)
	_draw_quest_markers()
	if _data.waypoint.is_finite():
		SYMBOLS.marker(self, world_to_map(_data.waypoint).round(), "waypoint")
	_draw_player()
	if _waypoint_candidate.is_finite():
		var cursor: Vector2 = world_to_map(_waypoint_candidate).round()
		draw_rect(Rect2(cursor - Vector2(6, 6), Vector2(13, 13)), INK, false, 3.0)
		draw_rect(Rect2(cursor - Vector2(6, 6), Vector2(13, 13)), WAYPOINT, false, 1.0)


func _draw_grid() -> void:
	var grid := Color("#294042")
	for x in range(12, int(size.x), 24):
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid)
	for y in range(12, int(size.y), 24):
		draw_line(Vector2(0, y), Vector2(size.x, y), grid)


func _draw_region(id: String, region: Dictionary) -> void:
	var world_rect: Rect2 = region["bounds"]
	var rect := Rect2(world_to_map(world_rect.position), world_rect.size * _scale())
	var known: bool = _data.is_discovered(id)
	if not known:
		draw_rect(rect, Color("#24393ab2"))
	draw_rect(rect, Color("#aeb298") if known else Color("#62736c"), false, 1.0)
	var font: Font = ThemeDB.fallback_font
	var title: String = region["name"]
	var font_size := 11
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_draw_text(title, Vector2(rect.get_center().x - width / 2.0, rect.position.y + 13.0),
		PAPER if known else Color("#c4c7a9"), font_size)


func _draw_quest_markers() -> void:
	for marker: Dictionary in _data.quest_markers():
		SYMBOLS.marker(self, world_to_map(marker["position"]).round(), "quest")


func _draw_player() -> void:
	var point: Vector2 = world_to_map(_area.player_map_position()).round()
	if _area.is_player_indoors():
		draw_circle(point, 5.5, INK)
		draw_circle(point, 3.5, SYMBOLS.PLAYER)
		return
	SYMBOLS.bearing(self, point, _area.player_map_direction(), SYMBOLS.PLAYER, 9.0)


func _draw_text(value: String, point: Vector2, tint: Color, font_size: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var baseline: Vector2 = point.round()
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Rect2(baseline - Vector2(1, font_size), Vector2(width + 2, font_size + 3))
	if not Rect2(Vector2.ONE, size - Vector2(2, 2)).encloses(box):
		return
	for caption: Rect2 in _captions:
		if caption.intersects(box):
			return
	_captions.append(box)
	draw_string_outline(font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, INK)
	draw_string(font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
