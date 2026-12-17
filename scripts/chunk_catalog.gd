extends RefCounted

const MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const LAYOUT = preload("res://scripts/outdoor_layout.gd")
const DIRECTORY: String = "res://data/world/chunks"

var index: Dictionary
var layout = LAYOUT.new()
var entries: Dictionary = {}
var minimap_cells: PackedByteArray
var _tile_set: TileSet
var _directory: String


func open(definition: Dictionary, tile_set: TileSet, directory: String = DIRECTORY) -> bool:
	_tile_set = tile_set
	_directory = directory
	index = MAP_BUILDER.load_area_data(_directory.path_join("index.json"))
	if (
		index.get("pack_version") != LAYOUT.CHUNK_PACK_VERSION
		or index.get("schema_version") != definition.get("schema_version")
		or index.get("world_id") != definition.get("id")
		or index.get("tile_size") != definition.get("tile_size")
		or index.get("chunk_size") != definition.get("chunk_size")
		or index.get("start_region") != definition.get("start_region")
		or index.get("seams") != definition.get("seams")
	):
		push_error("Outdoor chunk index does not match world.json. Regenerate it with build_world_chunks.gd.")
		return false
	if not _configure_layout(definition):
		return false
	if not _index_chunks():
		return false
	var encoded: Variant = index.get("minimap")
	if not encoded is String:
		push_error("Outdoor chunk index lacks minimap data.")
		return false
	minimap_cells = Marshalls.base64_to_raw(encoded)
	if minimap_cells.size() != layout.cell_bounds.get_area():
		push_error("Outdoor minimap data has the wrong dimensions.")
		return false
	for color: int in minimap_cells:
		if color > 6:
			push_error("Outdoor minimap data contains an unknown terrain code.")
			return false
	return true


func _configure_layout(definition: Dictionary) -> bool:
	var regions: Variant = index.get("regions")
	var sources: Variant = definition.get("regions")
	if not regions is Dictionary or not sources is Dictionary or regions.size() != sources.size():
		push_error("Outdoor chunk index has an invalid Region catalog.")
		return false
	var areas: Dictionary = {}
	for id: String in regions:
		var region: Variant = regions[id]
		if (
			not region is Dictionary or not sources.has(id) or not sources[id] is Dictionary
			or region.get("origin") != sources[id].get("origin")
			or region.get("display_name") != sources[id].get("display_name")
			or not _is_cell(region.get("size"))
		):
			push_error("Outdoor chunk index has an invalid Region: " + id)
			return false
		var size: Vector2i = _cell(region["size"])
		if size.x <= 0 or size.y <= 0:
			return false
		areas[id] = {"map_size": {"width": size.x, "height": size.y}}
	if not layout.configure(definition, areas, _tile_set.tile_size):
		push_error("Outdoor chunk Region geometry could not be configured.")
		return false
	var bounds: Variant = index.get("bounds")
	if (
		not bounds is Dictionary or not _is_cell(bounds.get("origin")) or not _is_cell(bounds.get("size"))
		or Rect2i(_cell(bounds["origin"]), _cell(bounds["size"])) != layout.cell_bounds
	):
		push_error("Outdoor chunk bounds do not match their Regions.")
		return false
	return true


func _index_chunks() -> bool:
	var manifest: Variant = index.get("chunks")
	if not manifest is Array:
		return false
	var first: Vector2i = layout.chunk_for_cell(layout.cell_bounds.position)
	var last: Vector2i = layout.chunk_for_cell(layout.cell_bounds.end - Vector2i.ONE)
	for entry: Variant in manifest:
		if not entry is Dictionary or not _is_cell(entry.get("coord")):
			return false
		var coord: Vector2i = _cell(entry["coord"])
		var expected: String = "chunk_%d_%d.json" % [coord.x, coord.y]
		var checksum: Variant = entry.get("sha256")
		if (
			not Rect2i(first, last - first + Vector2i.ONE).has_point(coord)
			or entries.has(coord) or entry.get("file") != expected
			or not checksum is String or checksum.length() != 64
		):
			push_error("Outdoor chunk index entry is invalid at " + str(coord))
			return false
		entries[coord] = entry
	if entries.size() != Rect2i(first, last - first + Vector2i.ONE).get_area():
		push_error("Outdoor chunk index is missing part of the world grid.")
		return false
	return true


func read_chunk(coord: Vector2i) -> Dictionary:
	if not entries.has(coord):
		return {}
	var entry: Dictionary = entries[coord]
	var data: String = FileAccess.get_file_as_string(_directory.path_join(entry["file"]))
	if data.is_empty() or data.sha256_text() != entry["sha256"]:
		push_warning("Outdoor chunk is missing or differs from its index: " + entry["file"])
		return {}
	var chunk: Variant = JSON.parse_string(data)
	if (
		not chunk is Dictionary or chunk.get("world_id") != index["world_id"]
		or chunk.get("schema_version") != index["schema_version"]
		or not _is_cell(chunk.get("coord")) or _cell(chunk["coord"]) != coord
		or not _is_cell(chunk.get("origin_tile"))
		or _cell(chunk["origin_tile"]) != coord * layout.chunk_size
		or not chunk.get("layers") is Dictionary
	):
		push_warning("Outdoor chunk payload is invalid: " + entry["file"])
		return {}
	var decoded: Dictionary = _decode_tiles(chunk["layers"], coord)
	if decoded.is_empty():
		push_warning("Outdoor chunk has invalid tiles: " + entry["file"])
	return decoded


func _decode_tiles(layers: Dictionary, coord: Vector2i) -> Dictionary:
	var cells: Rect2i = layout.cell_bounds.intersection(
		Rect2i(coord * layout.chunk_size, Vector2i.ONE * layout.chunk_size)
	)
	var actions: Array[Array] = []
	var collision: Dictionary = {"Ground": {}, "Buildings": {}, "Props": {}}
	for name: String in MAP_BUILDER.REQUIRED_LAYERS:
		var rows: Variant = layers.get(name)
		if not rows is Array:
			return {}
		var seen: Dictionary = {}
		for row: Variant in rows:
			if not row is Array or row.size() != 6:
				return {}
			for number: Variant in row:
				if not _is_integer(number):
					return {}
			var world_cell: Vector2i = coord * layout.chunk_size + Vector2i(int(row[0]), int(row[1]))
			if not cells.has_point(world_cell) or seen.has(world_cell):
				return {}
			seen[world_cell] = true
			var source := _tile_set.get_source(int(row[2])) as TileSetAtlasSource if _tile_set.has_source(int(row[2])) else null
			var atlas := Vector2i(int(row[3]), int(row[4]))
			var alternative: int = int(row[5])
			if source == null or not source.has_tile(atlas) or not source.has_alternative_tile(atlas, alternative):
				return {}
			actions.append([name, world_cell, int(row[2]), atlas, alternative])
			if collision.has(name):
				var tile: TileData = source.get_tile_data(atlas, alternative)
				if tile.get_collision_polygons_count(0) > 0:
					collision[name][world_cell] = tile
		if name == "Ground" and seen.size() != cells.get_area():
			return {}
	return {"actions": actions, "collision": collision}


func _is_cell(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _is_integer(value[0]) and _is_integer(value[1])


func _cell(value: Array) -> Vector2i:
	return Vector2i(int(value[0]), int(value[1]))


func _is_integer(value: Variant) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var number: float = float(value)
	return is_finite(number) and floorf(number) == number and absf(number) <= 2147483647.0
