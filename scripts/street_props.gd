extends TileMapLayer
## Visual companion to the streamed Props layer. Its TileSet has no physics.
## Keys are (source, atlas column, atlas row), values are frames in generate_street_props.py.
const SHEET: Texture2D = preload("res://assets/block/street_props.png")
const KIT := {
	# Street furniture, bikes, poles and pavement fixtures.
	Vector3i(1,0,3): [51,25], Vector3i(1,1,4): [0], Vector3i(1,2,3): [24,52],
	Vector3i(1,2,5): [64,65], Vector3i(1,3,7): [54], Vector3i(1,4,3): [15],
	Vector3i(1,4,7): [45], Vector3i(1,5,3): [4,54], Vector3i(1,5,5): [34,66],
	Vector3i(1,6,3): [53], Vector3i(1,7,5): [31],
	Vector3i(3,0,8): [38,69], Vector3i(3,4,10): [48], Vector3i(3,6,10): [56,41],
	Vector3i(3,7,10): [96], Vector3i(4,0,0): [37,37,64], Vector3i(4,0,1): [36,33,55],
	# Produce, dry goods and fishmongers.
	Vector3i(2,0,0): [107,16], Vector3i(2,1,0): [17,113,108], Vector3i(2,2,0): [18],
	Vector3i(2,3,0): [20,114,46], Vector3i(2,4,0): [21], Vector3i(2,0,1): [19],
	Vector3i(2,1,2): [92,117], Vector3i(2,2,2): [93], Vector3i(2,3,2): [46],
	Vector3i(2,4,1): [100], Vector3i(2,5,1): [101], Vector3i(2,5,2): [6,111],
	Vector3i(5,0,0): [47,90], Vector3i(5,1,0): [23], Vector3i(5,2,0): [8,9],
	Vector3i(5,3,0): [24,52], Vector3i(5,4,0): [97], Vector3i(5,5,0): [12,94],
	Vector3i(5,6,0): [40,41,39,56,119], Vector3i(5,7,0): [2],
	Vector3i(5,0,1): [60,27], Vector3i(5,1,1): [22,113], Vector3i(5,2,1): [16,107],
	Vector3i(5,3,1): [31,112,31,30], Vector3i(5,4,1): [50], Vector3i(5,5,1): [30,61],
	Vector3i(5,6,1): [21,20,116], Vector3i(5,7,1): [104], Vector3i(5,5,2): [70,71],
	Vector3i(5,7,2): [10],
	# One bus occupies the three original collision cells.
	Vector3i(7,0,4): [-1], Vector3i(7,1,4): [49], Vector3i(7,2,4): [-1],
	Vector3i(7,3,4): [44], Vector3i(7,4,4): [41,56,62], Vector3i(7,0,9): [32],
	Vector3i(7,3,10): [70,42,120,123], Vector3i(7,6,9): [42,70], Vector3i(7,7,9): [120,121,123,70,122],
	# Teahouses, sidewalk vendors, flower beds and utility runs.
	Vector3i(8,0,4): [24,52], Vector3i(8,1,4): [57], Vector3i(8,2,4): [8],
	Vector3i(8,3,4): [38], Vector3i(8,4,4): [5,7], Vector3i(8,5,4): [99],
	Vector3i(8,6,4): [98], Vector3i(8,7,4): [1], Vector3i(8,8,4): [46,91,115],
	Vector3i(8,9,4): [20,58], Vector3i(8,10,4): [92,17], Vector3i(8,11,4): [19],
	Vector3i(8,0,5): [30,61,118], Vector3i(8,1,5): [31,112], Vector3i(8,2,5): [111],
	Vector3i(8,3,5): [47,90], Vector3i(8,4,5): [28,59], Vector3i(8,5,5): [29],
	Vector3i(8,6,5): [30], Vector3i(8,7,5): [40,110], Vector3i(8,8,5): [41,56,127],
	Vector3i(8,9,5): [109], Vector3i(8,10,5): [105], Vector3i(8,11,5): [106],
	Vector3i(8,9,6): [0], Vector3i(8,10,6): [102], Vector3i(8,11,6): [103,69],
}
# Site-specific uses of existing footprints. No changes to walking routes.
const SPECIAL := {
	Vector2i(77,34): 125, Vector2i(43,16): 40, Vector2i(30,23): 124,
	Vector2i(68,0): 31, Vector2i(69,0): 112, Vector2i(70,0): 31,
	Vector2i(72,0): 112, Vector2i(73,0): 31, Vector2i(74,0): 112,
	Vector2i(25,6): 15, Vector2i(23,5): 26, Vector2i(12,16): 9,
	Vector2i(13,17): 24, Vector2i(31,19): 51, Vector2i(42,14): 28,
	Vector2i(30,25): 13, Vector2i(31,25): 14, Vector2i(21,27): 88,
	Vector2i(9,28): 14, Vector2i(27,6): 40, Vector2i(33,27): 38,
	Vector2i(50,11): 9, Vector2i(55,11): 9, Vector2i(55,6): 3,
	Vector2i(51,15): 107, Vector2i(52,14): 20, Vector2i(58,20): 46,
	Vector2i(90,4): 108, Vector2i(91,4): 113, Vector2i(91,20): 108,
	Vector2i(74,-16): 41, Vector2i(72,-8): 8, Vector2i(72,39): 8,
	Vector2i(-9,20): 8, Vector2i(-4,20): 8, Vector2i(-11,20): 5,
	Vector2i(-21,38): 3, Vector2i(-16,41): 3, Vector2i(33,49): 3,
	Vector2i(23,48): 39, Vector2i(31,48): 41, Vector2i(73,-12): 9,
	Vector2i(16,-20): 33, Vector2i(7,-20): 35, Vector2i(28,-20): 34,
	Vector2i(2,-21): 67, Vector2i(5,-16): 34, Vector2i(-16,-15): 55,
}
const BREEZE := [32,33,34,35,36,37,38,55,64,65,66,67,68,69,42,70]
# Insulators at both ends of each span. The short branches go to wall brackets.
const SPANS := [
	[Vector2i(26,6),Vector2i(36,6),24], [Vector2i(14,9),Vector2i(18,10),14],
	[Vector2i(28,42),Vector2i(42,45),35], [Vector2i(79,34),Vector2i(88,30),22],
]
var _source: TileMapLayer
var _player: CharacterBody2D
var _weather: Node
var _reserved: Dictionary
var _frames: Dictionary[Vector2i, int] = {}
var _faded: Dictionary[Vector2i, bool] = {}
var _wires := Node2D.new()
var _beat := 0.0
var _phase := 0


