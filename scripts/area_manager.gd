extends Node

const AREA_MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const TOWNSCAPE_ART = preload("res://scripts/townscape_art.gd")
const OUTDOOR_DRESSING = preload("res://scripts/outdoor_dressing.gd")
const NEIGHBORHOOD_BLOCK = preload("res://scripts/neighborhood_block.gd")
const ARCHITECTURE = preload("res://scripts/architecture.gd")
const STREET_PROPS = preload("res://scripts/street_props.gd")
const DISTRICT_SCENERY = preload("res://scripts/district_scenery.gd")
const DIVIDERS = preload("res://assets/block/dividers.png")
const AREA_STREET_DETAILS = preload("res://scripts/area_street_details.gd")
const STREET_LIFE = preload("res://scripts/street_life.gd")
const STREET_WEATHER = preload("res://scripts/street_weather.gd")
const AREA_DATA_DIRECTORY: String = "res://data/areas/"
const WORLD_LAYOUT = preload("res://scripts/outdoor_layout.gd")
const CHUNK_CATALOG = preload("res://scripts/chunk_catalog.gd")
const CHUNK_STREAMER = preload("res://scripts/chunk_streamer.gd")
const NPC_STREAMER = preload("res://scripts/npc_streamer.gd")
const INTERIOR_MANAGER = preload("res://scripts/interior_manager.gd")
const WORLD_MAP_DATA = preload("res://scripts/world_map_data.gd")
const WORLD_MAP = preload("res://scripts/ui/world_map.gd")
const DAILY_ROUTINES = preload("res://scripts/daily_routines.gd")
const STREAMING_DEBUG = preload("res://scripts/ui/streaming_debug.gd")
const WORLD_DATA_PATH: String = WORLD_LAYOUT.WORLD_DATA_PATH
const ATMOSPHERE_DATA_PATH := "res://data/world/atmosphere.json"
const ENTITY_REFRESH_SECONDS: float = 0.12
const ALLOWED_AREA_ID_CHARACTERS: String = \
	"abcdefghijklmnopqrstuvwxyz0123456789_-"

@onready var _gameplay_root: Node2D = get_parent() as Node2D
@onready var _ground: TileMapLayer = \
	_gameplay_root.get_node("Environment/Ground") as TileMapLayer
@onready var _roads: TileMapLayer = \
	_gameplay_root.get_node("Environment/Roads") as TileMapLayer
@onready var _buildings: TileMapLayer = \
	_gameplay_root.get_node("Environment/Buildings") as TileMapLayer
@onready var _foreground: TileMapLayer = \
	_gameplay_root.get_node("Environment/Foreground") as TileMapLayer
@onready var _props: TileMapLayer = \
	_gameplay_root.get_node("Props") as TileMapLayer
@onready var _spawn_points: Node2D = \
	_gameplay_root.get_node("SpawnPoints") as Node2D
@onready var _player: CharacterBody2D = \
	_gameplay_root.get_node("Player") as CharacterBody2D
@onready var _camera: Camera2D = \
	_gameplay_root.get_node("Player/Camera2D") as Camera2D
@onready var _boundaries: Node2D = \
	_gameplay_root.get_node("Boundaries") as Node2D
@onready var _lost_cat: Node2D = \
	_gameplay_root.get_node("LostCat") as Node2D
@onready var _screen_ui: Control = \
	_gameplay_root.get_node("UI/ScreenUI") as Control
@onready var _minimap: Control = _screen_ui.get_node("Minimap")
@onready var _shop: Control = _screen_ui.get_node("ShopWindow")
@onready var _interaction: Node = _gameplay_root.get_node("UI/InteractionManager")
@onready var _world_clock: Node = _gameplay_root.get_node("WorldClock")

var _world = WORLD_LAYOUT.new()
var _streamer: Node
var _npcs: Node
var _interiors: Node
var _map_data: WORLD_MAP_DATA
var _entity_refresh_left: float = 0.0
var _last_entity_position: Vector2
var _current_area_id: String = ""
var _region_names: Dictionary = {}
var _walls: Array[Rect2] = []
var _street_details: Node2D
var _street_life: Node2D
var _street_weather: Node2D
var _daily_routines := DAILY_ROUTINES.new()
var _shop_sign: String = ""


func _ready() -> void:
	set_physics_process(false)


func prepare_outdoor_world() -> Dictionary:
	var definition: Dictionary = AREA_MAP_BUILDER.load_area_data(WORLD_DATA_PATH)
	var regions: Variant = definition.get("regions")
	if not regions is Dictionary or regions.is_empty():
		push_error("Outdoor world does not declare any regions.")
		return {}
	var areas: Dictionary = {}
	var npc_ids: Dictionary = {}
	for region: String in regions:
		var area: Dictionary = _load_valid_area(region)
		if area.is_empty():
			return {}
		for npc: Dictionary in area["npcs"]:
			if npc_ids.has(npc["id"]):
				push_error("Duplicate outdoor NPC ID: " + str(npc["id"]))
				return {}
			npc_ids[npc["id"]] = true
		areas[region] = area

	if not _validate_connection_targets(areas):
		return {}
	_world = WORLD_LAYOUT.new()
	if not _world.configure(definition, areas, _ground.tile_set.tile_size):
		push_error("Outdoor world regions or seams are invalid.")
		return {}
	var cat_spawns: int = 0
	for area: Dictionary in areas.values():
		if area["markers"].has("LostCatSpawn"):
			cat_spawns += 1
	if cat_spawns != 1:
		push_error("The outdoor world requires one LostCatSpawn marker.")
		return {}

	var layers: Dictionary = _tile_layers()
	for layer: TileMapLayer in layers.values():
		layer.clear()
	for region: String in areas:
		AREA_MAP_BUILDER.append_area(areas[region], layers, _spawn_points, _world.cells_for(region).position)
	TOWNSCAPE_ART.finish_layers(_ground, _roads, definition["seams"])
	_fill_camera_corners()
	_walls = _world.perimeter_walls()
	if not _validate_world_seams():
		return {}
	return {"definition": definition, "areas": areas, "layout": _world, "layers": layers}


