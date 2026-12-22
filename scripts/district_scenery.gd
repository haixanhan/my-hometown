extends Node2D
## Region-local pixel coordinates, measured at the bottom centre of each cluster.
## Paint after the streets and before facades and actors. No collision or saved state.
const SHEET: Texture2D = preload("res://assets/block/districts.png")
const STREET: Texture2D = preload("res://assets/block/street_props.png")
enum { GATE, TEA, BIKE, LAUNDRY, FRUIT, FISH, VEG, WING, BOARD, BED, SLIDE,
	LANTERNS, TIMES, HAY, GARDEN, BOAT, FENCE, POSTS, FLAGS, BAY, STEPS, CHANNEL,
	SCOOTER, FLOWERS, SAMPAN, STRAW, WAKE, BACKWASH, INLAY, WEAR, GRATE, STRIPES,
	CANOPY, PALM, CRATE, PLANT }
const REUSE := {CANOPY: 37, PALM: 55, CRATE: 47, PLANT: 40}
const FOOT := [44,28,22,41,31,33,30,50,24,26,22,40,26,23,33,0,38,0,0,0,0,0,22,26,0,23]
const SITES := {
	"neighborhood": [
		[GATE,1037,161], [BIKE,1046,194], [FENCE,1127,191], [WEAR,993,209], [GRATE,961,221],
		[INLAY,844,196], [LAUNDRY,944,377], [BED,778,350], [WEAR,730,165], [GATE,848,377],
		[BIKE,386,619], [INLAY,433,581], [WEAR,401,612], [GRATE,543,631], [BED,583,748],
		[BED,298,615], [GATE,1132,542], [SCOOTER,1132,604], [GRATE,1124,636], [LAUNDRY,854,574],
		[BED,857,607], [STEPS,984,616], [WEAR,949,597], [INLAY,944,581], [WEAR,120,600],
		[STEPS,80,607], [BED,1185,970], [TEA,745,868], [FENCE,904,65], [BED,1470,345],
		[SCOOTER,91,347], [WEAR,1135,597], [BIKE,1031,364], [FLOWERS,125,395], [CANOPY,816,736],
	],
	"cho": [
		[VEG,49,170], [FRUIT,250,165], [INLAY,141,162], [WEAR,131,210], [WEAR,244,240],
		[GRATE,126,259], [GRATE,241,259], [VEG,146,96], [FISH,1255,223], [FISH,992,209],
		[WEAR,1233,257], [WEAR,992,232], [GRATE,983,278], [BED,1386,418], [VEG,1496,412],
		[FRUIT,1269,404], [INLAY,1270,417], [WEAR,1328,419], [FISH,1369,175], [FRUIT,549,173],
		[WEAR,539,198], [GRATE,560,248], [GRATE,679,248], [INLAY,459,254], [FLOWERS,564,327],
		[SCOOTER,649,320], [FRUIT,722,383], [FRUIT,442,623], [VEG,1331,692], [VEG,996,578],
		[TEA,1218,753], [BED,1112,765], [WEAR,363,457], [GRATE,713,463], [GRATE,1221,552],
		[GRATE,1065,432], [VEG,442,719], [FISH,1184,493], [CRATE,186,183], [CRATE,111,182],
		[CRATE,590,172], [CRATE,1304,237], [FLOWERS,403,349],
	],
	"truong_hoc": [
		[WING,753,546], [BOARD,740,613], [INLAY,862,570], [INLAY,958,570], [WEAR,880,617],
		[GRATE,981,636], [BED,498,654], [FENCE,513,679], [FLOWERS,606,725], [INLAY,751,691],
		[INLAY,847,691], [BED,469,783], [STEPS,565,644], [WEAR,799,668], [WING,326,445],
		[FLOWERS,481,599], [FENCE,152,831], [BOARD,549,908], [FENCE,269,152], [BED,1052,576],
		[BOARD,191,739], [CANOPY,531,603],
	],
	"cong_vien": [
		[LANTERNS,372,360], [BED,382,429], [FLOWERS,619,365], [LANTERNS,655,490], [INLAY,494,451],
		[WEAR,542,440], [BED,771,478], [FLOWERS,289,524], [STEPS,709,511], [FLAGS,505,327],
		[SLIDE,116,393], [FLOWERS,73,427], [BED,134,328], [STEPS,117,413], [BOARD,272,327],
		[FENCE,79,348], [WEAR,192,387], [LANTERNS,338,601], [FLOWERS,187,649], [SLIDE,639,666],
		[BED,525,664], [LANTERNS,768,196], [FLOWERS,855,256], [BED,168,208], [CANOPY,118,551],
		[CANOPY,160,359], [CANOPY,621,317],
	],
	"trung_tam": [
		[BED,694,537], [INLAY,816,637], [INLAY,912,637], [FLAGS,875,602], [WEAR,784,611],
		[WEAR,998,652], [GRATE,640,666], [BIKE,784,735], [BED,1076,695], [TEA,544,615],
		[FENCE,964,758], [TEA,1091,416], [FENCE,1437,380], [WEAR,1326,432], [INLAY,1203,426],
		[INLAY,1299,426], [BED,1109,596], [FLOWERS,1350,587], [GRATE,1384,515], [BIKE,321,298],
		[TEA,517,239], [BED,931,256], [BIKE,1399,317], [FLOWERS,1457,546], [TEA,1158,768],
		[FLOWERS,477,741], [FENCE,291,688], [CANOPY,959,547],
	],
	"ben_xe": [
		[BAY,848,287], [BAY,961,323], [STRIPES,836,347], [STRIPES,950,347], [TIMES,740,448],
		[GRATE,695,372], [GRATE,961,372], [WEAR,778,492], [WEAR,920,471], [FLOWERS,537,419],
		[TEA,1071,436], [SCOOTER,1072,480], [FENCE,687,349], [BED,618,337], [BED,1042,262],
		[LAUNDRY,262,452], [BED,394,494], [BIKE,1249,788], [BED,747,763], [CANOPY,689,310],
		[SCOOTER,997,440],
	],
	"canh_dong": [
		[HAY,453,387], [FENCE,515,378], [STEPS,420,341], [WEAR,361,300], [WEAR,658,278],
		[STRAW,743,246], [HAY,134,241], [WEAR,480,281], [CHANNEL,464,256], [CHANNEL,560,256],
		[CHANNEL,656,256], [CHANNEL,752,256], [CHANNEL,304,256], [STRAW,538,572], [FENCE,466,572],
		[HAY,859,570], [FENCE,931,555], [STEPS,696,634], [WEAR,746,599], [WEAR,511,598],
		[CHANNEL,497,623], [CHANNEL,784,623], [CHANNEL,880,623], [CHANNEL,976,623], [FENCE,251,260],
		[GARDEN,414,526], [FENCE,296,499], [STRAW,149,688], [PALM,694,375], [PALM,577,562],
	],
	"ngoai_o": [
		[FENCE,530,318], [STRAW,402,415], [STEPS,405,371], [WEAR,487,344], [GARDEN,246,311],
		[FENCE,104,300], [HAY,61,438], [WEAR,248,365], [GARDEN,63,315], [STEPS,198,400],
		[LAUNDRY,59,282], [FENCE,128,652], [GATE,562,689], [GARDEN,1092,346], [HAY,1319,671],
		[GARDEN,1156,723], [FENCE,1024,767], [LAUNDRY,501,746],
	],
	"bo_song": [
		[BOAT,1312,462], [POSTS,1260,485], [POSTS,1338,485], [POSTS,1206,545], [POSTS,1284,545],
		[SAMPAN,1298,598], [FLOWERS,953,466], [WEAR,1184,505], [STEPS,1071,439], [FENCE,1016,435],
		[BED,816,594], [BOAT,1164,307], [POSTS,1127,350], [BED,1024,313], [FLOWERS,682,377],
		[STEPS,856,380], [STEPS,964,364], [GARDEN,657,346], [WEAR,894,457], [BOARD,1009,418],
		[POSTS,233,326], [HAY,461,360], [BED,358,533], [POSTS,388,626], [BOARD,596,588],
		[TEA,553,730], [BED,189,713], [SAMPAN,1363,198], [PALM,1108,450], [PALM,1063,326],
		[PLANT,893,577],
	],
}

