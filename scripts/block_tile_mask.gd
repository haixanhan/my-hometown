extends TileMapLayer
## Only the draw colour changes. The streamed tile IDs and physics polygons stay intact.
var replaced: Dictionary[Vector2i, bool] = {}


func _use_tile_data_runtime_update(coords: Vector2i) -> bool:
	return replaced.has(coords)


func _tile_data_runtime_update(_coords: Vector2i, tile_data: TileData) -> void:
	tile_data.modulate = Color.TRANSPARENT
