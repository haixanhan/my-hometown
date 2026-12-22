extends Node

signal active_chunks_changed

const CATALOG = preload("res://scripts/chunk_catalog.gd")
const DRAW_MARGIN: float = 64.0

var _catalog: RefCounted
var _layout: RefCounted
var _layers: Dictionary
var _player: Node2D
var _cat: Node2D
var _camera: Camera2D
var _load_radius: int
var _retain_radius: int
var _unload_delay: float
var _budget: int
var _loaded: Dictionary = {}
var _failed: Dictionary = {}
var _queries: Dictionary = {}
var _queue: Array[Vector2i] = []
var _retained: Dictionary = {}
var _left_at: Dictionary = {}
var _centers: Array[Vector2i] = []
var _requested: Dictionary = {}
var _elapsed: float = 0.0
var _job: Dictionary = {}
var _job_waiting_for_physics: bool = false
var loaded_total: int = 0
var unloaded_total: int = 0
var peak_active: int = 0
var last_load_ms: float = 0.0
var last_unload_ms: float = 0.0


func configure(
	catalog: RefCounted, layers: Dictionary, definition: Dictionary,
	player: Node2D, cat: Node2D, camera: Camera2D
) -> bool:
	var options: Variant = definition.get("streaming")
	if not options is Dictionary:
		return false
	for key: String in ["load_radius", "retain_radius", "cells_per_tick", "unload_delay_seconds"]:
		if typeof(options.get(key)) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(options[key])):
			return false
	for key: String in ["load_radius", "retain_radius", "cells_per_tick"]:
		var value: float = float(options[key])
		if value < 0.0 or value > 65536.0 or value != floorf(value):
			return false
	_load_radius = int(options["load_radius"])
	_retain_radius = int(options["retain_radius"])
	_budget = int(options["cells_per_tick"])
	_unload_delay = float(options["unload_delay_seconds"])
	if _retain_radius < _load_radius or _budget <= 0 or _unload_delay < 0.0:
		return false
	_catalog = catalog
	_layout = catalog.layout
	_layers = layers
	_player = player
	_cat = cat
	_camera = camera
	process_physics_priority = -10
	set_physics_process(false)
	return true


func bootstrap() -> bool:
	var needed: Array[Vector2i] = _chunks_for_rect(_view_at(_player.global_position))
	if bool(_cat.get("is_following")):
		var cat_area: Rect2 = Rect2(_cat.global_position, Vector2.ZERO).grow(16.0)
		for coord: Vector2i in _chunks_for_rect(cat_area):
			if not needed.has(coord):
				needed.append(coord)
	for coord: Vector2i in needed:
		var started: int = Time.get_ticks_usec()
		var chunk: Dictionary = _obtain(coord)
		if chunk.is_empty():
			return false
		for item: Array in chunk["actions"]:
			_write_cell(item, false)
		_activate(coord, chunk, started)
	_flush_layers()
	_queries.clear()
	_refresh_plan()
	set_physics_process(true)
	return true


func allows_motion(from: Vector2, to: Vector2, for_camera: bool) -> bool:
	if not from.is_finite() or not to.is_finite():
		return false
	var footprint: Rect2 = (
		_view_at(from).merge(_view_at(to))
		if for_camera else Rect2(from, Vector2.ZERO).expand(to).grow(16.0)
	)
	var ready: bool = true
	for coord: Vector2i in _chunks_for_rect(footprint):
		if not _loaded.has(coord):
			_request(coord, true)
			ready = false
	return ready


func preload_view(position: Vector2) -> bool:
	var needed: Array[Vector2i] = _chunks_for_rect(_view_at(position))
	if needed.is_empty():
		return false
	while true:
		var ready: bool = true
		for coord: Vector2i in needed:
			if _failed.has(coord):
				return false
			if not is_active(coord):
				_request(coord, true)
				ready = false
		if ready:
			return true
		await get_tree().physics_frame
	return false


func has_geometry(rect: Rect2) -> bool:
	for coord: Vector2i in _chunks_for_rect(rect):
		if _obtain(coord).is_empty():
			return false
	return true


func tile_data_at(layer: String, cell: Vector2i) -> TileData:
	if not _layout.cell_bounds.has_point(cell):
		return null
	var chunk: Dictionary = _obtain(_layout.chunk_for_cell(cell))
	if chunk.is_empty():
		return null
	return chunk["collision"][layer].get(cell) as TileData


func _physics_process(delta: float) -> void:
	_elapsed += delta
	# set_cell flushes into physics before this tick following a completed job.
	if _job_waiting_for_physics:
		_activate(_job["coord"], _job["chunk"], _job["started"])
		_job.clear()
		_job_waiting_for_physics = false
	_refresh_plan()
	if _job.is_empty():
		_start_next_job()
	if not _job.is_empty():
		_step_job()


func _refresh_plan() -> void:
	var player_chunk: Vector2i = _layout.chunk_for_position(_player.global_position)
	var centers: Array[Vector2i] = [player_chunk]
	if bool(_cat.get("is_following")):
		centers.append(_layout.chunk_for_position(_cat.global_position))
	if centers == _centers:
		return
	_centers = centers
	_retained.clear()
	_requested.clear()
	_queue.clear()
	for center: Vector2i in _centers:
		for coord: Vector2i in _neighbors(center, _retain_radius):
			_retained[coord] = true
			_left_at.erase(coord)
	for coord: Vector2i in _chunks_for_rect(_view_at(_player.global_position)):
		_request(coord)
	for center: Vector2i in _centers:
		_request(center)
		for coord: Vector2i in _neighbors(center, _load_radius):
			_request(coord)