func initialize_world() -> bool:
	var definition: Dictionary = AREA_MAP_BUILDER.load_area_data(WORLD_DATA_PATH)
	var catalog := CHUNK_CATALOG.new()
	if not catalog.open(definition, _ground.tile_set):
		return false
	_world = catalog.layout
	var layers: Dictionary = _tile_layers()
	_streamer = CHUNK_STREAMER.new()
	_streamer.name = "ChunkStreamer"
	add_child(_streamer)
	if not _streamer.configure(catalog, layers, definition, _player, _lost_cat, _camera):
		push_error("Invalid outdoor streaming configuration.")
		return false
	_walls = _world.perimeter_walls()
	_create_perimeter_collisions()
	if not _activate_catalog(catalog.index):
		return false
	var dressing := OUTDOOR_DRESSING.new()
	dressing.name = "OutdoorDressing"
	_ground.get_parent().add_child(dressing)
	_ground.get_parent().move_child(dressing, _roads.get_index() + 1)
	dressing.configure(_world, _ground, _roads)
	var block := NEIGHBORHOOD_BLOCK.new()
	_gameplay_root.add_child(block)
	block.configure(layers, _streamer, _world_clock, _player)
	ARCHITECTURE.new().configure(layers, _world, _streamer, _world_clock)
	DISTRICT_SCENERY.new().configure(layers, _world, _streamer, _world_clock, _street_weather)
	var street_props := STREET_PROPS.new()
	_gameplay_root.add_child(street_props)
	street_props.configure(layers["Props"], _streamer, _player, _street_weather)

	set_camera_bounds(outdoor_bounds())
	_interiors = INTERIOR_MANAGER.new()
	_interiors.name = "Interiors"
	add_child(_interiors)
	_interiors.configure(self, _player, _lost_cat, _camera, _interaction)
	_world_clock.minute_changed.connect(_on_minute_changed)
	_on_minute_changed(_world_clock.get_minutes())
	_map_data = WORLD_MAP_DATA.new()
	var landmarks: Dictionary = _interiors.map_landmarks()
	for entrance: Dictionary in catalog.index["entities"]["entrances"]:
		if entrance["id"] == "landmark":
			var region: String = entrance["region"]
			landmarks["area/" + region] = {"name": _region_names[region], "region": region, "position": _point(entrance["position"])}
	_map_data.configure(_world, catalog.minimap_cells, _region_names, landmarks, _npcs.positions, _lost_cat)
	var map_panel := WORLD_MAP.new()
	map_panel.name = "WorldMap"
	_screen_ui.add_child(map_panel)
	map_panel.configure(_map_data, self, _interaction)
	_minimap.rebuild(_map_data, _player, map_panel)
	return true


func _tile_layers() -> Dictionary:
	return {
		"Ground": _ground, "Roads": _roads, "Buildings": _buildings,
		"Foreground": _foreground, "Props": _props,
	}


func _activate_catalog(index: Dictionary) -> bool:
	var entities: Variant = index.get("entities")
	var routes: Variant = index.get("routes")
	if not entities is Dictionary or not routes is Dictionary:
		push_error("Outdoor chunk index is missing the world entity catalog.")
		return false
	for field: String in ["npcs", "entrances", "markers", "decorations"]:
		if not entities.get(field) is Array:
			push_error("Outdoor entity catalog is missing " + field)
			return false

	var start: Dictionary = {}
	var start_id: String = index["regions"][_world.start_region]["default_entrance"]
	for entrance: Dictionary in entities["entrances"]:
		if entrance["region"] == _world.start_region and entrance["id"] == start_id:
			start = entrance
			break
	var cat_spawn: Dictionary = {}
	for marker: Dictionary in entities["markers"]:
		if marker["id"] == "LostCatSpawn":
			cat_spawn = marker
		var node: Marker2D = _spawn_points.get_node_or_null(marker["id"]) as Marker2D
		if node != null and (marker["region"] == _world.start_region or marker["id"] in ["LostCatSpawn", "BacTuSpawn"]):
			node.position = _point(marker["position"])
	if start.is_empty() or cat_spawn.is_empty():
		push_error("Outdoor entity catalog does not define the starting positions.")
		return false
	_player.global_position = _point(start["position"])
	_player.call("set_facing", start["direction"])
	if not _configure_cat_route(cat_spawn, entities["markers"]):
		return false

	for npc: Dictionary in entities["npcs"]:
		if not _world.has_region(npc["region"]):
			push_error("Invalid NPC in the world entity catalog: " + str(npc["id"]))
			return false
	_npcs = NPC_STREAMER.new()
	_npcs.name = "NpcStreamer"
	add_child(_npcs)
	if not _npcs.configure(entities["npcs"], _gameplay_root, _interaction, _shop, _streamer):
		return false
	for region: String in index["regions"]:
		_region_names[region] = index["regions"][region]["display_name"]

	var details: Dictionary = {"signs": [], "lights": [], "leaves": [], "perches": [], "puddles": [],
		"lanes": [], "pets": []}
	for decoration: Dictionary in entities["decorations"]:
		var kind: String = decoration["kind"]
		if kind == "signs":
			details[kind].append({"position": decoration["position"], "text": decoration["text"]})
		elif details.has(kind):
			details[kind].append(decoration["position"])
	for route_id: String in routes:
		var route: Dictionary = routes[route_id]
		if route["kind"] == "pets":
			details["pets"].append({"id": route_id, "kind": route["animal"], "route": route["points"]})
		elif route["kind"] == "lanes":
			details["lanes"].append({"id": route_id, "points": route["points"]})
	_add_atmosphere_details(details)
	NEIGHBORHOOD_BLOCK.dress_street(details)
	ARCHITECTURE.dress_street(details)
	STREET_PROPS.mount_fixtures(details)
	_initialize_street_systems(details)
	_daily_routines.load_data()
	_npcs.configure_routines(_daily_routines, _world_clock, _street_weather, _npc_route_point_is_walkable)
	_shop.configure_hours(_daily_routines, _world_clock)
	return true


