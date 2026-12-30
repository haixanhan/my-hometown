extends RefCounted

signal changed

const LAYOUT = preload("res://scripts/outdoor_layout.gd")
const SURFACES: Array[Color] = [
	Color("#394c46"), Color("#305a4d"), Color("#879d89"),
	Color("#a8aea5"), Color("#f0d69f"), Color("#775f51"), Color("#4d859b"),
]
const QUEST_IDS: Array[String] = ["deliver_bread", "find_lost_cat", "buy_fish_sauce"]

var texture: ImageTexture
var bounds: Rect2
var tile_size: Vector2i
var regions: Dictionary = {}
var landmarks: Dictionary
var rest_spots: Dictionary = {}
var rest_used := false
var courier := Vector2.INF
var terrain: PackedByteArray
var junctions: Array[Vector2]
var npc_positions: Dictionary
var _waypoint_npc := ""
var waypoint: Vector2 = Vector2.INF:
	get:
		return npc_positions.get(_waypoint_npc, waypoint) if not _waypoint_npc.is_empty() else waypoint
var minimap_visible: bool = true
var quest_marker_provider: Callable
var _discovered: Dictionary = {}
var _layout: LAYOUT
var _cat: Node2D


func configure(
	layout: LAYOUT, cells: PackedByteArray, region_names: Dictionary,
	places: Dictionary, npcs: Dictionary, cat: Node2D
) -> void:
	_layout = layout
	terrain = cells
	_cat = cat
	bounds = layout.pixel_bounds()
	tile_size = layout.tile_size
	junctions = layout.junctions
	landmarks = places
	npc_positions = npcs
	for id: String in region_names:
		var rect: Rect2i = layout.cells_for(id)
		regions[id] = {
			"name": region_names[id],
			"bounds": Rect2(Vector2(rect.position * tile_size), Vector2(rect.size * tile_size))
		}
	var size: Vector2i = layout.cell_bounds.size
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for y in range(size.y):
		for x in range(size.x):
			image.set_pixel(x, y, SURFACES[cells[y * size.x + x]])
	texture = ImageTexture.create_from_image(image)


func region_at(position: Vector2) -> String:
	return _layout.region_at(position)


static func facing_direction(facing: StringName) -> Vector2:
	match facing:
		&"up": return Vector2.UP
		&"left": return Vector2.LEFT
		&"right": return Vector2.RIGHT
	return Vector2.DOWN


static func landmark_kind(id: String) -> String:
	return "door" if not id.contains("/") else "site"


func discover(id: String) -> void:
	if regions.has(id) and not _discovered.has(id):
		_discovered[id] = true
		changed.emit()


func is_discovered(id: String) -> bool:
	return _discovered.has(id)


func set_waypoint(position: Vector2, npc_id: String = "") -> bool:
	if region_at(position).is_empty():
		return false
	if waypoint != position or _waypoint_npc != npc_id:
		_waypoint_npc = npc_id if npc_positions.has(npc_id) else ""
		waypoint = position
		changed.emit()
	return true


func clear_waypoint() -> void:
	if waypoint.is_finite():
		_waypoint_npc = ""
		waypoint = Vector2.INF
		changed.emit()


func toggle_minimap() -> void:
	minimap_visible = not minimap_visible
	changed.emit()


func capture() -> Dictionary:
	var visited: Array = _discovered.keys()
	visited.sort()
	var result: Dictionary = {"discovered_regions": visited, "minimap_visible": minimap_visible}
	if waypoint.is_finite():
		result["waypoint"] = {"x": waypoint.x, "y": waypoint.y}
		if not _waypoint_npc.is_empty():
			result["waypoint_npc"] = _waypoint_npc
	return result


func restore(data: Dictionary) -> void:
	_discovered.clear()
	for id: String in data.get("discovered_regions", []):
		if regions.has(id):
			_discovered[id] = true
	minimap_visible = data.get("minimap_visible", true)
	_waypoint_npc = ""
	waypoint = Vector2.INF
	if data.has("waypoint"):
		var saved: Dictionary = data["waypoint"]
		var point := Vector2(saved["x"], saved["y"])
		if not region_at(point).is_empty():
			waypoint = point
			var id: Variant = data.get("waypoint_npc")
			if id is String and npc_positions.has(id):
				_waypoint_npc = id
	changed.emit()


func quest_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	var story: Dictionary = QuestManager.story.current() if QuestManager.story != null and QuestManager.story.tracked else {}
	for id: String in QUEST_IDS:
		var status: int = QuestManager.get_quest_status(id)
		if status not in [QuestManager.QuestStatus.ACTIVE, QuestManager.QuestStatus.READY_TO_COMPLETE]:
			continue
		var position: Vector2 = _quest_position(id, status)
		if not region_at(position).is_empty():
			markers.append({"id": id, "position": position, "tracked": story.get("legacy") == id})
	if quest_marker_provider.is_valid():
		var marker: Dictionary = quest_marker_provider.call()
		if not marker.is_empty():
			marker["tracked"] = true
			markers.append(marker)
	return markers


func primary_quest_position(markers: Array[Dictionary], origin: Vector2) -> Vector2:
	var chosen: Vector2 = Vector2.INF
	var latest: String = QuestManager.get_latest_active_quest_id()
	var latest_position: Vector2 = Vector2.INF
	var distance: float = INF
	for marker: Dictionary in markers:
		var position: Vector2 = marker["position"]
		if marker.get("tracked", false):
			return position
		if marker["id"] == latest:
			latest_position = position
		var gap: float = origin.distance_squared_to(position)
		if gap < distance:
			distance = gap
			chosen = position
	return latest_position if latest_position.is_finite() else chosen


func _quest_position(id: String, status: int) -> Vector2:
	var npc: String
	match id:
		"deliver_bread":
			npc = "NPC_KhachHang" if status == QuestManager.QuestStatus.ACTIVE else "NPC_CoLan"
		"find_lost_cat":
			if status == QuestManager.QuestStatus.ACTIVE and QuestManager.get_objective_progress(id) == "not_found":
				return _cat.global_position
			npc = "NPC_BacTu"
		"buy_fish_sauce":
			if status == QuestManager.QuestStatus.ACTIVE and QuestManager.get_objective_progress(id) == "need_fish_sauce":
				if landmarks.has("co_hoa_shop"):
					return landmarks["co_hoa_shop"]["position"]
				npc = "NPC_CoHoa"
			else:
				npc = "NPC_BaSau"
	return npc_positions.get(npc, Vector2.INF)
