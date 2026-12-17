extends RefCounted

const SCHEMA_VERSION: int = 1
const CHUNK_PACK_VERSION: int = 2
const WORLD_DATA_PATH := "res://data/world/world.json"

var start_region: String
var cell_bounds: Rect2i
var tile_size: Vector2i
var chunk_size: int
var junctions: Array[Vector2] = []
var _regions: Dictionary = {}
var _seam_edges: Dictionary = {}
var _seam_axes: Dictionary = {}


func configure(definition: Dictionary, areas: Dictionary, grid_size: Vector2i) -> bool:
	if (
		definition.get("schema_version") != SCHEMA_VERSION
		or not definition.get("id") is String
		or str(definition["id"]).is_empty()
		or definition.get("tile_size") != grid_size.x
		or grid_size.x != grid_size.y
		or areas.is_empty()
	):
		return false
	var size: Variant = definition.get("chunk_size")
	if not _is_integer(size) or float(size) < 1.0 or float(size) > 32767.0:
		return false
	chunk_size = int(size)
	tile_size = grid_size
	if not definition.get("start_region") is String:
		return false
	start_region = definition["start_region"]
	if not areas.has(start_region):
		return false
	for region: String in areas:
		var region_definition: Variant = definition["regions"][region]
		if not region_definition is Dictionary:
			return false
		var origin: Variant = region_definition.get("origin")
		if not _is_cell_pair(origin) or not region_definition.get("display_name") is String:
			return false
		var region_size: Dictionary = areas[region]["map_size"]
		var rect := Rect2i(_cell(origin), Vector2i(int(region_size["width"]), int(region_size["height"])))
		for previous: Rect2i in _regions.values():
			if rect.intersects(previous):
				return false
		cell_bounds = rect if _regions.is_empty() else cell_bounds.merge(rect)
		_regions[region] = rect

	var seams: Variant = definition.get("seams")
	if not seams is Array:
		return false
	var connected: Dictionary = {}
	for seam: Variant in seams:
		if not seam is Dictionary or not _add_seam(seam):
			return false
		var pair: Array = seam["regions"]
		for index in range(2):
			var region: String = pair[index]
			if not connected.has(region):
				connected[region] = []
			connected[region].append(pair[1 - index])
	var reachable: Array[String] = [start_region]
	var index: int = 0
	while index < reachable.size():
		for neighbor: String in connected.get(reachable[index], []):
			if not reachable.has(neighbor):
				reachable.append(neighbor)
		index += 1
	return reachable.size() == _regions.size()


func has_region(region: String) -> bool:
	return _regions.has(region)


func cells_for(region: String) -> Rect2i:
	return _regions[region]


func pixel_bounds() -> Rect2:
	return Rect2(Vector2(cell_bounds.position * tile_size), Vector2(cell_bounds.size * tile_size))


func pixel_origin(region: String) -> Vector2:
	return Vector2(cells_for(region).position * tile_size)


func chunk_for_cell(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / chunk_size), floori(float(cell.y) / chunk_size))


func chunk_for_position(position: Vector2) -> Vector2i:
	var cell := Vector2i((position / Vector2(tile_size)).floor())
	return chunk_for_cell(cell)


func region_at(position: Vector2) -> String:
	if not position.is_finite() or not pixel_bounds().has_point(position):
		return ""
	var cell: Vector2i = Vector2i((position / Vector2(tile_size)).floor())
	for region: String in _regions:
		if cells_for(region).has_point(cell):
			return region
	return ""


func seam_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for key: Vector3i in _seam_edges:
		var vertical: bool = key.x == 0
		var point := Vector2(key.y, key.z + 0.5) if vertical else Vector2(key.z + 0.5, key.y)
		points.append(point * Vector2(tile_size))
	return points


func seam_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for key: Vector3i in _seam_edges:
		var vertical: bool = key.x == 0
		var after := Vector2i(key.y, key.z) if vertical else Vector2i(key.z, key.y)
		cells.append(after)
		cells.append(after + (Vector2i.LEFT if vertical else Vector2i.UP))
	return cells


