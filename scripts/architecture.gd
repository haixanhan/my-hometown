extends Node2D
## Visual replacements only. Coordinates are Region-local tile origins, followed
## by the frame in tools/generate_architecture.py. The pilot owns its seven sites.
const SHEET: Texture2D = preload("res://assets/block/architecture.png")
enum { VILLA, BALCONY, GARAGE, BOOKS, REPAIR, DINER, COTTAGE, FISHER, TEA,
	SCHOOL, STATION, POST, GATE, FRUIT, SHED, RED, GOLD, GREEN,
	CLAY, SLATE, JADE, FARM, RIVER, STOP, STORE, PHO, CAFE, LOW_BALCONY }
const SITES := {
	"neighborhood": [
		[32,0,GARAGE], [28,2,BALCONY], [43,2,CLAY], [25,3,VILLA], [37,3,SLATE],
		[33,10,JADE], [23,11,CLAY], [42,13,PHO], [13,14,TEA], [16,15,VILLA],
		[28,15,BALCONY], [31,16,GARAGE], [24,23,SLATE], [38,23,CLAY],
		[11,25,JADE], [44,26,VILLA], [18,27,BALCONY], [30,27,GARAGE],
	],
	"cho": [
		[13,2,RED], [19,2,GOLD], [22,2,GOLD], [3,3,GREEN], [34,4,GREEN],
		[13,5,FRUIT], [41,6,GREEN], [13,9,GATE], [38,14,RED], [20,15,GOLD],
		[43,15,GREEN], [26,16,GOLD], [4,17,RED], [19,19,RED], [10,21,RED],
		[30,22,JADE], [41,22,GREEN], [22,24,GARAGE],
	],
	"truong_hoc": [
		[4,11,VILLA], [25,14,SCHOOL], [29,15,CLAY], [7,16,SLATE],
		[11,21,BALCONY], [8,24,VILLA],
	],
	"cong_vien": [[30,19,SHED]],
	"trung_tam": [
		[19,3,BALCONY], [13,4,DINER], [23,4,VILLA], [1,5,CLAY], [32,5,SLATE],
		[9,5,GARAGE], [42,6,JADE], [38,6,CLAY], [36,10,BOOKS], [39,10,REPAIR],
		[10,18,COTTAGE], [23,18,CAFE], [37,18,LOW_BALCONY], [41,19,CLAY],
		[14,20,SLATE], [25,20,POST],
	],
	"ben_xe": [
		[36,7,STORE], [41,7,SLATE], [5,11,CLAY], [10,11,JADE], [18,12,STOP],
		[26,12,STATION], [33,23,STOP], [7,24,GARAGE],
	],
	"canh_dong": [[26,10,SHED], [21,17,SHED]],
	"ngoai_o": [
		[4,6,COTTAGE], [32,7,FARM], [11,7,VILLA], [38,7,COTTAGE], [26,9,GARAGE],
		[15,18,CLAY], [32,18,COTTAGE], [43,19,FARM], [10,19,SLATE], [7,20,SHED],
		[37,21,VILLA], [43,23,SHED],
	],
	"bo_song": [[4,5,RIVER], [9,7,FISHER], [16,6,FARM], [25,10,SHED], [22,19,SHED]],
}
# Text remains in the original Vietnamese labels. Mount them on the new lintels.
const SIGNS := {
	Vector2i(448,535): [464,476], Vector2i(1387,430): [1392,383],
	Vector2i(1341,403): [1290,403], Vector2i(-208,560): [-224,497],
	Vector2i(1200,1424): [1200,1369], Vector2i(1296,1424): [1296,1366],
	Vector2i(752,1616): [752,1586], Vector2i(2448,1168): [2432,1201],
	Vector2i(2224,1296): [2176,1201], Vector2i(2736,1104): [2736,1040],
	Vector2i(2000,168): [2000,200], Vector2i(2000,88): [2000,68],
	Vector2i(2250,26): [2240,-25], Vector2i(1943,-20): [2000,-25],
	Vector2i(2643,68): [2672,40], Vector2i(2206,531): [2192,520],
	Vector2i(-368,-304): [-313,-321], Vector2i(-400,-304): [-400,-310],
}
var _sites: Array[Dictionary] = []
var _active: Array[Dictionary] = []
var _awnings := Node2D.new()
var _clock: Node
var _focus := Vector2.INF
var _sun := -1.0
var _reach := -1.0