var _sites: Array[Vector3i] = []
var _active: Array[Vector3i] = []
var _rice: Array[Vector3i] = []
var _focus := Vector2.INF
var _ground: TileMapLayer
var _roads: TileMapLayer
var _clock: Node
var _weather: Node
var _elapsed := 0.0
var _phase := 0
var _has_boats := false
const RIPPLE := [0, 1, 2, 1, 0, -1]
var _sun := 0.0
var _length := 8


func configure(layers: Dictionary, world: RefCounted, streamer: Node, clock: Node, weather: Node) -> void:
	name = "DistrictScenery"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground = layers["Ground"]
	_roads = layers["Roads"]
	_clock = clock
	_weather = weather
	var buildings: TileMapLayer = layers["Buildings"]
	buildings.add_child(self)
	buildings.move_child(self,0)
	for region: String in SITES:
		var origin := Vector2i(world.pixel_origin(region))
		for item: Array in SITES[region]:
			var p := origin + Vector2i(item[1],item[2])
			_sites.append(Vector3i(p.x,p.y,item[0]))
	_sites.sort_custom(func(a: Vector3i,b: Vector3i) -> bool: return a.y < b.y)
	if not streamer.active_chunks_changed.is_connected(_refresh):
		streamer.active_chunks_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	_focus = camera.get_screen_center_position()
	_active.clear()
	_rice.clear()
	_has_boats = false
	var window := Rect2(_focus-Vector2(496,340),Vector2(992,716))
	for site in _sites:
		var p := Vector2(site.x,site.y)
		if window.has_point(p) and _ground.get_cell_source_id(_ground.local_to_map(p-Vector2(0,3))) >= 0:
			_active.append(site)
			if site.z in [BOAT, SAMPAN]:
				_has_boats = true
	if window.position.y < 0:
		var corner := _ground.local_to_map(window.position)
		for x in range(corner.x,corner.x+32):
			for y in range(corner.y,corner.y+24):
				var cell := Vector2i(x,y)
				if _ground.get_cell_source_id(cell) != 7 or _roads.get_cell_source_id(cell) >= 0:
					continue
				var uv := _ground.get_cell_atlas_coords(cell)
				if uv.y == 0 and uv.x in [6,7]:
					_rice.append(Vector3i(x,y,uv.x))
	queue_redraw()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera and camera.get_screen_center_position().distance_squared_to(_focus) > 96*96:
		_refresh()
	var sun := snappedf(_clock.sunlight() * (1.0 - _clock.weather_cloud_cover), 0.05)
	var length := roundi(_clock.shadow_reach() * 0.6)
	if sun != _sun or length != _length:
		_sun = sun
		_length = length
		queue_redraw()
	if _has_boats or not _rice.is_empty():
		_elapsed += delta*(1.6+absf(_weather.wind_speed())*0.09)
		if _elapsed >= 1:
			_elapsed -= 1
			_phase = (_phase+1)%6
			queue_redraw()


