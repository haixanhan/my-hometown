extends RefCounted

const MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const LAYOUT = preload("res://scripts/outdoor_layout.gd")
const INDEX_FILE: String = "index.json"
const MINIMAP_SURFACES: Dictionary = {"green": 1, "walk": 2, "road": 3, "crossing": 4, "water": 6}

var _chunks: Dictionary
var _layout: RefCounted
var _world_id: String
var _minimap_cells: PackedByteArray


func compile(prepared: Dictionary) -> Dictionary:
	_layout = prepared["layout"]
	var definition: Dictionary = prepared["definition"]
	var areas: Dictionary = prepared["areas"]
	var bounds: Rect2i = _layout.cell_bounds
	_world_id = definition["id"]
	_chunks = {}
	_minimap_cells.resize(bounds.get_area())
	_minimap_cells.fill(0)
	_collect_tiles(prepared["layers"])

	var route_catalog: Dictionary = {}
	var region_catalog: Dictionary = {}
	var region_ids: Array = areas.keys()
	region_ids.sort()
	for region: String in region_ids:
		var area: Dictionary = areas[region]
		var cells: Rect2i = _layout.cells_for(region)
		region_catalog[region] = {
			"origin": _pair(cells.position),
			"size": _pair(cells.size),
			"display_name": definition["regions"][region]["display_name"],
			"default_entrance": area["default_entrance"],
		}
		_collect_anchors(region, area)
		if not _collect_routes(region, area.get("decorations", {}), route_catalog):
			return {}

	var files: Dictionary = {}
	var manifest: Array[Dictionary] = []
	var entities: Dictionary = {"markers": [], "entrances": [], "npcs": [], "decorations": []}
	var coordinates: Array = _chunks.keys()
	coordinates.sort_custom(_cell_order)
	for coord: Vector2i in coordinates:
		var chunk: Dictionary = _chunks[coord]
		var chunk_cells := Rect2i(coord * _layout.chunk_size, Vector2i.ONE * _layout.chunk_size)
		for region: String in region_ids:
			if chunk_cells.intersects(_layout.cells_for(region)):
				chunk["regions"].append(region)
		var filename: String = "chunk_%d_%d.json" % [coord.x, coord.y]
		files[filename] = chunk
		manifest.append({"coord": _pair(coord), "file": filename, "sha256": encode(chunk).sha256_text()})
		for field: String in entities:
			entities[field].append_array(chunk[field])

	var perimeter: Array[Dictionary] = []
	for wall: Rect2 in _layout.perimeter_walls():
		perimeter.append({"position": _pair(wall.position), "size": _pair(wall.size)})
	files[INDEX_FILE] = {
		"schema_version": LAYOUT.SCHEMA_VERSION,
		"pack_version": LAYOUT.CHUNK_PACK_VERSION,
		"world_id": _world_id,
		"tile_size": _layout.tile_size.x,
		"chunk_size": _layout.chunk_size,
		"bounds": {"origin": _pair(bounds.position), "size": _pair(bounds.size)},
		"start_region": _layout.start_region,
		"regions": region_catalog,
		"seams": definition["seams"],
		"perimeter": perimeter,
		"routes": route_catalog,
		"entities": entities,
		"minimap": Marshalls.raw_to_base64(_minimap_cells),
		"chunks": manifest,
	}
	return files


func _collect_tiles(layers: Dictionary) -> void:
	for layer_name: String in MAP_BUILDER.REQUIRED_LAYERS:
		var layer: TileMapLayer = layers[layer_name]
		var cells: Array[Vector2i] = layer.get_used_cells()
		cells.sort_custom(_cell_order)
		for cell: Vector2i in cells:
			var coord: Vector2i = _layout.chunk_for_cell(cell)
			var chunk: Dictionary = _chunk_at(coord)
			var local: Vector2i = cell - coord * _layout.chunk_size
			var atlas: Vector2i = layer.get_cell_atlas_coords(cell)
			chunk["layers"][layer_name].append([
				local.x, local.y, layer.get_cell_source_id(cell), atlas.x, atlas.y,
				layer.get_cell_alternative_tile(cell),
			])
			_paint_minimap(layer, layer_name, cell)


static func encode(data: Dictionary) -> String:
	return JSON.stringify(data, "", true, true) + "\n"


func _paint_minimap(layer: TileMapLayer, layer_name: String, cell: Vector2i) -> void:
	var bounds: Rect2i = _layout.cell_bounds
	var local: Vector2i = cell - bounds.position
	var slot: int = local.y * bounds.size.x + local.x
	if layer_name == "Buildings":
		_minimap_cells[slot] = 5
	elif layer_name in ["Ground", "Roads"]:
		var tile: TileData = layer.get_cell_tile_data(cell)
		var surface: Variant = tile.get_custom_data("navigation_surface")
		if MINIMAP_SURFACES.has(surface):
			_minimap_cells[slot] = MINIMAP_SURFACES[surface]