func _request(coord: Vector2i, urgent: bool = false) -> void:
	if not _catalog.entries.has(coord):
		return
	_retained[coord] = true
	_left_at.erase(coord)
	if _loaded.has(coord) or _failed.has(coord):
		return
	if _requested.has(coord):
		if urgent:
			_queue.erase(coord)
			_queue.push_front(coord)
		return
	if _job.get("coord") == coord and not _job["remove"]:
		return
	_requested[coord] = true
	if urgent:
		_queue.push_front(coord)
	else:
		_queue.append(coord)


func _neighbors(center: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var bounds: Rect2i = _layout.cell_bounds
	var first: Vector2i = _layout.chunk_for_cell(bounds.position).max(center - Vector2i.ONE * radius)
	var last: Vector2i = _layout.chunk_for_cell(bounds.end - Vector2i.ONE).min(center + Vector2i.ONE * radius)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			result.append(Vector2i(x, y))
	return result


func _view_at(position: Vector2) -> Rect2:
	var half_size: Vector2 = get_viewport().get_visible_rect().size * 0.5 / _camera.zoom
	return Rect2(position - half_size, half_size * 2.0).grow(DRAW_MARGIN)


func _chunks_for_rect(rect: Rect2) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var overlap: Rect2 = rect.intersection(_layout.pixel_bounds())
	if not overlap.has_area():
		return result
	var first: Vector2i = _layout.chunk_for_position(overlap.position)
	var last: Vector2i = _layout.chunk_for_position(overlap.end - Vector2.ONE * 0.01)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			result.append(Vector2i(x, y))
	return result


func _start_next_job() -> void:
	if not _queue.is_empty():
		var coord: Vector2i = _queue.pop_front()
		_requested.erase(coord)
		var started: int = Time.get_ticks_usec()
		var chunk: Dictionary = _catalog.read_chunk(coord)
		if chunk.is_empty():
			_failed[coord] = true
			return
		_job = {"coord": coord, "chunk": chunk, "cursor": 0, "remove": false, "started": started}
		return
	var displayed: Array[Vector2i] = _chunks_for_rect(_view_at(_camera.get_screen_center_position()))
	for coord: Vector2i in _loaded:
		if _retained.has(coord) or displayed.has(coord):
			continue
		if not _left_at.has(coord):
			_left_at[coord] = _elapsed
		elif _elapsed - float(_left_at[coord]) >= _unload_delay:
			_job = {
				"coord": coord, "chunk": _loaded[coord], "cursor": 0,
				"remove": true, "started": Time.get_ticks_usec(),
			}
			_loaded.erase(coord)
			_left_at.erase(coord)
			active_chunks_changed.emit()
			return


func _step_job() -> void:
	var actions: Array = _job["chunk"]["actions"]
	var cursor: int = _job["cursor"]
	var end: int = mini(cursor + _budget, actions.size())
	for index in range(cursor, end):
		_write_cell(actions[index], _job["remove"])
	_job["cursor"] = end
	if end != actions.size():
		return
	_flush_layers()
	if _job["remove"]:
		unloaded_total += 1
		last_unload_ms = (Time.get_ticks_usec() - int(_job["started"])) / 1000.0
		_job.clear()
	else:
		_job_waiting_for_physics = true


func _obtain(coord: Vector2i) -> Dictionary:
	if _loaded.has(coord):
		return _loaded[coord]
	if _failed.has(coord):
		return {}
	if not _queries.has(coord):
		var decoded: Dictionary = _catalog.read_chunk(coord)
		if decoded.is_empty():
			_failed[coord] = true
			return {}
		_queries[coord] = decoded
	return _queries[coord]


func _activate(coord: Vector2i, chunk: Dictionary, started: int) -> void:
	_loaded[coord] = chunk
	loaded_total += 1
	peak_active = maxi(peak_active, _loaded.size())
	last_load_ms = (Time.get_ticks_usec() - started) / 1000.0
	active_chunks_changed.emit()


func _write_cell(item: Array, erase: bool) -> void:
	var layer: TileMapLayer = _layers[item[0]]
	if erase:
		layer.erase_cell(item[1])
	else:
		layer.set_cell(item[1], item[2], item[3], item[4])


func _flush_layers() -> void:
	for layer: TileMapLayer in _layers.values():
		layer.update_internals()


func is_active(coord: Vector2i) -> bool:
	return _loaded.has(coord)


func is_position_active(position: Vector2) -> bool:
	return is_active(_layout.chunk_for_position(position))


func entity_view() -> Rect2:
	return _view_at(_player.global_position).merge(_view_at(_camera.get_screen_center_position()))


func player_chunk() -> Vector2i:
	return _layout.chunk_for_position(_player.global_position)


func status_counts() -> Dictionary:
	return {
		"active": _loaded.size(),
		"queued": _queue.size(),
		"failed": _failed.size(),
		"job": "idle" if _job.is_empty() else ("unloading" if _job["remove"] else "loading"),
	}
