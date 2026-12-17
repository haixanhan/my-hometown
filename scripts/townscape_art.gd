extends RefCounted

const SOURCE := 8
const EDGES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]


static func finish_layers(ground: TileMapLayer, roads: TileMapLayer, seams: Array) -> void:
	_vary_materials(ground)
	_vary_materials(roads)
	for seam: Dictionary in seams:
		_join_surfaces(roads, Vector2i(int(seam["edge"][0][0]), int(seam["edge"][0][1])),
			Vector2i(int(seam["edge"][1][0]), int(seam["edge"][1][1])))


static func _vary_materials(layer: TileMapLayer) -> void:
	for cell: Vector2i in layer.get_used_cells_by_id(SOURCE):
		var tile: Vector2i = layer.get_cell_atlas_coords(cell)
		if tile.y >= 2 or tile.x % 3 != 0:
			continue
		var sample: int = posmod((cell.x * 17) ^ (cell.y * 29) ^ (tile.x * 11 + tile.y), 23)
		if sample < 6:
			layer.set_cell(cell, SOURCE, tile + Vector2i(1 if sample < 4 else 2, 0))


static func _join_surfaces(roads: TileMapLayer, start: Vector2i, end: Vector2i) -> void:
	# The matching edges are world tile-lines between two paved cells.
	var vertical: bool = start.x == end.x
	var tangent: Vector2i = Vector2i.DOWN if vertical else Vector2i.RIGHT
	var across: Vector2i = Vector2i.RIGHT if vertical else Vector2i.DOWN
	var first := Vector2i(mini(start.x, end.x), mini(start.y, end.y))
	var length: int = absi(end.y - start.y) if vertical else absi(end.x - start.x)
	for index in range(length):
		var cursor: Vector2i = first + tangent * index
		var before: Vector2i = cursor - across
		var before_surface: String = _surface(roads, before)
		var after_surface: String = _surface(roads, cursor)
		if before_surface == "road" and after_surface == "walk":
			roads.set_cell(before, SOURCE, Vector2i(EDGES.find(across), 2))
		elif before_surface == "walk" and after_surface == "road":
			roads.set_cell(cursor, SOURCE, Vector2i(EDGES.find(-across), 2))


static func _surface(layer: TileMapLayer, cell: Vector2i) -> String:
	var tile: TileData = layer.get_cell_tile_data(cell)
	return str(tile.get_custom_data("navigation_surface")) if tile != null else ""
