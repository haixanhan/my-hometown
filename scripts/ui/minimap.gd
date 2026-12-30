extends Control

const MAP_SHADER: Shader = preload("res://scripts/ui/minimap.gdshader")
const MAP_DATA = preload("res://scripts/world_map_data.gd")
const SYMBOLS = preload("res://scripts/ui/map_symbols.gd")
const FACE_SIZE: float = 84.0
const CENTER := Vector2(46.0, 45.0)
const MAP_RADIUS: float = FACE_SIZE / 2.0
const WORLD_SPAN: float = 490.0
const SCALE: float = FACE_SIZE / WORLD_SPAN
const COMPASS: Texture2D = preload("res://assets/ui/neighborhood/compass.png")
const SHADOW := Color("#1c292b")
const NPC_COLOR := Color("#91b8a6")
const REFRESH_INTERVAL := 1.0 / 30.0

@onready var _screen_ui: Node = get_parent()
@onready var _dialogue: Node = _screen_ui.get_parent()
@onready var _shop: Control = _screen_ui.get_node("ShopWindow")
@onready var _interaction: Node = _dialogue.get_node("InteractionManager")

var _face: ColorRect
var _overlay: Node2D
var _material: ShaderMaterial
var _player: Node2D
var _size_pixels: Vector2
var _origin_pixels: Vector2
var _entrances: Array[Vector2] = []
var _npcs: Dictionary = {}
var _area_title: String = ""
var _indoors: bool = false
var _world_map_open: bool = false
var _map: MAP_DATA
var _world_map: Control
var _refresh_left := 0.0
var _last_center := Vector2.INF


func _ready() -> void:
	position.y -= 5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "M · Mở bản đồ     N · Ẩn minimap"
	_material = ShaderMaterial.new()
	_material.shader = MAP_SHADER

	_face = ColorRect.new()
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.position = CENTER - Vector2.ONE * MAP_RADIUS
	_face.size = Vector2.ONE * FACE_SIZE
	_face.material = _material
	add_child(_face)

	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_symbols)
	add_child(_overlay)
	hide()


func rebuild(data: MAP_DATA, player: Node2D, world_map: Control) -> void:
	_map = data
	_world_map = world_map
	_player = player
	_origin_pixels = data.bounds.position
	_size_pixels = data.bounds.size
	_material.set_shader_parameter("map_texture", data.texture)
	_material.set_shader_parameter("window_uv", Vector2.ONE * WORLD_SPAN / _size_pixels)
	_entrances = data.junctions
	_npcs = data.npc_positions
	data.changed.connect(_refresh)
	_refresh()


func set_area_title(title: String) -> void:
	if _area_title != title:
		_area_title = title
		_overlay.queue_redraw()


func set_indoors(value: bool) -> void:
	_indoors = value
	_refresh()


func set_world_map_open(value: bool) -> void:
	_world_map_open = value
	_refresh()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_world_map.open_map()
		accept_event()


func _process(delta: float) -> void:
	_refresh_left -= delta
	if is_instance_valid(_player) and _refresh_left <= 0.0:
		_refresh_left = REFRESH_INTERVAL
		_refresh()


func _refresh() -> void:
	visible = (
		_map.minimap_visible and not _indoors and not _world_map_open
		and not _interaction.is_gameplay_input_locked()
		and not bool(_dialogue.get("dialogue_active"))
		and not bool(_screen_ui.call("is_inventory_open"))
		and not _shop.visible
	)
	if visible:
		var center: Vector2 = _player.global_position
		if center != _last_center:
			_last_center = center
			_material.set_shader_parameter("center_uv", (center - _origin_pixels) / _size_pixels)
		_overlay.queue_redraw()


func _draw() -> void:
	draw_circle(CENTER + Vector2(0, 1.5), MAP_RADIUS + 3.0, SHADOW, true, -1.0, true)


