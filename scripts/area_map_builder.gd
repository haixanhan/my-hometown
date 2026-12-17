extends RefCounted

const REQUIRED_LAYERS: Array[String] = [
	"Ground",
	"Roads",
	"Buildings",
	"Foreground",
	"Props"
]


static func point_from_data(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))


static func npc_anchor(npc: Dictionary, markers: Dictionary) -> Vector2:
	if npc.has("position"):
		return point_from_data(npc["position"])
	return point_from_data(markers[npc["marker"]])


static func npc_node_position(npc: Dictionary, markers: Dictionary) -> Vector2:
	var anchor: Vector2 = npc_anchor(npc, markers)
	if npc.has("marker"):
		return anchor + point_from_data(npc.get("offset", [0, 0]))
	return anchor



static func append_area(
	area_data: Dictionary,
	layers: Dictionary,
	spawn_points: Node2D,
	cell_origin: Vector2i
) -> void:
	for layer_name: String in REQUIRED_LAYERS:
		var layer: TileMapLayer = layers[layer_name]
		for placement: Dictionary in area_data["layers"][layer_name]:
			_apply_placement(layer, placement, cell_origin)

	var ground: TileMapLayer = layers["Ground"]
	var pixel_origin := Vector2(cell_origin * ground.tile_set.tile_size)
	var markers: Dictionary = area_data["markers"]
	for marker_name: String in markers:
		var marker := spawn_points.get_node_or_null(marker_name) as Marker2D
		if marker != null:
			var position: Array = markers[marker_name]
			marker.position = pixel_origin + Vector2(float(position[0]), float(position[1]))


static func load_area_data(data_path: String) -> Dictionary:
	var data_file: FileAccess = FileAccess.open(data_path, FileAccess.READ)
	if data_file == null:
		push_error(
			"Area map data could not be opened: "
			+ data_path
			+ " ("
			+ error_string(FileAccess.get_open_error())
			+ ")"
		)
		return {}

	var json: JSON = JSON.new()
	var parse_error: Error = json.parse(data_file.get_as_text())
	data_file.close()
	if parse_error != OK:
		push_error(
			"Area map JSON is invalid at "
			+ data_path
			+ ": "
			+ json.get_error_message()
		)
		return {}

	var parsed_data: Variant = json.data
	if not parsed_data is Dictionary:
		push_error("Area map JSON root must be an object: " + data_path)
		return {}

	var area_data: Dictionary = parsed_data
	return area_data


static func validate_area_data(
	area_data: Dictionary,
	ground: TileMapLayer,
	roads: TileMapLayer,
	buildings: TileMapLayer,
	foreground: TileMapLayer,
	props: TileMapLayer,
	spawn_points: Node2D
) -> bool:
	var layers: Dictionary = {
		"Ground": ground,
		"Roads": roads,
		"Buildings": buildings,
		"Foreground": foreground,
		"Props": props
	}
	if not _validate_layer_nodes(layers):
		return false
	if spawn_points == null:
		push_error("AreaMapBuilder requires a SpawnPoints node.")
		return false

	return _validate_area_data(area_data, layers, spawn_points)


static func _validate_layer_nodes(layers: Dictionary) -> bool:
	var reference_tile_set: TileSet
	for layer_name in REQUIRED_LAYERS:
		var layer_variant: Variant = layers.get(layer_name)
		if not layer_variant is TileMapLayer:
			push_error(
				"AreaMapBuilder is missing TileMapLayer: " + layer_name
			)
			return false

		var layer: TileMapLayer = layer_variant
		if layer.tile_set == null:
			push_error("TileMapLayer has no TileSet: " + layer_name)
			return false
		if reference_tile_set == null:
			reference_tile_set = layer.tile_set
		elif layer.tile_set != reference_tile_set:
			push_error(
				"AreaMapBuilder requires a shared TileSet; mismatch at: "
				+ layer_name
			)
			return false

	return true