static func mount_fixtures(details: Dictionary) -> void:
	for sign: Dictionary in details["signs"]:
		var point := Vector2i(sign["position"][0],sign["position"][1])
		if point == Vector2i(-624,1360):
			sign["position"] = [-592,1342]
	var lights: Array = details["lights"]
	for i in range(lights.size() - 1, -1, -1):
		var p := Vector2i(lights[i][0],lights[i][1])
		if p == Vector2i(666,199):
			p = Vector2i(762,199) # The pole moved east of the junction.
		if p in [Vector2i(2682,551),Vector2i(346,199),
				Vector2i(186,615),Vector2i(314,391),Vector2i(560,-283)]:
			continue
		var local := Vector2i(posmod(p.x,32),posmod(p.y,32))
		if local in [Vector2i(26,7), Vector2i(16,5)]:
			# Slot 48 has the glass at (27, -13) relative to the cell corner.
			details["fixtures"].append({"kind": "lamp", "position": Vector2(p-local+Vector2i(27,-13))})
			lights.remove_at(i)


func configure(props: TileMapLayer, streamer: Node, player: CharacterBody2D, weather: Node) -> void:
	name = "StreetProps"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = true
	collision_enabled = false
	navigation_enabled = false
	_player = player
	_source = props
	_weather = weather
	# The pilot and architecture passes have first claim on the tiles they cover.
	_reserved = props.replaced.duplicate()
	var atlas := TileSetAtlasSource.new()
	atlas.texture = SHEET
	atlas.texture_region_size = Vector2i(96,96)
	tile_set = TileSet.new()
	tile_set.tile_size = props.tile_set.tile_size
	tile_set.add_source(atlas,0)
	for slot in 128:
		var uv := _uv(slot)
		atlas.create_tile(uv)
		var data := atlas.get_tile_data(uv,0)
		data.texture_origin = Vector2i(0,32)
		data.y_sort_origin = 11
		atlas.create_alternative_tile(uv,1)
		var faded := atlas.get_tile_data(uv,1)
		faded.texture_origin = data.texture_origin
		faded.y_sort_origin = data.y_sort_origin
		faded.modulate = Color(1,1,1,0.26)
	_wires.z_index = 1
	add_child(_wires)
	_wires.draw.connect(_draw_wires)
	if not streamer.active_chunks_changed.is_connected(_sync):
		streamer.active_chunks_changed.connect(_sync)
	_sync()