func allows_motion(from: Vector2, to: Vector2, for_camera: bool = false) -> bool:
	if _interiors != null and _interiors.is_inside():
		return _interiors.contains_position(to)
	return _streamer != null and _streamer.allows_motion(from, to, for_camera)


func contains_actor_position(position: Vector2) -> bool:
	if _interiors != null and _interiors.is_inside():
		return _interiors.contains_position(position)
	return not region_at_world_position(position).is_empty()


func teleport_player(destination: Vector2) -> bool:
	if (
		_streamer == null or not destination.is_finite() or region_at_world_position(destination).is_empty()
		or _interiors.is_inside()
		or _interaction.call("is_gameplay_input_locked") or bool(_interaction.get("dialogue_open"))
	):
		return false
	_interaction.call("set_gameplay_input_locked", true)
	_player.velocity = Vector2.ZERO
	var ready: bool = await _streamer.preload_view(destination)
	if ready:
		var collision: CollisionShape2D = _player.get_node("CollisionShape2D")
		var shape: RectangleShape2D = collision.shape as RectangleShape2D
		ready = _is_walkable(destination, Rect2(collision.position - shape.size / 2.0, shape.size))
	if ready:
		_player.global_position = destination
		_reset_camera_to_player()
		_physics_process(0.0)
	_interaction.call("set_gameplay_input_locked", false)
	return ready


func get_current_area_id() -> String:
	return region_at_world_position(_player.global_position)


func region_at_world_position(position: Vector2) -> String:
	return _world.region_at(position)


func has_region(region: String) -> bool:
	return _world.has_region(region)


func region_origin(region: String) -> Vector2:
	return _world.pixel_origin(region)


func region_title(region: String) -> String:
	return _region_names.get(region, region)


func outdoor_bounds() -> Rect2:
	return _world.pixel_bounds()


func set_camera_bounds(bounds: Rect2) -> void:
	_camera.limit_left = int(bounds.position.x)
	_camera.limit_top = int(bounds.position.y)
	_camera.limit_right = int(bounds.end.x)
	_camera.limit_bottom = int(bounds.end.y)
	_reset_camera_to_player()


func preload_outdoor_view(position: Vector2) -> bool:
	return await _streamer.preload_view(position)


func set_indoor_presentation(indoors: bool, keeper: String = "", keeper_position: Vector2 = Vector2.ZERO) -> void:
	_minimap.set_indoors(indoors)
	_world_clock.set_indoors(indoors)
	_street_details.set_outdoors(not indoors)
	_street_weather.set_outdoors(not indoors)
	_street_life.set_process(not indoors)
	_street_life.visible = not indoors
	if indoors:
		_street_life._crowd.clear()
		_street_life.play.clear()
	AudioManager.set_indoors(indoors)
	if indoors:
		_npcs.refresh(_streamer.entity_view())
		if not keeper.is_empty():
			_npcs.place_indoor_keeper(keeper, keeper_position)
	else:
		_npcs.return_indoor_keeper()
		_physics_process(0.0)


func capture_interior_location() -> Dictionary:
	return _interiors.capture_location()


func is_changing_location() -> bool:
	return _interiors.is_transitioning()


func is_player_indoors() -> bool:
	return _interiors.is_inside()


func player_map_position() -> Vector2:
	return _interiors.outdoor_return_position() if is_player_indoors() else _player.global_position


func grocery_position() -> Vector2:
	return _map_data.landmarks["co_hoa_shop"]["position"]


func courier_clear(point: Vector2) -> bool:
	return not region_at_world_position(point).is_empty() and _is_walkable(point, Rect2(-6, -4, 12, 8))


func courier_road(point: Vector2) -> bool:
	var cell: Vector2i = Vector2i((point / 32.0).floor()) - _world.cell_bounds.position
	return _map_data.terrain[cell.y * _world.cell_bounds.size.x + cell.x] in [3, 4]


func set_rest_markers(spots: Dictionary, used: bool) -> void:
	_map_data.rest_spots = spots
	_map_data.rest_used = used


func track_courier(point: Vector2) -> void:
	_map_data.courier = point


func player_map_direction() -> Vector2:
	return WORLD_MAP_DATA.facing_direction(_player.get("last_facing"))


func set_world_map_open(value: bool) -> void:
	_minimap.set_world_map_open(value)
	_world_clock.set_world_map_open(value)


func add_activity_landmark(id: String, title: String, region: String, position: Vector2) -> void:
	var region_landmark: Dictionary = _map_data.landmarks.get("area/" + region, {})
	if region_landmark.get("position", Vector2.INF) == position:
		return
	_map_data.landmarks["activity/" + id] = {"name": title, "region": region, "position": position}


func set_activity_waypoint(position: Vector2, npc_id: String = "") -> bool:
	return _map_data.set_waypoint(position, npc_id)