static func dress_street(details: Dictionary) -> void:
	for sign: Dictionary in details["signs"]:
		var point := Vector2i(sign["position"][0], sign["position"][1])
		if SIGNS.has(point):
			sign["position"] = SIGNS[point]
	for point: Vector2 in [Vector2(1180,1400), Vector2(1293,1388)]:
		details["fixtures"].append({"kind": "porch", "position": point})
	var lights: Array = details["lights"]
	for index in lights.size():
		var pair: Array = lights[index]
		if pair[0] == 1328 and pair[1] == 1349:
			lights[index] = [1360, 1412]


func configure(layers: Dictionary, world: RefCounted, streamer: Node, clock: Node) -> void:
	name = "Architecture"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_clock = clock
	var buildings: TileMapLayer = layers["Buildings"]
	var props: TileMapLayer = layers["Props"]
	var foreground: TileMapLayer = layers["Foreground"]
	buildings.add_child(self)
	buildings.move_child(self, 0)
	add_child(_awnings)
	_awnings.z_as_relative = false
	_awnings.z_index = foreground.z_index
	_awnings.draw.connect(_draw_awnings)
	for region: String in SITES:
		var origin: Vector2i = world.cells_for(region).position
		for row: Array in SITES[region]:
			var cell := origin + Vector2i(row[0], row[1])
			var slot: int = row[2]
			var size := Vector2i(3, 3)
			var layer := buildings
			if slot in [SHED, CAFE]:
				size = Vector2i.ONE
				layer = props
				props.replaced[cell] = true
			elif slot == GATE:
				size = Vector2i(3, 1)
				layer = props
				props.replaced[cell] = true
				props.replaced[cell + Vector2i(2, 0)] = true
				foreground.replaced[cell + Vector2i.RIGHT] = true
			elif slot in [PHO, FRUIT, RED, GOLD, GREEN]:
				size = Vector2i(3, 1)
				layer = foreground
				for dx in 3:
					foreground.replaced[cell + Vector2i(dx, 0)] = true
				# Scale and covered counter are part of the new stall sprites.
				if slot == FRUIT:
					props.replaced[cell + Vector2i.RIGHT] = true
				if slot == PHO:
					props.replaced[cell + Vector2i.UP] = true
			else:
				if slot in [STATION, STOP, POST, SCHOOL]:
					size = Vector2i(4, 3 if slot == SCHOOL else 2)
				for y in size.y:
					for x in size.x:
						var tile := cell + Vector2i(x, y)
						buildings.replaced[tile] = true
						foreground.replaced[tile] = true
			var anchor := Vector2(cell * 32 + size * Vector2i(16, 32))
			if slot == FRUIT:
				anchor.y += 22
			_sites.append({"layer": layer, "cell": cell, "last": cell + size - Vector2i.ONE,
				"anchor": anchor, "slot": slot, "width": size.x * 32})
	# The new walls include their own laundry and utility meters.
	for cell: Vector2i in [Vector2i(6,-20), Vector2i(34,-8), Vector2i(43,-7),
			Vector2i(17,-9), Vector2i(41,42)]:
		props.replaced[cell] = true
	var school: Vector2i = world.cells_for("truong_hoc").position
	for column in [24,30]:
		props.replaced[school + Vector2i(column,17)] = true
	if not streamer.active_chunks_changed.is_connected(_refresh):
		streamer.active_chunks_changed.connect(_refresh)
	# Updates to another chunk can rebuild just part of a shared rendering quadrant.
	for layer: TileMapLayer in [buildings, foreground, props]:
		if not streamer.active_chunks_changed.is_connected(layer.notify_runtime_tile_data_update):
			streamer.active_chunks_changed.connect(layer.notify_runtime_tile_data_update)
	_refresh()