static func _validate_area_data(
	area_data: Dictionary,
	layers: Dictionary,
	spawn_points: Node2D
) -> bool:
	var map_size_variant: Variant = area_data.get("map_size")
	if not map_size_variant is Dictionary:
		push_error("Area map data is missing the map_size object.")
		return false
	var map_size: Dictionary = map_size_variant
	var width_variant: Variant = map_size.get("width")
	var height_variant: Variant = map_size.get("height")
	if not _is_positive_integer(width_variant):
		push_error("Area map map_size.width must be a positive integer.")
		return false
	if not _is_positive_integer(height_variant):
		push_error("Area map map_size.height must be a positive integer.")
		return false
	var width: int = int(float(width_variant))
	var height: int = int(float(height_variant))
	var tile_size: Vector2i = \
		(layers["Ground"] as TileMapLayer).tile_set.tile_size

	var layer_data_variant: Variant = area_data.get("layers")
	if not layer_data_variant is Dictionary:
		push_error("Area map data is missing the layers object.")
		return false
	var layer_data: Dictionary = layer_data_variant
	for layer_name in REQUIRED_LAYERS:
		var placements_variant: Variant = layer_data.get(layer_name)
		if not placements_variant is Array:
			push_error(
				"Area map layer is missing or is not an array: "
				+ layer_name
			)
			return false
		var layer: TileMapLayer = layers[layer_name]
		var placements: Array = placements_variant
		for index in range(placements.size()):
			var placement_variant: Variant = placements[index]
			if not placement_variant is Dictionary:
				push_error(
					"Area map placement must be an object: "
					+ layer_name
					+ "["
					+ str(index)
					+ "]"
				)
				return false
			var placement: Dictionary = placement_variant
			if not _validate_placement(
				placement,
				layer.tile_set,
				width,
				height,
				layer_name,
				index
			):
				return false

	var markers_variant: Variant = area_data.get("markers")
	if not markers_variant is Dictionary:
		push_error("Area map data is missing the markers object.")
		return false
	var markers: Dictionary = markers_variant
	for marker_name_variant in markers:
		if typeof(marker_name_variant) != TYPE_STRING:
			push_error("Area map marker names must be strings.")
			return false
		var marker_name: String = str(marker_name_variant)
		var marker_position_variant: Variant = markers[marker_name_variant]
		if not _is_number_pair(marker_position_variant):
			push_error(
				"Area map marker is missing or invalid: " + marker_name
			)
			return false
		var marker: Node = spawn_points.get_node_or_null(marker_name)
		if marker != null and not marker is Marker2D:
			push_error("Spawn marker is not a Marker2D: " + marker_name)
			return false
		var marker_position: Array = marker_position_variant
		var px: float = float(marker_position[0])
		var py: float = float(marker_position[1])
		if (
			px < 0.0
			or py < 0.0
			or px >= width * tile_size.x
			or py >= height * tile_size.y
		):
			push_error(
				"Area map marker is outside map bounds: " + marker_name
			)
			return false

	return true