func _stamp(slot: int, point: Vector2) -> void:
	if REUSE.has(slot):
		var part: int = REUSE[slot]
		var origin := Vector2(part%8,part>>3)*96
		draw_texture_rect_region(STREET,Rect2(point-Vector2(48,92),Vector2(96,96)),
			Rect2(origin,Vector2(96,96)))
		return
	var uv := Vector2(slot%8,slot>>3)*128
	draw_texture_rect_region(SHEET,Rect2(point-Vector2(64,128),Vector2(128,128)),Rect2(uv,Vector2(128,128)))


func _draw() -> void:
	for tile in _rice:
		var p := Vector2(tile.x,tile.y)*32
		var bend := int(posmod(tile.x+tile.y*2+_phase,6)<2)
		var variant := posmod(tile.x*7+tile.y*11,4)
		var frame := (8 if tile.z == 7 else 0)+variant*2+bend
		draw_texture_rect_region(SHEET,Rect2(p,Vector2(32,32)),Rect2(frame*32,512,32,32),Color(1,1,1,0.68))
	# Watercourses lie along the inside edge of the plot, clear of dirt tracks.
	for site in _active:
		var k := site.z
		var p := Vector2(site.x,site.y)
		if k in [BAY,STEPS,CHANNEL,INLAY,WEAR,GRATE,STRIPES]:
			_stamp(k,p)
		elif k in [BOAT,SAMPAN]:
			# Only the reflection drifts. Mooring posts are baked into the hull sprite.
			var phase := posmod(_phase + site.x + site.y, RIPPLE.size())
			var drift := Vector2(RIPPLE[phase], int(phase < 3))
			_stamp(WAKE if k == BOAT else BACKWASH, p + Vector2(0,17) + drift)
		elif k < FOOT.size() and FOOT[k] > 0:
			var half: int = FOOT[k]
			var a := p-Vector2(half,3)
			var b := p+Vector2(half,-3)
			var factor := 0.5 if k in [BIKE,SCOOTER,BED,FLOWERS,FENCE,GARDEN] else 1.0
			var cast := (Vector2(_length,_length*0.6)*factor).round()
			var up := (Vector2(0,-25)*factor).round()
			draw_colored_polygon(PackedVector2Array([a,a+cast,b+cast,b+cast+up,b+up,b]),
				Color(0.13,0.09,0.18,0.025+0.31*_sun))
			draw_rect(Rect2(a,Vector2(half*2,5)),Color(0.15,0.1,0.16,0.3))
	for site in _active:
		if site.z not in [BAY,STEPS,CHANNEL,INLAY,WEAR,GRATE,STRIPES]:
			_stamp(site.z,Vector2(site.x,site.y))
