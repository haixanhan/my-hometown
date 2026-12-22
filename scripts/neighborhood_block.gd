extends Node2D
## Art pilot in the north-west block of Khu phố, entirely in chunk (0, 0).
const MASK := preload("res://scripts/block_tile_mask.gd")
const PAVING := preload("res://scripts/block_paving.gd")
const SHEET: Texture2D = preload("res://assets/block/frontage.png")
# Atlas slot, bottom-centre anchor. House and shop align with their existing doors.
const FRONTS := [
	[0, 116, 512], [1, 432, 160], [2, 112, 160],
	[3, 560, 128], [3, 336, 576], [3, 240, 96], [14, 528, 320]
]
const OBJECTS := [
	[4, 48, 122], [5, 368, 123], [13, 83, 573],
	[6, 16, 190], [6, 337, 218], [6, 177, 633], [6, 304, 411],
	[7, 145, 542], [8, 496, 188], [7, 560, 158], [8, 272, 157],
	[9, 306, 156], [9, 110, 219], [10, 46, 488], [10, 175, 187],
	[10, 352, 606], [11, 464, 189], [11, 52, 187],
	[12, 174, 94], [12, 308, 95], [12, 497, 126], [12, 273, 377],
]
const HIDDEN_PROPS := [
	Vector2i(1, 3), Vector2i(11, 3), Vector2i(3, 17), Vector2i(0, 5),
	Vector2i(10, 6), Vector2i(5, 19), Vector2i(9, 12), Vector2i(4, 16),
	Vector2i(15, 5), Vector2i(17, 4), Vector2i(8, 4), Vector2i(9, 4),
	Vector2i(3, 6), Vector2i(5, 5), Vector2i(10, 4), Vector2i(10, 18),
	Vector2i(14, 5), Vector2i(1, 5), Vector2i(5, 2), Vector2i(9, 2),
	Vector2i(15, 3), Vector2i(8, 11), Vector2i(3, 16), Vector2i(13, 5),
	Vector2i(15, 2), Vector2i(11, 2), Vector2i(5, 3), Vector2i(17, 10)
]
const CABLES := [
	[Vector2(16, 91), Vector2(65, 72), 9], [Vector2(156, 70), Vector2(337, 119), 19],
	[Vector2(337, 119), Vector2(386, 74), 13], [Vector2(479, 65), Vector2(517, 60), 9],
	[Vector2(177, 534), Vector2(304, 312), 31], [Vector2(177, 534), Vector2(158, 441), 13],
	[Vector2(304, 312), Vector2(284, 480), 9]
]
var _streamer: Node
var _clock: Node
var _player: CharacterBody2D
var _trees: Array[Sprite2D] = []
var _props: TileMapLayer
var _floor := PAVING.new()
var _shade := Node2D.new()
var _sun := -1.0
var _length := -1.0


static func dress_street(details: Dictionary) -> void:
	for sign: Dictionary in details["signs"]:
		if sign["position"] == [432.0, 113.0]:
			sign["position"] = [432, 80]
		elif sign["position"] == [112.0, 113.0]:
			sign["position"] = [112, 84]
		elif sign["position"] == [528.0, 299.0]:
			sign["position"] = [528, 243]
	details["fixtures"].append({"kind": "porch", "position": Vector2(113, 480), "drop": 23})
	details["fixtures"].append({"kind": "porch", "position": Vector2(430, 115), "drop": 6})
	details["puddles"].append_array([[79, 553], [142, 584], [405, 195], [257, 170]])
	details["drips"].append_array([Vector2(387, 103), Vector2(475, 103), Vector2(159, 430)])


func configure(layers: Dictionary, streamer: Node, clock: Node, player: CharacterBody2D) -> void:
	name = "NeighborhoodBlock"
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_streamer = streamer
	_clock = clock
	_player = player
	var roads: TileMapLayer = layers["Roads"]
	roads.add_child(_floor)
	roads.move_child(_floor, 0)
	roads.add_child(_shade)
	_shade.draw.connect(_draw_shadows)
	# These are the unscripted TileMapLayers in neighborhood_gameplay.tscn.
	var buildings: TileMapLayer = layers["Buildings"]
	var foreground: TileMapLayer = layers["Foreground"]
	var props: TileMapLayer = layers["Props"]
	_props = props
	for layer: TileMapLayer in [buildings, foreground, props]:
		layer.set_script(MASK)
	for cell: Vector2i in HIDDEN_PROPS:
		props.replaced[cell] = true
	for row: Array in FRONTS:
		var anchor := Vector2i(row[1], row[2])
		var start := anchor / 32 - Vector2i(1, 3)
		for dy in 3:
			for dx in 3:
				var cell := start + Vector2i(dx, dy)
				buildings.replaced[cell] = true
				foreground.replaced[cell] = true
		_sprite(row)
	for row: Array in OBJECTS:
		var sprite := _sprite(row)
		if row[0] in [4, 5, 13]:
			_trees.append(sprite)
	for y: int in [470, 545, 606]:
		_sprite([15, 20, y])
	var wires := Node2D.new()
	wires.z_index = 1
	add_child(wires)
	wires.draw.connect(_draw_wires.bind(wires))
	if not _streamer.active_chunks_changed.is_connected(_refresh):
		_streamer.active_chunks_changed.connect(_refresh)
	_refresh()


