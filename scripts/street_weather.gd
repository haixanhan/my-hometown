extends Node2D

const WIND_ROWS: Array[int] = [6, 7, 8]
const RAIN_LIMIT: int = 95
const LEAF_LIMIT: int = 20
const SAVE_RANGES: Dictionary = {
	"rain": Vector2(0.0, 1.0), "rain_goal": Vector2(0.0, 1.0), "wetness": Vector2(0.0, 1.0),
	"wind": Vector2(-35.0, 43.0), "wind_goal": Vector2(-35.0, 43.0), "wind_wait": Vector2(0.0, 14.0),
	"minutes_until_change": Vector2(1.0, 300.0),
}

var _rng := RandomNumberGenerator.new()
var _clock: Node
var _street_details: Node2D
var _buildings: TileMapLayer
var _street_atlas: TileSetAtlasSource
var _shade_tree_atlas: TileSetAtlasSource
var _puddle_canvas: Node2D
var _puddle_anchors: Array[Vector2] = []
var _trees: Array[Vector2] = []
var _leaves: Array[Dictionary] = []
var _rain_seeds: Array[Vector3] = []
var _view: Rect2
var _rain: float = 0.0
var _rain_goal: float = 0.0
var _wind: float = 12.0
var _wind_goal: float = 12.0
var _wind_wait: float = 0.0
var _leaf_wait: float = 0.0
var _wind_band: int = -1
var _game_minutes_left: int = 0
var _last_minute: int = -1
var _elapsed: float = 0.0
var _rain_drift: float = 0.0
var _wetness: float = 0.0
var _drawn_reflections := 0
var shelters: Array[Rect2] = []


func sheltered(point: Vector2) -> bool:
	for roof in shelters:
		if roof.has_point(point):
			return true
	return false


func rain_intensity() -> float:
	return _rain


func wind_speed() -> float:
	return _wind


func visible_reflections() -> int:
	return _drawn_reflections


func set_outdoors(outdoors: bool) -> void:
	visible = outdoors
	_puddle_canvas.visible = outdoors
	if not outdoors:
		_leaves.clear()
		_drawn_reflections = 0


func is_heavy_rain() -> bool:
	return _rain >= 0.65


static func can_restore_save_data(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: String in SAVE_RANGES:
		var field: Variant = value.get(key)
		if not (field is float or field is int) or not is_finite(float(field)):
			return false
		var limits: Vector2 = SAVE_RANGES[key]
		if float(field) < limits.x or float(field) > limits.y:
			return false
	var minutes: float = float(value["minutes_until_change"])
	return minutes == floorf(minutes)


func get_save_data() -> Dictionary:
	return {
		"rain": _rain, "rain_goal": _rain_goal, "wetness": _wetness,
		"wind": _wind, "wind_goal": _wind_goal, "wind_wait": maxf(0.0, _wind_wait),
		"minutes_until_change": _game_minutes_left,
	}


func restore_save_data(state: Dictionary, clock_minute: int) -> void:
	_rain = float(state["rain"])
	_rain_goal = float(state["rain_goal"])
	_wetness = float(state["wetness"])
	_wind = float(state["wind"])
	_wind_goal = float(state["wind_goal"])
	_wind_wait = float(state["wind_wait"])
	_game_minutes_left = int(state["minutes_until_change"])
	_last_minute = clock_minute
	_clock.set_weather_cloud_cover(_rain)
	_puddle_canvas.queue_redraw()


func rebuild(
	layout: Dictionary, clock: Node, buildings: TileMapLayer, roads: TileMapLayer, street_details: Node2D
) -> void:
	_clock = clock
	_street_details = street_details
	_buildings = buildings
	if buildings.tile_set.has_source(3):
		_street_atlas = buildings.tile_set.get_source(3) as TileSetAtlasSource
	if buildings.tile_set.has_source(4):
		_shade_tree_atlas = buildings.tile_set.get_source(4) as TileSetAtlasSource
	if _puddle_canvas == null:
		_puddle_canvas = Node2D.new()
		_puddle_canvas.name = "RainPuddles"
		roads.add_child(_puddle_canvas)
		_puddle_canvas.draw.connect(_draw_puddles)
	_puddle_anchors.clear()
	for point: Array in layout.get("puddles", []):
		_puddle_anchors.append(Vector2(float(point[0]), float(point[1])))
	_puddle_canvas.queue_redraw()
	_trees.clear()
	_leaves.clear()
	for point: Array in layout.get("leaves", []):
		_trees.append(Vector2(float(point[0]), float(point[1])))
	if _rain_seeds.is_empty():
		for index in range(RAIN_LIMIT):
			_rain_seeds.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf()))
		_game_minutes_left = _rng.randi_range(40, 100)