static func _validate_placement(
	placement: Dictionary,
	tile_set: TileSet,
	map_width: int,
	map_height: int,
	layer_name: String,
	index: int
) -> bool:
	var context: String = layer_name + "[" + str(index) + "]"
	var placement_type_variant: Variant = placement.get("type")
	if typeof(placement_type_variant) != TYPE_STRING:
		push_error(context + " is missing a string type.")
		return false
	var placement_type: String = str(placement_type_variant)

	var source_id_variant: Variant = placement.get("source_id")
	if not _is_non_negative_integer(source_id_variant):
		push_error(context + " has an invalid source_id.")
		return false
	var source_id: int = int(float(source_id_variant))
	var atlas_coords_variant: Variant = placement.get("atlas_coords")
	if not _is_integer_pair(atlas_coords_variant):
		push_error(context + " has invalid atlas_coords.")
		return false
	var atlas_values: Array = atlas_coords_variant
	var atlas_coords: Vector2i = Vector2i(
		int(float(atlas_values[0])),
		int(float(atlas_values[1]))
	)
	if not tile_set.has_source(source_id):
		push_error(
			context + " references missing TileSet source_id "
			+ str(source_id)
		)
		return false
	var source: TileSetSource = tile_set.get_source(source_id)
	if not source is TileSetAtlasSource:
		push_error(
			context + " source_id is not an atlas source: "
			+ str(source_id)
		)
		return false
	var atlas_source: TileSetAtlasSource = source as TileSetAtlasSource
	if not atlas_source.has_tile(atlas_coords):
		push_error(
			context
			+ " references missing atlas coordinate "
			+ str(atlas_coords)
			+ " in source "
			+ str(source_id)
		)
		return false

	if placement_type == "rect":
		var position_variant: Variant = placement.get("position")
		var size_variant: Variant = placement.get("size")
		if (
			not _is_integer_pair(position_variant)
			or not _is_positive_integer_pair(size_variant)
		):
			push_error(context + " has invalid rectangle position or size.")
			return false
		var position: Array = position_variant
		var size: Array = size_variant
		var x: int = int(float(position[0]))
		var y: int = int(float(position[1]))
		var rect_width: int = int(float(size[0]))
		var rect_height: int = int(float(size[1]))
		if (
			x < 0
			or y < 0
			or x + rect_width > map_width
			or y + rect_height > map_height
		):
			push_error(context + " rectangle is outside map bounds.")
			return false
		return true

	if placement_type == "cells":
		var cells_variant: Variant = placement.get("cells")
		if not cells_variant is Array:
			push_error(context + " is missing its cells array.")
			return false
		var cells: Array = cells_variant
		for cell_index in range(cells.size()):
			var cell_variant: Variant = cells[cell_index]
			if not _is_integer_pair(cell_variant):
				push_error(
					context
					+ " has invalid cell coordinates at index "
					+ str(cell_index)
				)
				return false
			var cell: Array = cell_variant
			var x: int = int(float(cell[0]))
			var y: int = int(float(cell[1]))
			if x < 0 or y < 0 or x >= map_width or y >= map_height:
				push_error(
					context
					+ " cell is outside map bounds at index "
					+ str(cell_index)
				)
				return false
		return true

	push_error(context + " has unsupported placement type: " + placement_type)
	return false


static func _apply_placement(
	layer: TileMapLayer,
	placement: Dictionary,
	cell_origin: Vector2i
) -> void:
	var source_id: int = int(placement["source_id"])
	var atlas_values: Array = placement["atlas_coords"]
	var atlas_coords: Vector2i = Vector2i(
		int(atlas_values[0]),
		int(atlas_values[1])
	)
	if placement["type"] == "rect":
		var position: Array = placement["position"]
		var size: Array = placement["size"]
		var start_x: int = int(position[0])
		var start_y: int = int(position[1])
		var width: int = int(size[0])
		var height: int = int(size[1])
		for y in range(start_y, start_y + height):
			for x in range(start_x, start_x + width):
				layer.set_cell(
					cell_origin + Vector2i(x, y),
					source_id,
					atlas_coords
				)
		return

	var cells: Array = placement["cells"]
	for cell_variant in cells:
		var cell: Array = cell_variant
		layer.set_cell(
			cell_origin + Vector2i(int(cell[0]), int(cell[1])),
			source_id,
			atlas_coords
		)


static func _is_integer_pair(value: Variant) -> bool:
	if not value is Array:
		return false
	var pair: Array = value
	return (
		pair.size() == 2
		and _is_integer(pair[0])
		and _is_integer(pair[1])
	)


static func _is_positive_integer_pair(value: Variant) -> bool:
	if not _is_integer_pair(value):
		return false
	var pair: Array = value
	return float(pair[0]) > 0.0 and float(pair[1]) > 0.0


static func _is_number_pair(value: Variant) -> bool:
	if not value is Array:
		return false
	var pair: Array = value
	return (
		pair.size() == 2
		and _is_number(pair[0])
		and _is_number(pair[1])
	)


static func _is_positive_integer(value: Variant) -> bool:
	return _is_integer(value) and float(value) > 0.0


static func _is_non_negative_integer(value: Variant) -> bool:
	return _is_integer(value) and float(value) >= 0.0


static func _is_integer(value: Variant) -> bool:
	return _is_number(value) and float(value) == floorf(float(value))


static func _is_number(value: Variant) -> bool:
	var value_type: int = typeof(value)
	return (
		(value_type == TYPE_INT or value_type == TYPE_FLOAT)
		and is_finite(float(value))
	)