func active_quest_destination(id: String) -> Vector2:
	for marker: Dictionary in _map_data.quest_markers():
		if marker["id"] == id:
			return marker["position"]
	return Vector2.INF


func set_quest_marker_provider(provider: Callable) -> void:
	_map_data.quest_marker_provider = provider


func refresh_activity_markers() -> void:
	_map_data.changed.emit()


func npc_map_position(id: String) -> Vector2:
	return _npcs.positions.get(id, Vector2.INF)


func quest_rain_active() -> bool:
	return _street_weather.rain_intensity() >= 0.35


func restore_interior_location(data: Dictionary) -> bool:
	return _interiors.restore_location(data)


func load_spawn_terrain() -> bool:
	if not _streamer.bootstrap():
		push_error("Outdoor spawn chunks could not be loaded safely.")
		return false
	return true


func finish_world_start() -> void:
	_map_data.discover(region_at_world_position(player_map_position()))
	if OS.is_debug_build():
		var panel := STREAMING_DEBUG.new()
		panel.name = "StreamingDebug"
		_screen_ui.add_child(panel)
		panel.configure(_streamer, self, _player, _world_clock, _street_weather)
	_reset_camera_to_player()
	_physics_process(0.0)
	set_physics_process(true)
	print("Outdoor world ready. Regions: ", _region_names.keys(),
		", active chunks: ", _streamer.status_counts()["active"], ", bounds: ", _world.pixel_bounds())


func capture_world_state() -> Dictionary:
	return {
		"weather": _street_weather.get_save_data(), "world_changes": {"npcs": _npcs.get_save_data()},
		"world_map": _map_data.capture(),
	}


func restore_world_state(data: Dictionary) -> void:
	if not data["weather"].is_empty():
		_street_weather.restore_save_data(data["weather"], int(data["time_minutes"]))
	_npcs.restore_save_data(data["world_changes"]["npcs"], _world)
	_map_data.restore(data.get("world_map", {}))


func _reset_camera_to_player() -> void:
	_camera.reset_smoothing()
	_camera.force_update_scroll()


func _physics_process(delta: float) -> void:
	if _interiors.is_inside():
		_entity_refresh_left -= delta
		if _entity_refresh_left <= 0.0:
			_entity_refresh_left = ENTITY_REFRESH_SECONDS
			var exterior: String = region_at_world_position(_interiors.outdoor_return_position())
			AudioManager.update_outdoor_sound(exterior, _world_clock.get_minutes(), _street_weather.rain_intensity())
		return
	var current: String = get_current_area_id()
	if not current.is_empty() and current != _current_area_id:
		_current_area_id = current
		_map_data.discover(current)
		_minimap.call("set_area_title", _region_names[current])
	var cat_region: String = region_at_world_position(_lost_cat.global_position)
	if not cat_region.is_empty() and _lost_cat.get("area_id") != cat_region:
		_lost_cat.set("area_id", cat_region)
	_entity_refresh_left -= delta
	if (
		delta == 0.0 or _entity_refresh_left <= 0.0
		or _last_entity_position.distance_squared_to(_player.global_position) > 64.0 * 64.0
	):
		_entity_refresh_left = ENTITY_REFRESH_SECONDS
		_last_entity_position = _player.global_position
		var near: Rect2 = _streamer.entity_view()
		_npcs.refresh(near)
		AudioManager.update_outdoor_sound(current, _world_clock.get_minutes(), _street_weather.rain_intensity())
		var cat_position: Vector2 = _lost_cat.global_position
		var cat_active: bool = bool(_lost_cat.get("is_following")) or bool(_lost_cat.get("pending_follow_after_dialogue"))
		if not cat_active:
			cat_active = near.has_point(cat_position) and _streamer.is_position_active(cat_position)
		_lost_cat.call("set_area_active", cat_active)


func entity_status() -> Dictionary:
	return {
		"npcs": _npcs.status_counts(),
		"street": _street_life.status_counts(),
		"atmosphere": _street_details.effect_counts(),
		"sound_layers": AudioManager.outdoor_sound_layers(),
	}


func _on_minute_changed(minute: int) -> void:
	_npcs.refresh_indoor_activity(minute)
	var status: String = _shop.storefront_status()
	if status != _shop_sign:
		_shop_sign = status
		_interiors.set_door_status("co_hoa_shop", status)
		_interaction.refresh_prompt()


func _npc_route_point_is_walkable(position: Vector2) -> bool:
	return not region_at_world_position(position).is_empty() and _is_walkable(position, Rect2(-5, 2, 10, 8))


func _configure_cat_route(spawn: Dictionary, markers: Array) -> bool:
	var region: String = spawn["region"]
	var points: Dictionary = {}
	for marker: Dictionary in markers:
		if marker["region"] == region and marker["id"].begins_with("LostCatPath"):
			points[marker["id"]] = _point(marker["position"])
	if points.size() < 2:
		push_error("LostCatSpawn requires a route in the same Region.")
		return false
	var route := Curve2D.new()
	route.bake_interval = 2.0
	route.add_point(_point(spawn["position"]))
	var route_ids: Array = points.keys()
	route_ids.sort()
	for id: String in route_ids:
		route.add_point(points[id])
	route.add_point(route.get_point_position(0))
	var collision: CollisionShape2D = _lost_cat.get_node("CollisionShape2D")
	var shape: RectangleShape2D = collision.shape as RectangleShape2D
	var footprint := Rect2(collision.position - shape.size / 2.0, shape.size)
	for point: Vector2 in route.get_baked_points():
		if region_at_world_position(point) != region or not _is_walkable(point, footprint):
			push_error("Lost cat route is blocked at " + str(point))
			return false
	_lost_cat.configure_park_route(region, route)
	return true