func _sprite(row: Array) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = SHEET
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = row[0]
	sprite.position = Vector2(row[1], row[2])
	sprite.offset = Vector2(0, -64)
	add_child(sprite)
	return sprite


func _refresh() -> void:
	visible = _streamer.is_active(Vector2i.ZERO)
	_floor.visible = visible
	_shade.visible = visible
	set_process(visible)
	if visible:
		_floor.queue_redraw()
		# Adjacent chunks can share a Y-sort row with the pilot's animated tiles.
		_props.notify_runtime_tile_data_update()


func _process(_delta: float) -> void:
	var point := _player.global_position
	for tree in _trees:
		var offset := tree.global_position - point
		var under_crown := absf(offset.x - 23) < 39 if tree.frame == 13 else absf(offset.x) < 46
		var obscured := under_crown and offset.y > 15 and offset.y < 95
		tree.modulate.a = 0.18 if obscured else 1.0
	var light := snappedf(_clock.sunlight() * (1.0 - _clock.weather_cloud_cover), 0.05)
	var reach: float = _clock.shadow_reach()
	if light != _sun or reach != _length:
		_sun = light
		_length = reach
		_shade.queue_redraw()
		_floor.modulate = Color.WHITE.lerp(Color("#aab2bd"), _clock.weather_cloud_cover)


func _draw_shadows() -> void:
	var cast := Color(0.115, 0.086, 0.19, 0.025 + 0.35 * _sun)
	var contact := Color(0.12, 0.09, 0.16, 0.35)
	var shift := Vector2(_length, roundf(_length * 0.58))
	if _sun > 0.05:
		_draw_wires(_shade, shift * 2 + Vector2(0, 99), Color(0.15, 0.10, 0.24, _sun * 0.22))
	for row: Array in FRONTS:
		var p := Vector2(row[1], row[2])
		var a := p + Vector2(-47, -3)
		var b := p + Vector2(47, -3)
		_shade.draw_colored_polygon(PackedVector2Array([a, a+shift, b+shift, b+shift+Vector2(0,-72), b+Vector2(0,-72), b]), cast)
		_shade.draw_rect(Rect2(a, Vector2(95, 5)), contact)
	for row: Array in OBJECTS:
		var p := Vector2(row[1], row[2])
		var slot: int = row[0]
		var half := 5 if slot == 6 else 16
		var foot := p + Vector2(29 if slot == 13 else 0, 0)
		_shade.draw_rect(Rect2(foot - Vector2(half-2, 2), Vector2(half*2-4, 4)), contact)
		if slot == 6:
			_shade.draw_line(p, p + shift * 2, cast, 6)
			_shade.draw_line(p + shift * 2 - Vector2(9,0), p + shift * 2 + Vector2(9,0), cast, 2)
		else:
			var tree := slot in [4, 5, 13]
			var size := Vector2(128, 65) if tree else Vector2(118, 40)
			var origin := p + shift * (1.3 if tree else 0.45) - size * Vector2(0.5, 0.62)
			_shade.draw_texture_rect_region(SHEET, Rect2(origin.round(), size),
				Rect2(Vector2(slot % 4, floori(slot / 4.0)) * 128, Vector2(128, 128)), cast)


func _draw_wires(canvas: Node2D, offset := Vector2.ZERO, color := Color("#322836a8")) -> void:
	for cable: Array in CABLES:
		var start: Vector2 = cable[0]
		var end: Vector2 = cable[1]
		for line in 2:
			var path := PackedVector2Array()
			for i in 33:
				var t := float(i) / 32.0
				var sag := 4.0 * t * (1.0 - t) * (float(cable[2]) + line * 4)
				path.append((start.lerp(end, t) + offset + Vector2(line * 3, sag + line * 2)).round())
			canvas.draw_polyline(path, color, -1.0)