func _refresh() -> void:
	_active.clear()
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		_focus = camera.get_screen_center_position()
	# Keep a full frame of margin for moving the camera between redraws.
	var view := Rect2(_focus - Vector2(576,436), Vector2(1152,872))
	for site: Dictionary in _sites:
		if camera != null and not view.has_point(site.anchor):
			continue
		var layer: TileMapLayer = site.layer
		# At a chunk junction any one of the four corners may arrive first.
		var a: Vector2i = site.cell
		var b: Vector2i = site.last
		if (layer.get_cell_source_id(a) >= 0 or layer.get_cell_source_id(b) >= 0
				or layer.get_cell_source_id(Vector2i(a.x,b.y)) >= 0
				or layer.get_cell_source_id(Vector2i(b.x,a.y)) >= 0):
			_active.append(site)
	queue_redraw()
	_awnings.queue_redraw()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.get_screen_center_position().distance_squared_to(_focus) >= 112.0 * 112.0:
		_refresh()
	var light := snappedf(_clock.sunlight() * (1.0 - _clock.weather_cloud_cover), 0.05)
	var reach: float = _clock.shadow_reach()
	if light != _sun or reach != _reach:
		_sun = light
		_reach = reach
		queue_redraw()


func _draw() -> void:
	var cast := Color(0.115, 0.086, 0.19, 0.025 + 0.35 * _sun)
	var contact := Color(0.12, 0.09, 0.16, 0.35)
	for site: Dictionary in _active:
		var slot: int = site.slot
		var p: Vector2 = site.anchor
		var half := float(site.width) * 0.5 - 3.0
		var short := slot in [SHED, CAFE, RED, GOLD, GREEN, GATE, FRUIT]
		var shift := Vector2(_reach, _reach * 0.58) * (0.5 if short else 1.0)
		shift = shift.round()
		var a := p + Vector2(-half,-3)
		var b := p + Vector2(half,-3)
		var up := Vector2(0, -25 if short else -65)
		draw_colored_polygon(PackedVector2Array([a, a+shift, b+shift, b+shift+up, b+up, b]), cast)
		if slot == GATE:
			draw_rect(Rect2(a, Vector2(15,5)), contact)
			draw_rect(Rect2(b - Vector2(15,0), Vector2(15,5)), contact)
		elif slot not in [RED, GOLD, GREEN]:
			draw_rect(Rect2(a, Vector2(half*2,5)), contact)
	for site: Dictionary in _active:
		if site.slot not in [RED, GOLD, GREEN]:
			_paint(self, site)
	for site: Dictionary in _active:
		if site.slot == SCHOOL:
			for delta: int in [-74,90]:
				var p: Vector2 = site.anchor + Vector2(delta,29)
				draw_rect(Rect2(p - Vector2(8,2),Vector2(18,4)),contact)
				draw_texture_rect_region(SHEET,Rect2(p - Vector2(8,38),Vector2(16,38)),Rect2(0,384,16,38))


func _draw_awnings() -> void:
	for site: Dictionary in _active:
		if site.slot in [RED, GOLD, GREEN]:
			_paint(_awnings, site)


func _paint(canvas: Node2D, site: Dictionary) -> void:
	var slot: int = site.slot
	var uv := Vector2(slot % 4, floori(slot / 4.0)) * 128
	var pos: Vector2 = site.anchor - Vector2(64, 128)
	if slot in [RED, GOLD, GREEN]:
		canvas.draw_texture_rect_region(SHEET, Rect2(pos + Vector2(0,96), Vector2(128,32)),
			Rect2(uv + Vector2(0,96), Vector2(128,32)))
		return
	if slot == GATE:
		canvas.draw_texture_rect_region(SHEET, Rect2(pos + Vector2(0,80), Vector2(128,48)),
			Rect2(uv + Vector2(0,80), Vector2(128,48)))
		return
	canvas.draw_texture_rect_region(SHEET, Rect2(pos, Vector2(128,128)), Rect2(uv, Vector2(128,128)))
	if slot in [VILLA, CLAY, BALCONY, SLATE, GARAGE, JADE]:
		var point: Vector2 = site.anchor
		if slot in [VILLA, CLAY]:
			point += Vector2(-24,-52)
		elif slot in [BALCONY, SLATE]:
			point += Vector2(-36,-33)
		else:
			point += Vector2(28,-52)
		var cell: Vector2i = site.cell
		var number := 10 + posmod(cell.x * 7 + cell.y * 13, 90)
		canvas.draw_texture_rect_region(SHEET, Rect2(point,Vector2(11,9)), Rect2(0,512,11,9))
		for i in 2:
			var digit := floori(number / 10.0) if i == 0 else number % 10
			canvas.draw_texture_rect_region(SHEET, Rect2(point + Vector2(2+4*i,2), Vector2(3,5)),
				Rect2(16+digit*4,512,3,5))