func _process(delta: float) -> void:
	_elapsed += delta
	_update_weather_clock()
	_rain = move_toward(_rain, _rain_goal, delta * 0.07)
	_clock.set_weather_cloud_cover(_rain)
	var previous_wetness: float = _wetness
	var drying_rate: float = 0.023 if _wetness > _rain else 0.085
	_wetness = move_toward(_wetness, _rain, delta * drying_rate)
	_wind_wait -= delta
	if _wind_wait <= 0.0:
		_wind_goal = _rng.randf_range(-35.0, 43.0)
		_wind_wait = _rng.randf_range(5.0, 14.0)
	_wind = move_toward(_wind, _wind_goal, delta * 11.0)
	_rain_drift += _wind * delta
	var band: int = int(absf(_wind) / 10.0)
	if band != _wind_band:
		_wind_band = band
		if _street_atlas != null:
			for row: int in WIND_ROWS:
				_street_atlas.set_tile_animation_speed(Vector2i(0, row), 0.9 + band * 0.62)
		if _shade_tree_atlas != null:
			for row: int in [0, 1]:
				_shade_tree_atlas.set_tile_animation_speed(Vector2i(0, row), 0.65 + band * 0.45)
	if visible:
		_view = get_canvas_transform().affine_inverse() * get_viewport_rect()
		if _wetness > 0.02 or previous_wetness > 0.02:
			_puddle_canvas.queue_redraw()
		_update_leaves(delta)
		queue_redraw()


func _update_weather_clock() -> void:
	var minute: int = _clock.call("get_minutes")
	if _last_minute < 0:
		_last_minute = minute
		return
	_game_minutes_left -= mini(posmod(minute - _last_minute, 1440), 3)
	_last_minute = minute
	if _game_minutes_left <= 0:
		_rain_goal = _rng.randf_range(0.58, 1.0) if is_zero_approx(_rain_goal) else 0.0
		_game_minutes_left = _rng.randi_range(110, 300) if _rain_goal == 0.0 else _rng.randi_range(27, 66)


func _update_leaves(delta: float) -> void:
	for index in range(_leaves.size() - 1, -1, -1):
		var leaf: Dictionary = _leaves[index]
		leaf["life"] = float(leaf["life"]) - delta
		if leaf["life"] <= 0.0:
			_leaves.remove_at(index)
			continue
		var phase: float = float(leaf["phase"])
		var current: Vector2 = leaf["position"]
		leaf["position"] = current + Vector2(_wind, 11.0 + sin(_elapsed * 4.0 + phase) * 6.0) * delta
	_leaf_wait -= delta
	if _leaf_wait > 0.0 or _leaves.size() >= LEAF_LIMIT:
		return
	_leaf_wait = lerpf(0.27, 0.96, _rain)
	var visible_trees: Array[Vector2] = []
	for tree: Vector2 in _trees:
		if _view.grow(37.0).has_point(tree):
			visible_trees.append(tree)
	if visible_trees.is_empty() or absf(_wind) < 5.0:
		return
	var tree: Vector2 = visible_trees[_rng.randi_range(0, visible_trees.size() - 1)]
	_leaves.append({
		"position": tree + Vector2(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-8.0, 4.0)),
		"phase": _rng.randf_range(0.0, TAU),
		"life": _rng.randf_range(2.2, 4.8),
		"color": Color("#ceb160") if _rng.randf() < 0.45 else Color("#8fa75a"),
	})


func paving_wetness() -> float:
	return _wetness