func _uv(slot: int) -> Vector2i:
	return Vector2i(slot%8,slot>>3)


func _sync() -> void:
	var current: Dictionary[Vector2i, int] = {}
	for cell in _source.get_used_cells():
		if _reserved.has(cell):
			continue
		var uv := _source.get_cell_atlas_coords(cell)
		var src := _source.get_cell_source_id(cell)
		var key := Vector3i(src,uv.x,uv.y)
		if not KIT.has(key):
			continue
		_source.replaced[cell] = true
		var options: Array = KIT[key]
		var pick := posmod(cell.x*13+cell.y*17+floori(cell.x/4.0)*3,options.size())
		var slot: int = SPECIAL.get(cell,options[pick])
		if slot < 0:
			continue
		if src == 4 and cell.x >= 48 and cell.y < -3 and uv.y == 0:
			slot = 67 if posmod(cell.x+cell.y,3) == 0 else 37
		current[cell] = slot
		if _frames.get(cell,-1) != slot:
			set_cell(cell,0,_uv(slot),int(_faded.has(cell)))
	for cell in _frames:
		if not current.has(cell):
			erase_cell(cell)
	_frames = current
	_source.notify_runtime_tile_data_update()
	_wires.queue_redraw()


func _process(delta: float) -> void:
	var focus := local_to_map(to_local(_player.global_position))
	var obscuring: Dictionary[Vector2i, bool] = {}
	for y in range(focus.y,focus.y+4):
		for x in range(focus.x-1,focus.x+2):
			var cell := Vector2i(x,y)
			var slot := _frames.get(cell,-1) as int
			if slot < 0:
				continue
			var offset := map_to_local(cell) + Vector2(0,12) - to_local(_player.global_position)
			var tree := slot in [32,33,34,35,36,37,55,64,65,66,67,68]
			var radius := 34 if tree else (46 if slot in [49,125] else 14)
			var reach := 86 if tree or slot == 0 else (58 if slot in [1,48] else 37)
			if absf(offset.x)<radius and offset.y>4 and offset.y<reach:
				obscuring[cell] = true
	if obscuring != _faded:
		for cell in _faded:
			if not obscuring.has(cell) and _frames.has(cell):
				set_cell(cell,0,get_cell_atlas_coords(cell))
		for cell in obscuring:
			if not _faded.has(cell):
				set_cell(cell,0,get_cell_atlas_coords(cell),1)
		_faded = obscuring
	_beat += delta * (1.4 + absf(_weather.wind_speed())*0.07)
	if _beat >= 1.0:
		_beat -= 1.0
		_phase += 1
		for cell in _frames:
			if absi(cell.x-focus.x)>13 or absi(cell.y-focus.y)>9:
				continue
			var slot := _frames[cell]
			var index := BREEZE.find(slot)
			if index == -1 and slot not in [26,88]:
				continue
			var alt := 72+index if index != -1 else (126 if slot == 26 else 89)
			var sway := posmod(_phase+cell.x*3+cell.y,4)
			var moving := sway%2 == 1 if slot == 26 else sway == 1
			set_cell(cell,0,_uv(alt if moving else slot),int(_faded.has(cell)))


func _draw_wires() -> void:
	for span: Array in SPANS:
		if not _frames.has(span[0]) or not _frames.has(span[1]):
			continue
		for line in 2:
			var pin := Vector2(-11+line*20,-72)
			var start := map_to_local(span[0])+pin
			var end := map_to_local(span[1])+pin
			var points := PackedVector2Array()
			for step in 65:
				var t := float(step)/64.0
				points.append((start.lerp(end,t)+Vector2(0,4*t*(1-t)*(span[2]+line*4))).round())
			_wires.draw_polyline(points,Color("#2c2037b0"),-1.0)