func nearest_walkable_position(actor: Node2D, origin: Vector2, region: String) -> Vector2:
	if not origin.is_finite() or not has_region(region):
		return Vector2.INF
	var collision: CollisionShape2D = actor.get_node("CollisionShape2D")
	var shape: RectangleShape2D = collision.shape as RectangleShape2D
	var local_body := Rect2(collision.position - shape.size / 2.0, shape.size)
	if region_at_world_position(origin) == region:
		if _streamer != null and not _streamer.has_geometry(Rect2(origin + local_body.position, local_body.size)):
			return Vector2.INF
		if _is_walkable(origin, local_body):
			return origin

	var cells: Rect2i = _world.cells_for(region)
	# Clamp the reference point before measuring distances to avoid overflow for
	# finite but far-out coordinates in an old or manually edited save.
	origin = origin.clamp(Vector2(cells.position * _world.tile_size), Vector2(cells.end * _world.tile_size))
	var nearest := Vector2.INF
	var nearest_distance: float = INF
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var candidate: Vector2 = _ground.to_global(_ground.map_to_local(Vector2i(x, y)))
			var distance: float = origin.distance_squared_to(candidate)
			if distance < nearest_distance and _is_walkable(candidate, local_body):
				nearest = candidate
				nearest_distance = distance
	return nearest


func _is_walkable(position: Vector2, local_body: Rect2) -> bool:
	var body := Rect2(position + local_body.position, local_body.size)
	for wall: Rect2 in _walls:
		if body.intersects(wall):
			return false
	if _streamer != null and not _streamer.has_geometry(body):
		return false
	var outline := PackedVector2Array([
		body.position, Vector2(body.end.x, body.position.y),
		body.end, Vector2(body.position.x, body.end.y),
	])
	for layer: TileMapLayer in [_ground, _buildings, _props]:
		var first: Vector2i = layer.local_to_map(layer.to_local(body.position))
		var last: Vector2i = layer.local_to_map(layer.to_local(body.end))
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				var cell := Vector2i(x, y)
				var tile: TileData = (
					_streamer.tile_data_at(str(layer.name), cell)
					if _streamer != null else layer.get_cell_tile_data(cell)
				)
				if tile == null:
					continue
				var center: Vector2 = layer.to_global(layer.map_to_local(cell))
				for index in range(tile.get_collision_polygons_count(0)):
					var polygon: PackedVector2Array = tile.get_collision_polygon_points(0, index)
					for point in range(polygon.size()):
						polygon[point] += center
					if not Geometry2D.intersect_polygons(outline, polygon).is_empty():
						return false
	return true


func _validate_world_seams() -> bool:
	for cell: Vector2i in _world.seam_cells():
		var tile: TileData = _roads.get_cell_tile_data(cell)
		if tile == null or tile.get_custom_data("navigation_surface") not in ["road", "walk", "crossing"]:
			push_error("Outdoor seam has no paving at " + str(cell))
			return false
	var collision: CollisionShape2D = _player.get_node("CollisionShape2D")
	var shape: RectangleShape2D = collision.shape as RectangleShape2D
	var footprint := Rect2(collision.position - shape.size / 2.0, shape.size)
	for point: Vector2 in _world.seam_points():
		if not _is_walkable(point, footprint):
			push_error("Outdoor seam is blocked at " + str(point))
			return false
	return true


func _fill_camera_corners() -> void:
	var cells: Rect2i = _world.cell_bounds
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var cell := Vector2i(x, y)
			if _ground.get_cell_source_id(cell) < 0:
				var variant: int = 1 if posmod(x * 17 + y * 29, 11) == 0 else 0
				_ground.set_cell(cell, 0, Vector2i(variant, 0))


func _create_perimeter_collisions() -> void:
	var perimeter := StaticBody2D.new()
	perimeter.name = "OutdoorPerimeter"
	_boundaries.add_child(perimeter)
	for wall: Rect2 in _walls:
		var rectangle := RectangleShape2D.new()
		rectangle.size = wall.size
		var collision := CollisionShape2D.new()
		collision.shape = rectangle
		collision.position = _boundaries.to_local(wall.get_center())
		perimeter.add_child(collision)

	var scenery := Node2D.new()
	scenery.name = "SeamFences"
	# Keep actors visible on both sides, including behind a tall canopy.
	scenery.z_index = -1
	scenery.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scenery.draw.connect(_draw_dividers.bind(scenery))
	_boundaries.add_child(scenery)


func _draw_dividers(scenery: Node2D) -> void:
	# generate_dividers.py packs vertical strips first, then horizontal strips.
	const COLUMN := 96
	const ROW := 104
	const FOOT := 92
	var columns: Array[Rect2] = []
	var rows: Array[Rect2] = []
	for wall: Rect2 in _walls:
		if not _world.is_divider_wall(wall):
			continue
		# The one-pixel overlap at either end belongs to physics only.
		if wall.size.x == 2.0:
			columns.append(wall.grow(-1))
		else:
			rows.append(wall.grow(-1))
	var by_origin := func(a: Rect2, b: Rect2) -> bool: return a.position < b.position
	columns.sort_custom(by_origin)
	rows.sort_custom(by_origin)
	for i in columns.size():
		var size := Vector2(COLUMN, columns[i].size.y)
		var start := scenery.to_local(columns[i].position) - Vector2(COLUMN * 0.5, 0)
		scenery.draw_texture_rect_region(DIVIDERS, Rect2(start, size), Rect2(Vector2(i * COLUMN, 0), size))
	for i in rows.size():
		var size := Vector2(rows[i].size.x, ROW)
		var start := scenery.to_local(rows[i].position) - Vector2(0, FOOT)
		var uv := Vector2(columns.size() * COLUMN, i * ROW)
		scenery.draw_texture_rect_region(DIVIDERS, Rect2(start, size), Rect2(uv, size))