func _draw_puddles() -> void:
	_drawn_reflections = 0
	if not _puddle_canvas.visible or _wetness <= 0.02:
		return
	var tint := Color(0.37, 0.49, 0.58, _wetness * 0.76)
	for index in range(_puddle_anchors.size()):
		var point: Vector2 = _puddle_anchors[index]
		if not _view.grow(24.0).has_point(point):
			continue
		var width: float = 8.0 + (index * 7) % 10
		var edge := PackedVector2Array([
			point + Vector2(-width, 1), point + Vector2(-width + 4, -2),
			point + Vector2(-4, -2), point + Vector2(0, -4),
			point + Vector2(width - 4, -3), point + Vector2(width, 0),
			point + Vector2(width - 2, 2), point + Vector2(1, 3),
			point + Vector2(-width + 3, 3),
		])
		_puddle_canvas.draw_colored_polygon(edge, tint)
		var light: Color = _street_details.reflected_light(point)
		if light.a > 0.035:
			_drawn_reflections += 1
			var broken_line: float = roundf(sin(_elapsed * 4.0 + index) * 2.0)
			light.a = minf(1.0, light.a * _wetness * 1.65)
			var glint := Color(1.0, 0.92, 0.73, light.a * 0.88)
			_puddle_canvas.draw_line(point + Vector2(-2, -3), point + Vector2(1, -3), glint)
			_puddle_canvas.draw_line(point + Vector2(-4 + broken_line, -2), point + Vector2(3 + broken_line, -2), light)
			_puddle_canvas.draw_line(point + Vector2(-2 - broken_line, 0), point + Vector2(4 - broken_line, 0), light)
			_puddle_canvas.draw_line(point + Vector2(-2 + broken_line, 1), point + Vector2(2, 1), glint)
			light.a *= 0.56
			_puddle_canvas.draw_line(point + Vector2(-5, 2), point + Vector2(1, 2), light)
		_puddle_canvas.draw_line(
			point + Vector2(-width + 3, 1), point + Vector2(-2, 1),
			Color(0.75, 0.85, 0.89, _wetness * 0.65)
		)
		var ripple: float = fposmod(_elapsed * 1.8 + index * 0.37, 1.0)
		if _rain > 0.12 and ripple < 0.6:
			var radius: float = 1.0 + ripple * 6.0
			_puddle_canvas.draw_arc(
				point + Vector2(3, -1), radius, 0.12, 2.9, 6,
				Color(0.76, 0.87, 0.95, _rain * (0.45 - ripple * 0.55))
			)
			if ripple < 0.22:
				_puddle_canvas.draw_line(point + Vector2(3, -2), point + Vector2(3, -4),
					Color(0.76, 0.87, 0.95, _rain * 0.55))


func _draw() -> void:
	for leaf: Dictionary in _leaves:
		var point: Vector2 = leaf["position"]
		var phase: float = leaf["phase"]
		var blade := Vector2.from_angle(phase + sin(_elapsed * 3.0 + phase) * 1.0) * 3.0
		var side: Vector2 = blade.orthogonal().normalized() * 1.3
		var tint: Color = leaf["color"]
		tint.a = minf(1.0, float(leaf["life"]))
		draw_colored_polygon(PackedVector2Array([point - blade, point + side, point + blade, point - side]), tint)
		draw_line(point - blade, point + blade * 0.5, tint.darkened(0.28))

	if _rain < 0.025:
		return
	var field: Rect2 = _view.grow(30.0)
	for index in range(int(RAIN_LIMIT * _rain)):
		var seed: Vector3 = _rain_seeds[index]
		var fall: float = seed.y * field.size.y + _elapsed * (180.0 + seed.z * 100.0)
		var travel: float = fposmod(fall - field.position.y, field.size.y)
		var drift: float = _rain_drift * (0.7 + seed.z * 0.6)
		var x: float = fposmod(seed.x * field.size.x + drift - field.position.x, field.size.x)
		var point: Vector2 = (field.position + Vector2(x, travel)).round()
		if sheltered(point):
			continue
		var streak := Vector2(_wind * (0.14 + seed.z * 0.16), 7.0 + seed.z * 7.0)
		draw_line(point - streak, point, Color(0.70, 0.83, 0.93, 0.18 + seed.z * 0.25))
		if index % 4 == 0 and fposmod(_elapsed + seed.z, 0.72) < 0.16:
			var splash: Vector2 = field.position + Vector2(
				fposmod(seed.x * field.size.x - field.position.x, field.size.x),
				fposmod(seed.y * field.size.y - field.position.y, field.size.y)
			)
			var cell: Vector2i = _buildings.local_to_map(_buildings.to_local(splash))
			if _buildings.get_cell_source_id(cell) == -1:
				var tint := Color(0.77, 0.87, 0.96, _rain * 0.38)
				draw_line(splash - Vector2(3, 1), splash, tint)
				draw_line(splash, splash + Vector2(3, -1), tint)