func _collect_anchors(region: String, area: Dictionary) -> void:
	var origin: Vector2 = _layout.pixel_origin(region)
	var markers: Dictionary = area["markers"]
	for id: String in markers:
		var marker: Vector2 = MAP_BUILDER.point_from_data(markers[id]) + origin
		_store_anchor("markers", marker, {"id": id, "region": region, "position": _pair(marker)})
	var entrances: Dictionary = area["entrances"]
	for id: String in entrances:
		var door: Vector2 = MAP_BUILDER.point_from_data(entrances[id]["position"]) + origin
		_store_anchor("entrances", door, {
			"id": id, "region": region, "position": _pair(door), "direction": entrances[id]["direction"],
		})
	for npc: Dictionary in area["npcs"]:
		var anchor: Vector2 = MAP_BUILDER.npc_anchor(npc, markers) + origin
		var record: Dictionary = npc.duplicate()
		record.erase("marker")
		record.erase("offset")
		record["position"] = _pair(MAP_BUILDER.npc_node_position(npc, markers) + origin)
		record["anchor"] = _pair(anchor)
		record["region"] = region
		_store_anchor("npcs", anchor, record)
	var decorations: Dictionary = area.get("decorations", {})
	for kind: String in ["signs", "lights", "leaves", "perches", "puddles"]:
		for entry: Variant in decorations.get(kind, []):
			var local: Array = entry["position"] if kind == "signs" else entry
			var point: Vector2 = MAP_BUILDER.point_from_data(local) + origin
			var record: Dictionary = {"kind": kind, "region": region, "position": _pair(point)}
			if kind == "signs":
				record["text"] = entry["text"]
			_store_anchor("decorations", point, record)


func _collect_routes(region: String, decorations: Dictionary, catalog: Dictionary) -> bool:
	var origin: Vector2 = _layout.pixel_origin(region)
	for kind: String in ["pets", "lanes"]:
		var entries: Array = decorations.get(kind, [])
		for index in range(entries.size()):
			var entry: Variant = entries[index]
			var local: Array = entry["route"] if kind == "pets" else entry
			var points := PackedVector2Array()
			var encoded: Array = []
			for pair: Array in local:
				var point: Vector2 = MAP_BUILDER.point_from_data(pair) + origin
				points.append(point)
				encoded.append(_pair(point))
			var id: String = "%s/%s/%d" % [region, kind, index]
			var record: Dictionary = {"kind": kind, "region": region, "points": encoded}
			if kind == "pets":
				record["animal"] = entry["kind"]
			catalog[id] = record
			if not _index_route(id, points):
				push_error("Outdoor route never intersects a generated chunk: " + id)
				return false
	return true


func _index_route(id: String, points: PackedVector2Array) -> bool:
	var pixels := Vector2(_layout.tile_size) * float(_layout.chunk_size)
	var world_bounds: Rect2 = _layout.pixel_bounds()
	var indexed: bool = false
	for coord: Vector2i in _chunks:
		var bounds: Rect2 = Rect2(Vector2(coord) * pixels, pixels).intersection(world_bounds)
		for index in range(1, points.size()):
			if _segment_touches_chunk(points[index - 1], points[index], bounds):
				_chunks[coord]["route_ids"].append(id)
				indexed = true
				break
	return indexed


func _segment_touches_chunk(start: Vector2, end: Vector2, bounds: Rect2) -> bool:
	if bounds.has_point(start) or bounds.has_point(end):
		return true
	var corners: Array[Vector2] = [
		bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y),
	]
	for index in range(4):
		if Geometry2D.segment_intersects_segment(start, end, corners[index], corners[(index + 1) % 4]) != null:
			return true
	return false


func _store_anchor(field: String, anchor: Vector2, record: Dictionary) -> void:
	var coord: Vector2i = _layout.chunk_for_position(anchor)
	_chunk_at(coord)[field].append(record)


func _chunk_at(coord: Vector2i) -> Dictionary:
	if not _chunks.has(coord):
		var layers: Dictionary = {}
		for name: String in MAP_BUILDER.REQUIRED_LAYERS:
			layers[name] = []
		_chunks[coord] = {
			"schema_version": LAYOUT.SCHEMA_VERSION,
			"world_id": _world_id,
			"coord": _pair(coord),
			"origin_tile": _pair(coord * _layout.chunk_size),
			"regions": [],
			"layers": layers,
			"markers": [],
			"entrances": [],
			"npcs": [],
			"decorations": [],
			"route_ids": [],
		}
	return _chunks[coord]


func _cell_order(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


func _pair(value: Vector2) -> Array:
	return [value.x, value.y]