func set_festival_lanterns(lighting: Node2D) -> void:
	_street_details.set_festival_lanterns(lighting)


func _initialize_street_systems(decorations: Dictionary) -> void:
	_street_details = AREA_STREET_DETAILS.new()
	_street_details.z_index = 2
	_gameplay_root.add_child(_street_details)
	_street_life = STREET_LIFE.new()
	_street_life.y_sort_enabled = true
	_gameplay_root.add_child(_street_life)
	_street_weather = STREET_WEATHER.new()
	_street_weather.z_index = 3
	_gameplay_root.add_child(_street_weather)
	_street_details.rebuild(decorations, _world_clock, _street_weather, _roads, _buildings)
	_street_weather.rebuild(decorations, _world_clock, _buildings, _roads, _street_details)
	_street_life.rebuild(decorations, _player, _streamer, _world_clock, _street_weather, _world, _tile_layers())


func _add_atmosphere_details(details: Dictionary) -> void:
	var data: Dictionary = AREA_MAP_BUILDER.load_area_data(ATMOSPHERE_DATA_PATH)
	for field: String in ["fixtures", "steam", "smoke", "fireflies", "drips", "shadows", "visitors", "vendors", "notices"]:
		details[field] = []
	for region: String in data:
		if not _world.has_region(region) or not data[region] is Dictionary:
			continue
		var source: Dictionary = data[region]
		for field: String in ["fixtures", "steam", "smoke", "fireflies", "drips", "shadows", "puddles"]:
			if not source.get(field, []) is Array:
				continue
			for row: Variant in source.get(field, []):
				if not row is Array:
					continue
				# Optional vertical drop places the fitting above its pool of light.
				if field == "fixtures":
					if row.size() not in [3,4] or (row.size() == 4 and typeof(row[3]) not in [TYPE_INT,TYPE_FLOAT]):
						continue
				elif row.size() != (3 if field == "shadows" else 2):
					continue
				var pair: Array = row.slice(1, 3) if field == "fixtures" else row.slice(0, 2)
				var point: Vector2 = _atmosphere_position(region, pair)
				if not point.is_finite():
					continue
				match field:
					"fixtures":
						if row[0] in ["porch", "lantern", "kitchen", "post", "globe"]:
							details[field].append({"kind": row[0], "position": point, "drop": row[3] if row.size() == 4 else 0})
					"shadows":
						if (row[2] is float or row[2] is int) and float(row[2]) >= 3.0 and float(row[2]) <= 40.0:
							details[field].append({"position": point, "width": float(row[2])})
					"puddles":
						details[field].append([point.x, point.y])
					_:
						details[field].append(point)
		var notices: Variant = source.get("notices", [])
		if notices is Array:
			for notice: Variant in notices:
				if not notice is Dictionary or not notice.get("text") is String:
					continue
				var look: Variant = notice.get("look")
				var point: Vector2 = _atmosphere_position(region, notice.get("position"))
				if (
					point.is_finite() and (look is int or look is float)
					and look >= 0 and look <= 2 and look == floorf(look)
					and not notice["text"].strip_edges().is_empty() and notice["text"].length() <= 40
				):
					details["notices"].append({"position": point, "text": notice["text"], "look": int(look)})
		var vendors: Variant = source.get("vendors", [])
		if vendors is Array:
			for route: Variant in vendors:
				var path: Array[Vector2] = _atmosphere_route(region, route)
				if not path.is_empty():
					details["vendors"].append(path)
		if not source.get("visitors", []) is Array:
			continue
		for visitor: Variant in source.get("visitors", []):
			if not visitor is Dictionary or not visitor.get("path") is Array:
				continue
			var path: Array[Vector2] = _atmosphere_route(region, visitor["path"])
			if not path.is_empty():
				details["visitors"].append({"path": path, "hours": visitor.get("hours"), "look": visitor.get("look")})


func _atmosphere_route(region: String, route: Variant) -> Array[Vector2]:
	var path: Array[Vector2] = []
	if not route is Array or route.size() < 2:
		return path
	for pair: Variant in route:
		var point: Vector2 = _atmosphere_position(region, pair)
		if not point.is_finite():
			return []
		path.append(point)
	return path


func _atmosphere_position(region: String, pair: Variant) -> Vector2:
	if not pair is Array or pair.size() != 2:
		return Vector2.INF
	for number: Variant in pair:
		if not (number is float or number is int) or not is_finite(float(number)) or absf(float(number)) > 100_000.0:
			return Vector2.INF
	var point: Vector2 = _world.pixel_origin(region) + _point(pair)
	return point if _world.region_at(point) == region else Vector2.INF


func _point(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))


func _load_valid_area(area_id: String) -> Dictionary:
	if area_id.is_empty():
		push_error("Area ID cannot be empty.")
		return {}
	for character in area_id.to_lower():
		if not ALLOWED_AREA_ID_CHARACTERS.contains(character):
			push_error("Area ID contains an invalid character: " + area_id)
			return {}

	var area_data: Dictionary = AREA_MAP_BUILDER.load_area_data(
		AREA_DATA_DIRECTORY + area_id + ".json"
	)
	if area_data.is_empty():
		return {}
	if str(area_data.get("id", "")) != area_id:
		push_error("Area data ID does not match its filename: " + area_id)
		return {}

	if not AREA_MAP_BUILDER.validate_area_data(
		area_data,
		_ground,
		_roads,
		_buildings,
		_foreground,
		_props,
		_spawn_points
	):
		return {}
	if not _validate_area_control_data(area_data):
		return {}
	var size: Dictionary = area_data["map_size"]
	var span := Vector2(float(size["width"]), float(size["height"])) * Vector2(_ground.tile_set.tile_size)
	if not _validate_street_details(area_data.get("decorations", {}), Rect2(Vector2.ZERO, span)):
		push_error("Invalid street decorations in area: " + area_id)
		return {}

	return area_data


