extends SceneTree

const LAYOUT = preload("res://scripts/outdoor_layout.gd")
const COMPILER = preload("res://scripts/world_chunk_compiler.gd")
const OUTPUT: String = "res://data/world/chunks/"
var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/neighborhood_gameplay.tscn")
	var scene: Node = packed.instantiate()
	scene.set_script(null)
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(scene)
	var prepared: Dictionary = scene.get_node("AreaManager").prepare_outdoor_world()
	if prepared.is_empty():
		_check(false, "could not prepare world")
	else:
		_check_manifest(prepared)
		_check_schema_rejection(prepared)
	scene.free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("World chunk smoke complete. Failures: ", _failures)
	quit(int(_failures > 0))


func _check_manifest(prepared: Dictionary) -> void:
	var compiler := COMPILER.new()
	var files: Dictionary = compiler.compile(prepared)
	_check(not files.is_empty() and files == compiler.compile(prepared), "deterministic compiler output")
	var index: Dictionary = files[COMPILER.INDEX_FILE]
	_check(index["chunks"].size() == 15 and index["routes"].size() == 18, "chunk and route counts")
	_check(files["chunk_-2_-1.json"]["regions"] == ["canh_dong"], "westward negative chunk keeps its explicit Region owner")
	_check(files["chunk_1_0.json"]["regions"] == ["ben_xe", "cho", "neighborhood"], "chunk may contain three Regions")
	_check(files["chunk_1_-1.json"]["origin_tile"] == [32.0, -32.0], "negative chunk rounds down")

	var seen: Dictionary = {}
	var layers: Dictionary = prepared["layers"]
	for layer_name: String in layers:
		seen[layer_name] = {}
	var npcs: Dictionary = {}
	var route_ids: Dictionary = {}
	var layout: RefCounted = prepared["layout"]
	for entry: Dictionary in index["chunks"]:
		var filename: String = entry["file"]
		var chunk: Dictionary = files[filename]
		var disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(OUTPUT + filename))
		_check(disk == JSON.parse_string(JSON.stringify(chunk)), "generated file differs on disk: " + filename)
		var coord := Vector2i(int(entry["coord"][0]), int(entry["coord"][1]))
		for layer_name: String in layers:
			var layer: TileMapLayer = layers[layer_name]
			for row: Array in chunk["layers"][layer_name]:
				var local := Vector2i(int(row[0]), int(row[1]))
				var cell: Vector2i = coord * layout.chunk_size + local
				_check(layout.chunk_for_cell(cell) == coord, "tile outside owning chunk at " + str(cell))
				_check(not seen[layer_name].has(cell), "duplicate tile at " + str(cell))
				seen[layer_name][cell] = true
				var atlas := Vector2i(int(row[3]), int(row[4]))
				_check(
					layer.get_cell_source_id(cell) == row[2]
					and layer.get_cell_atlas_coords(cell) == atlas
					and layer.get_cell_alternative_tile(cell) == row[5],
					"tile differs from gameplay at " + layer_name + " " + str(cell)
				)
		for npc: Dictionary in chunk["npcs"]:
			_check(not npcs.has(npc["id"]), "duplicate NPC record")
			npcs[npc["id"]] = npc
		for route: String in chunk["route_ids"]:
			_check(index["routes"].has(route), "unknown route reference")
			route_ids[route] = true
	for name: String in layers:
		_check(seen[name].size() == layers[name].get_used_cells().size(), "incomplete layer " + name)
	_check(npcs.size() == 8, "NPC count")
	_check(npcs["NPC_CoLan"]["anchor"] == [112.0, 192.0], "Cô Lan uses her marker as chunk owner")
	_check(npcs["NPC_CoLan"]["position"] == [-66.0, 51.0], "Cô Lan keeps her legacy scene transform")
	_check(npcs["NPC_CoMai"]["position"] == [1712.0, 134.0], "market Region offset is applied")
	_check(route_ids.size() == index["routes"].size(), "all routes referenced")
	_check(
		"neighborhood/lanes/0" in files["chunk_0_0.json"]["route_ids"]
		and "neighborhood/lanes/0" in files["chunk_1_0.json"]["route_ids"],
		"cross-chunk route references point to one global record"
	)
	_check_market_junction(index, layers, layout)
	_check_townscape(index, layers, layout)