func perimeter_walls() -> Array[Rect2]:
	var edges: Dictionary = {}
	for rect: Rect2i in _regions.values():
		for y in range(rect.position.y, rect.end.y):
			_add_wall_cell(edges, 0, rect.position.x, y)
			_add_wall_cell(edges, 0, rect.end.x, y)
		for x in range(rect.position.x, rect.end.x):
			_add_wall_cell(edges, 1, rect.position.y, x)
			_add_wall_cell(edges, 1, rect.end.y, x)

	var walls: Array[Rect2] = []
	for axis: Vector2i in edges:
		var offsets: Array = edges[axis].keys()
		offsets.sort()
		var start: int = offsets[0]
		var stop: int = start + 1
		for index in range(1, offsets.size()):
			var next: int = offsets[index]
			if next != stop:
				walls.append(_wall_rect(axis, start, stop))
				start = next
			stop = next + 1
		walls.append(_wall_rect(axis, start, stop))
	return walls


func is_divider_wall(wall: Rect2) -> bool:
	var center: Vector2 = wall.get_center()
	if wall.size.x == 2.0:
		return _seam_axes.has(Vector2i(0, roundi(center.x / tile_size.x)))
	if wall.size.y == 2.0:
		return _seam_axes.has(Vector2i(1, roundi(center.y / tile_size.y)))
	return false


func _add_seam(seam: Dictionary) -> bool:
	var pair: Variant = seam.get("regions")
	var edge: Variant = seam.get("edge")
	if (
		not pair is Array or pair.size() != 2 or pair[0] == pair[1]
		or not _regions.has(pair[0]) or not _regions.has(pair[1])
		or not edge is Array or edge.size() != 2
		or not _is_cell_pair(edge[0]) or not _is_cell_pair(edge[1])
		or not seam.get("charted", true) is bool
	):
		return false
	var first: Vector2i = _cell(edge[0])
	var last: Vector2i = _cell(edge[1])
	var a: Rect2i = _regions[pair[0]]
	var b: Rect2i = _regions[pair[1]]
	var vertical: bool = first.x == last.x and first.y < last.y
	if not vertical and (first.y != last.y or first.x >= last.x):
		return false
	var side: Vector2i = Vector2i.LEFT if vertical else Vector2i.UP
	for offset in range(first.y if vertical else first.x, last.y if vertical else last.x):
		var after := Vector2i(first.x, offset) if vertical else Vector2i(offset, first.y)
		var before: Vector2i = after + side
		if not (
			(a.has_point(before) and b.has_point(after))
			or (b.has_point(before) and a.has_point(after))
		):
			return false
		var key := Vector3i(0 if vertical else 1, first.x if vertical else first.y, offset)
		if _seam_edges.has(key):
			return false
		_seam_edges[key] = true
	if seam.get("charted", true):
		junctions.append((Vector2(first) + Vector2(last)) * Vector2(tile_size) * 0.5)
	_seam_axes[Vector2i(0 if vertical else 1, first.x if vertical else first.y)] = true
	return true


func _add_wall_cell(edges: Dictionary, direction: int, axis: int, offset: int) -> void:
	if _seam_edges.has(Vector3i(direction, axis, offset)):
		return
	var key := Vector2i(direction, axis)
	if not edges.has(key):
		edges[key] = {}
	edges[key][offset] = true


func _wall_rect(axis: Vector2i, start: int, stop: int) -> Rect2:
	# Center the thin wall on the shared edge. Extend the ends by one pixel so
	# perpendicular segments meet without leaving a physics gap at the corner.
	if axis.x == 0:
		return Rect2(
			Vector2(axis.y * tile_size.x - 1, start * tile_size.y - 1),
			Vector2(2, (stop - start) * tile_size.y + 2)
		)
	return Rect2(
		Vector2(start * tile_size.x - 1, axis.y * tile_size.y - 1),
		Vector2((stop - start) * tile_size.x + 2, 2)
	)


func _is_cell_pair(value: Variant) -> bool:
	if not value is Array or value.size() != 2:
		return false
	for coordinate: Variant in value:
		if not _is_integer(coordinate):
			return false
	return true


func _is_integer(value: Variant) -> bool:
	if typeof(value) not in [TYPE_FLOAT, TYPE_INT]:
		return false
	var number: float = float(value)
	return is_finite(number) and floorf(number) == number


func _cell(value: Array) -> Vector2i:
	return Vector2i(int(value[0]), int(value[1]))