func _validate_street_details(value: Variant, bounds: Rect2) -> bool:
	if not value is Dictionary:
		return false
	var signs: Variant = value.get("signs", [])
	var lights: Variant = value.get("lights", [])
	if not signs is Array or not lights is Array:
		return false
	for sign: Variant in signs:
		if (
			not sign is Dictionary
			or not sign.get("text") is String
			or not _is_local_point(sign.get("position"), bounds)
		):
			return false
	for point: Variant in lights:
		if not _is_local_point(point, bounds):
			return false
	for field: String in ["leaves", "perches", "puddles", "pets", "lanes"]:
		if not value.get(field, []) is Array:
			return false
	for field: String in ["leaves", "perches", "puddles"]:
		for point: Variant in value.get(field, []):
			if not _is_local_point(point, bounds):
				return false
	for pet: Variant in value.get("pets", []):
		if (
			not pet is Dictionary
			or pet.get("kind") not in ["dog", "cat", "buffalo", "cow"]
			or not pet.get("route") is Array
			or pet["route"].size() < 2
		):
			return false
		for point: Variant in pet["route"]:
			if not _is_local_point(point, bounds):
				return false
	for lane: Variant in value.get("lanes", []):
		if not lane is Array or lane.size() < 2:
			return false
		for index in range(lane.size()):
			if not _is_number_pair(lane[index]) or (index > 0 and lane[index - 1] == lane[index]):
				return false
	return true


func _is_local_point(value: Variant, bounds: Rect2) -> bool:
	return _is_number_pair(value) and bounds.has_point(_point(value))


func _validate_area_control_data(area_data: Dictionary) -> bool:
	var map_size: Dictionary = area_data["map_size"]
	var tile_size: Vector2i = _ground.tile_set.tile_size
	var map_width: float = float(map_size["width"] * tile_size.x)
	var map_height: float = float(map_size["height"] * tile_size.y)

	var entrances_variant: Variant = area_data.get("entrances")
	if not entrances_variant is Dictionary:
		push_error("Area data requires at least one entrance.")
		return false
	var entrances: Dictionary = entrances_variant
	if entrances.is_empty():
		push_error("Area data requires at least one entrance.")
		return false
	var default_entrance_variant: Variant = area_data.get("default_entrance")
	if (
		typeof(default_entrance_variant) != TYPE_STRING
		or not entrances.has(default_entrance_variant)
	):
		push_error("Area data default_entrance does not identify an entrance.")
		return false

	for entrance_id_variant in entrances:
		if typeof(entrance_id_variant) != TYPE_STRING:
			push_error("Area entrance IDs must be strings.")
			return false
		var entrance_id: String = str(entrance_id_variant)
		var entrance_variant: Variant = entrances[entrance_id_variant]
		if not entrance_variant is Dictionary:
			push_error("Area entrance must be an object: " + entrance_id)
			return false
		var entrance: Dictionary = entrance_variant
		var position: Variant = entrance.get("position")
		var direction: Variant = entrance.get("direction")
		if not _is_local_point(position, Rect2(0, 0, map_width, map_height)):
			push_error("Area entrance has invalid position: " + entrance_id)
			return false
		if not _is_valid_direction(direction):
			push_error("Area entrance has invalid direction: " + entrance_id)
			return false

	var boundaries_variant: Variant = area_data.get("boundaries")
	if not boundaries_variant is Dictionary:
		push_error("Area data requires a boundaries object.")
		return false
	var boundaries: Dictionary = boundaries_variant
	var thickness: Variant = boundaries.get("thickness")
	if not _is_number_value(thickness) or float(thickness) <= 0.0:
		push_error("Area boundary thickness must be a positive number.")
		return false
	for boundary_name in ["top", "bottom", "left", "right"]:
		if typeof(boundaries.get(boundary_name)) != TYPE_BOOL:
			push_error(
				"Area boundary flag must be boolean: " + boundary_name
			)
			return false

	var npcs_variant: Variant = area_data.get("npcs")
	if not npcs_variant is Array:
		push_error("Area data requires an NPC roster array.")
		return false
	var markers: Dictionary = area_data["markers"]
	var npc_ids: Dictionary = {}
	for npc_variant in npcs_variant:
		if not npc_variant is Dictionary:
			push_error("Area NPC entries must be objects.")
			return false
		var npc: Dictionary = npc_variant
		var id_variant: Variant = npc.get("id")
		if typeof(id_variant) != TYPE_STRING or str(id_variant).is_empty():
			push_error("Area NPC entry is missing a valid id.")
			return false
		var npc_id: String = str(id_variant)
		for character in npc_id.to_lower():
			if not ALLOWED_AREA_ID_CHARACTERS.contains(character):
				push_error("Area NPC id contains an invalid character: " + npc_id)
				return false
		if npc_ids.has(npc_id):
			push_error("Area NPC id is repeated: " + npc_id)
			return false
		npc_ids[npc_id] = true

		var position_variant: Variant = npc.get("position")
		var marker_variant: Variant = npc.get("marker")
		if npc.has("position"):
			if not _is_local_point(position_variant, Rect2(0, 0, map_width, map_height)) or npc.has("marker"):
				push_error(
					"Area NPC must define one valid position or marker: "
					+ npc_id
				)
				return false
		elif typeof(marker_variant) == TYPE_STRING:
			if not markers.has(marker_variant):
				push_error(
					"Area NPC references a missing marker: " + npc_id
				)
				return false
			var offset_variant: Variant = npc.get("offset", [0, 0])
			if not _is_number_pair(offset_variant):
				push_error("Area NPC has an invalid offset: " + npc_id)
				return false
		else:
			push_error(
				"Area NPC requires a position or marker: " + npc_id
			)
			return false

		var existing_actor: Node = \
			_gameplay_root.get_node_or_null(NodePath(npc_id))
		if existing_actor != null and not existing_actor is Node2D:
			push_error("Area NPC node must inherit Node2D: " + npc_id)
			return false
		if existing_actor == null:
			var scene_path_variant: Variant = npc.get("scene_path")
			if typeof(scene_path_variant) != TYPE_STRING:
				push_error(
					"Area NPC has no scene node or scene_path: " + npc_id
				)
				return false
			var packed_scene: Resource = ResourceLoader.load(
				str(scene_path_variant)
			)
			if not packed_scene is PackedScene:
				push_error(
					"Area NPC scene_path is not a PackedScene: " + npc_id
				)
				return false
			var scene_instance: Node = \
				(packed_scene as PackedScene).instantiate()
			if scene_instance == null:
				push_error("Area NPC scene could not be instantiated: " + npc_id)
				return false
			if not scene_instance is Node2D:
				scene_instance.free()
				push_error("Area NPC scene root must be Node2D: " + npc_id)
				return false
			scene_instance.free()

	return _validate_area_connections(area_data, map_width, map_height)