func _check_townscape(index: Dictionary, layers: Dictionary, layout: RefCounted) -> void:
	var roads: TileMapLayer = layers["Roads"]
	var props: TileMapLayer = layers["Props"]
	var buildings: TileMapLayer = layers["Buildings"]
	var roofs: TileMapLayer = layers["Foreground"]
	var bounds: Rect2i = layout.cell_bounds
	var minimap: PackedByteArray = Marshalls.base64_to_raw(index["minimap"])
	var materials: Dictionary = {}
	for id: String in index["regions"]:
		var region: Rect2i = layout.cells_for(id)
		var ground: TileMapLayer = layers["Ground"]
		var features: int = 0
		for layer: TileMapLayer in [ground, roads, props, buildings, roofs]:
			for cell: Vector2i in layer.get_used_cells_by_id(8):
				if region.has_point(cell):
					features += 1
		_check(features > 0, "townscape is present in " + id)
	for cell: Vector2i in roads.get_used_cells_by_id(8):
		var tile: Vector2i = roads.get_cell_atlas_coords(cell)
		if tile.y < 2:
			materials[tile] = true
		if tile.y == 2:
			var local: Vector2i = cell - bounds.position
			_check(minimap[local.y * bounds.size.x + local.x] == 3, "road transition retains road map class at " + str(cell))
	_check(materials.size() >= 12, "base materials and restrained variants are compiled")
	for cell: Vector2i in [Vector2i(-24, 0), Vector2i(-23, 0), Vector2i(-14, 31),
			Vector2i(-13, 31), Vector2i(0, -12), Vector2i(0, -11)]:
		_check(roads.get_cell_source_id(cell) == 8 and roads.get_cell_atlas_coords(cell).y == 2, "mixed seam uses a material transition at " + str(cell))
	var tea: TileData = props.get_cell_tile_data(Vector2i(13, 17))
	var awning: TileData = roofs.get_cell_tile_data(Vector2i(15, 9))
	for col in [41,42,45,46]:
		for row in [15,17]:
			var table: TileData = props.get_cell_tile_data(Vector2i(col,row))
			_check(table != null and table.get_collision_polygons_count(0) == 1, "Permanent phở table footprint")
	var wall: TileData = buildings.get_cell_tile_data(Vector2i(3, 15))
	_check(tea != null and tea.get_collision_polygons_count(0) == 1 and tea.y_sort_origin == 14,
		"courtyard table has foot collision and a ground-level sort anchor")
	_check(awning != null and awning.get_collision_polygons_count(0) == 0, "awning is a drawn overhang")
	_check(wall != null and wall.get_collision_polygons_count(0) == 1, "townhouse keeps the wall footprint")


func _check_market_junction(index: Dictionary, layers: Dictionary, layout: RefCounted) -> void:
	var roads: TileMapLayer = layers["Roads"]
	var props: TileMapLayer = layers["Props"]
	var bounds: Rect2i = layout.cell_bounds
	var map: PackedByteArray = Marshalls.base64_to_raw(index["minimap"])
	for row in range(6, 10):
		for column in range(47, 49):
			var cell := Vector2i(column, row)
			var local: Vector2i = cell - bounds.position
			var expected: int = 3 if row in [7, 8] else 2
			_check(map[local.y * bounds.size.x + local.x] == expected, "market seam surface and minimap at " + str(cell))
	for cell: Vector2i in [Vector2i(53, 7), Vector2i(53, 8), Vector2i(57, 5), Vector2i(58, 5)]:
		var tile: TileData = roads.get_cell_tile_data(cell)
		_check(tile != null and tile.get_custom_data("navigation_surface") == "crossing", "market crosswalk at " + str(cell))
	var storefront: bool = index["entities"]["entrances"].any(func(entry: Dictionary) -> bool:
		return entry["region"] == "cho" and entry["id"] == "landmark"
	)
	_check(storefront, "market gate is a world map landmark")
	for id: String in ["neighborhood/lanes/0", "neighborhood/lanes/1"]:
		var route: Array = index["routes"][id]["points"]
		_check(route.size() > 2, "traffic follows the market bend")
		for point_index in range(1, route.size()):
			var from := Vector2(route[point_index - 1][0], route[point_index - 1][1])
			var to := Vector2(route[point_index][0], route[point_index][1])
			var samples: int = ceili(from.distance_to(to) / 8.0)
			for sample in range(samples + 1):
				var position: Vector2 = from.lerp(to, float(sample) / samples)
				if position.x < 1536.0:
					continue
				var cell: Vector2i = roads.local_to_map(position)
				var tile: TileData = roads.get_cell_tile_data(cell)
				var prop: TileData = props.get_cell_tile_data(cell)
				_check(tile != null and tile.get_custom_data("navigation_surface") in ["road", "crossing"], "vehicle drives on paving intended for traffic at " + str(cell))
				_check(prop == null or prop.get_collision_polygons_count(0) == 0, "vehicle lane is clear of solid props at " + str(cell))


func _check_schema_rejection(prepared: Dictionary) -> void:
	var original: Dictionary = prepared["definition"]
	var areas: Dictionary = prepared["areas"]
	var tile_size: Vector2i = prepared["layout"].tile_size
	var invalid: Dictionary = original.duplicate(true)
	invalid.erase("schema_version")
	_check(not LAYOUT.new().configure(invalid, areas, tile_size), "missing schema version is rejected")
	invalid = original.duplicate(true)
	invalid["chunk_size"] = 1.5
	_check(not LAYOUT.new().configure(invalid, areas, tile_size), "fractional chunk size is rejected")
	invalid = original.duplicate(true)
	invalid["regions"]["cho"]["origin"] = [47, -3]
	_check(not LAYOUT.new().configure(invalid, areas, tile_size), "overlapping Region is rejected")
	invalid = original.duplicate(true)
	invalid["seams"][0]["regions"][1] = "missing"
	_check(not LAYOUT.new().configure(invalid, areas, tile_size), "unknown seam Region is rejected")
	invalid = original.duplicate(true)
	invalid["seams"][0]["edge"] = [[48, 28], [48, 33]]
	_check(not LAYOUT.new().configure(invalid, areas, tile_size), "seam outside the shared edge is rejected")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("World chunks: " + message)