func _draw_symbols() -> void:
	var origin: Vector2 = _player.global_position
	for position: Vector2 in _npcs.values():
		var offset: Vector2 = (position - origin) * SCALE
		if offset.length() < MAP_RADIUS - 7.0 and offset.length_squared() > 20.0:
			_overlay.draw_circle(CENTER + offset, 2.5, SYMBOLS.INK)
			_overlay.draw_circle(CENTER + offset, 1.45, NPC_COLOR)
	for gate: Vector2 in _entrances:
		var offset: Vector2 = (gate - origin) * SCALE
		if offset.length() < MAP_RADIUS - 8.0:
			SYMBOLS.marker(_overlay, (CENTER + offset).round(), "crossing")

	for id: String in _map.landmarks:
		var offset: Vector2 = (_map.landmarks[id]["position"] - origin) * SCALE
		if offset.length() < MAP_RADIUS - 7.0:
			SYMBOLS.marker(_overlay, (CENTER + offset).round(), MAP_DATA.landmark_kind(id))
	for bench: Vector2 in _map.rest_spots.values():
		var relative := (bench - origin) * SCALE
		if _is_inside_face(bench - origin):
			SYMBOLS.marker(_overlay, (CENTER + relative).round(), "bench", _map.rest_used)
	if _map.courier.is_finite():
		var delivery: Vector2 = (_map.courier - origin) * SCALE
		SYMBOLS.marker(_overlay, (CENTER + delivery.limit_length(34)).round(), "courier")
	var markers: Array[Dictionary] = _map.quest_markers()
	for quest: Dictionary in markers:
		var offset: Vector2 = (quest["position"] - origin) * SCALE
		if offset.length() < MAP_RADIUS - 7.0:
			SYMBOLS.marker(_overlay, (CENTER + offset).round(), "quest")
	if _map.waypoint.is_finite() and _is_inside_face(_map.waypoint - origin):
		SYMBOLS.marker(_overlay, (CENTER + (_map.waypoint - origin) * SCALE).round(), "waypoint")
	var bearing_hint: Dictionary = edge_marker(origin, markers)
	if not bearing_hint.is_empty():
		var direction: Vector2 = origin.direction_to(bearing_hint["position"])
		var point: Vector2 = (CENTER + direction * (MAP_RADIUS - 5.0)).round()
		SYMBOLS.bearing(_overlay, point, direction, bearing_hint["tint"], 6.0)
	SYMBOLS.bearing(_overlay, CENTER, MAP_DATA.facing_direction(_player.get("last_facing")), SYMBOLS.PLAYER, 7.5)
	_overlay.draw_texture(COMPASS, CENTER - Vector2(48, 48))
	var font: Font = ThemeDB.fallback_font
	_overlay.draw_string(font, CENTER + Vector2(-3, -38), "N",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#fff0c2"))
	_overlay.draw_style_box(get_theme_stylebox("panel", "HUDFrame"), Rect2(-2, 87, 100, 18))
	_overlay.draw_string(font, Vector2(5, 100), _area_title, HORIZONTAL_ALIGNMENT_LEFT, 72, 10, SYMBOLS.PLAYER)
	if not _interaction.using_gamepad:
		_overlay.draw_string(font, Vector2(82, 100), "M", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffcf76"))


func edge_marker(origin: Vector2, markers: Array[Dictionary]) -> Dictionary:
	if _map.waypoint.is_finite():
		if not _is_inside_face(_map.waypoint - origin):
			return {"position": _map.waypoint, "tint": SYMBOLS.WAYPOINT}
		return {}
	var target: Vector2 = _map.primary_quest_position(markers, origin)
	if target.is_finite() and not _is_inside_face(target - origin):
		return {"position": target, "tint": SYMBOLS.QUEST}
	return {}


func _is_inside_face(world_offset: Vector2) -> bool:
	return world_offset.length() * SCALE < MAP_RADIUS - 7.0