func _validate_area_connections(
	area_data: Dictionary,
	map_width: float,
	map_height: float
) -> bool:
	var connections_variant: Variant = area_data.get("connections", [])
	if not connections_variant is Array:
		push_error("Area connections must be an array.")
		return false

	var connection_ids: Dictionary = {}
	for connection_variant in connections_variant:
		if not connection_variant is Dictionary:
			push_error("Area connection entries must be objects.")
			return false
		var connection: Dictionary = connection_variant
		var id_variant: Variant = connection.get("id")
		var target_area_variant: Variant = connection.get("target_area")
		var target_entrance_variant: Variant = connection.get(
			"target_entrance"
		)
		if (
			typeof(id_variant) != TYPE_STRING
			or str(id_variant).is_empty()
			or typeof(target_area_variant) != TYPE_STRING
			or str(target_area_variant).is_empty()
			or typeof(target_entrance_variant) != TYPE_STRING
			or str(target_entrance_variant).is_empty()
		):
			push_error(
				"Area connection requires an id, target_area, and "
				+ "target_entrance."
			)
			return false

		var connection_id: String = str(id_variant)
		var target_area_id: String = str(target_area_variant)
		var target_entrance_id: String = str(target_entrance_variant)
		for character in connection_id.to_lower():
			if not ALLOWED_AREA_ID_CHARACTERS.contains(character):
				push_error(
					"Area connection id contains an invalid character: "
					+ connection_id
				)
				return false
		for character in target_area_id.to_lower():
			if not ALLOWED_AREA_ID_CHARACTERS.contains(character):
				push_error(
					"Area connection target area is invalid: "
					+ target_area_id
				)
				return false
		for character in target_entrance_id.to_lower():
			if not ALLOWED_AREA_ID_CHARACTERS.contains(character):
				push_error(
					"Area connection target entrance is invalid: "
					+ target_entrance_id
				)
				return false
		if connection_ids.has(connection_id):
			push_error("Area connection id is repeated: " + connection_id)
			return false
		connection_ids[connection_id] = true

		var position_variant: Variant = connection.get("position")
		var size_variant: Variant = connection.get("size")
		if (
			not _is_number_pair(position_variant)
			or not _is_positive_integer_pair(size_variant)
		):
			push_error(
				"Area connection has invalid position or size: "
				+ connection_id
			)
			return false
		var position: Array = position_variant
		var size: Array = size_variant
		var half_width: float = float(size[0]) / 2.0
		var half_height: float = float(size[1]) / 2.0
		if (
			float(position[0]) - half_width < 0.0
			or float(position[1]) - half_height < 0.0
			or float(position[0]) + half_width > map_width
			or float(position[1]) + half_height > map_height
		):
			push_error(
				"Area connection is outside map bounds: " + connection_id
			)
			return false

	return true


func _validate_connection_targets(areas: Dictionary) -> bool:
	for region: String in areas:
		for connection: Dictionary in areas[region].get("connections", []):
			var target: String = connection["target_area"]
			if not areas.has(target) or not areas[target]["entrances"].has(connection["target_entrance"]):
				push_error("Outdoor connection has an unknown target: " + region + "/" + str(connection["id"]))
				return false
	return true


func _is_number_pair(value: Variant) -> bool:
	if not value is Array:
		return false
	var pair: Array = value
	return (
		pair.size() == 2
		and _is_number_value(pair[0])
		and _is_number_value(pair[1])
	)


func _is_positive_integer_pair(value: Variant) -> bool:
	if not value is Array:
		return false
	var pair: Array = value
	return (
		pair.size() == 2
		and _is_positive_integer(pair[0])
		and _is_positive_integer(pair[1])
	)


func _is_positive_integer(value: Variant) -> bool:
	return (
		_is_number_value(value)
		and float(value) > 0.0
		and float(value) == floorf(float(value))
	)


func _is_number_value(value: Variant) -> bool:
	var value_type: int = typeof(value)
	return (
		(value_type == TYPE_INT or value_type == TYPE_FLOAT)
		and is_finite(float(value))
	)


func _is_valid_direction(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	return ["up", "down", "left", "right"].has(str(value))
