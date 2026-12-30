extends Node2D
## Cosmetic families. Follow the adult's track so young birds round bends on the same terrain.
const SHEET := preload("res://assets/characters/garden_fowl.png")
const SCENERY = preload("res://scripts/district_scenery.gd")
const FRAME := Vector2(32, 24)
const REGIONS := ["ngoai_o", "canh_dong", "bo_song"]
const STEP := 2.0
const GAP := 11 # trail samples between birds
enum Pose { ROOSTER, HEN, CHICK, DUCK, DUCKLING, SWIM, PADDLE }


class Flock:
	var water: bool
	var rows: Array[int] = []
	var trail: Array[Vector2] = []
	var head: Vector2
	var direction: Vector2
	var remaining := 0.0
	var pause := 0.0
	var speed: float
	var age := 0.0
	var lifetime: float


var _rng := RandomNumberGenerator.new()
var _world: RefCounted
var _layers: Dictionary
var crossing := false
var _region := ""
var _bounds: Rect2i
var _obstacles: Array[Rect2] = []
var _flocks: Array[Flock] = []
var _delay := [0.0, 0.0]


func configure(world: RefCounted, layers: Dictionary) -> void:
	name = "GardenFlocks"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	_world = world
	_layers = layers
	_region = ""
	_flocks.clear()
	queue_redraw()


func advance(delta: float, minute: int, rain: float, player: Vector2) -> void:
	var region: String = _world.region_at(player)
	if region != _region:
		_region = region
		_flocks.clear()
		queue_redraw()
		if region in REGIONS:
			_bounds = _world.cells_for(region)
			_cache_scenery()
			_delay = [_rng.randf_range(0.2, 1.0), _rng.randf_range(0.2, 1.0)]
	if region not in REGIONS:
		return
	var daylight := minute >= 360 and minute < 1140 and rain < 0.65
	if not daylight and _flocks.is_empty():
		return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var redraw := not _flocks.is_empty()
	var occupied := [false, false]
	for i in range(_flocks.size() - 1, -1, -1):
		var flock := _flocks[i]
		var slot := int(flock.water)
		flock.age += delta
		if not daylight:
			flock.lifetime = minf(flock.lifetime, flock.age + 0.55)
		if flock.age >= flock.lifetime or not view.grow(85).has_point(flock.head) or not _fits(flock.head, flock.water):
			_flocks.remove_at(i)
			_delay[slot] = _rng.randf_range(1.5, 4.5)
			continue
		if crossing and not flock.water:
			flock.lifetime = minf(flock.lifetime,flock.age+.45)
		occupied[slot] = true
		_move(flock, delta)
	if daylight:
		for slot in (1 if region == "canh_dong" else 2):
			if occupied[slot] or (slot==0 and crossing):
				continue
			_delay[slot] -= delta
			if _delay[slot] <= 0.0:
				_spawn(view, player, slot == 1)
				_delay[slot] = _rng.randf_range(0.65, 1.5)
	if redraw or not _flocks.is_empty():
		queue_redraw()


func _cache_scenery() -> void:
	# These decorations are painted over the terrain, outside the TileMap cells.
	_obstacles.clear()
	var origin: Vector2 = _world.pixel_origin(_region)
	for site: Array in SCENERY.SITES[_region]:
		var center := origin + Vector2(site[1], site[2])
		var extent: Vector2
		match site[0]:
			SCENERY.BOAT, SCENERY.SAMPAN: extent = Vector2(49, 49)
			SCENERY.POSTS: extent = Vector2(40, 26)
			SCENERY.HAY, SCENERY.STRAW: extent = Vector2(28, 45)
			SCENERY.FENCE: extent = Vector2(39, 22)
			SCENERY.GARDEN, SCENERY.BED: extent = Vector2(36, 42)
			_: continue
		_obstacles.append(Rect2(center - extent, Vector2(extent.x * 2, extent.y)).grow(12))


func _cell_ok(cell: Vector2i, water: bool) -> bool:
	if not _bounds.has_point(cell) or _layers.Roads.get_cell_source_id(cell) >= 0 \
			or _layers.Buildings.get_cell_source_id(cell) >= 0:
		return false
	var props: TileMapLayer = _layers.Props
	if props.get_cell_source_id(cell) >= 0:
		if water or props.get_cell_source_id(cell) != 7 or props.get_cell_atlas_coords(cell) not in [
				Vector2i(6, 9), Vector2i(7, 9), Vector2i(3, 10)]:
			return false
	var ground: TileMapLayer = _layers.Ground
	var source := ground.get_cell_source_id(cell)
	var uv := ground.get_cell_atlas_coords(cell)
	if water:
		return source == 7 and uv == Vector2i.ZERO
	# Grass and garden soil only. Keep the rows of rice clear.
	return (source == 0 and ((uv.x < 2 and uv.y in [0, 3, 6]) or uv == Vector2i(3, 6))) \
		or (source == 8 and uv.y == 1 and uv.x < 3)


func _fits(point: Vector2, water: bool) -> bool:
	for obstacle in _obstacles:
		if obstacle.has_point(point):
			return false
	var ground: TileMapLayer = _layers.Ground
	var local := ground.to_local(point)
	var lo := ground.local_to_map(local - Vector2(11, 8))
	var hi := ground.local_to_map(local + Vector2(11, 3))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if not _cell_ok(Vector2i(x, y), water):
				return false
	return true


func _clear_path(point: Vector2, direction: Vector2, distance: float, water: bool) -> bool:
	for i in range(0, ceili(distance), 5):
		if not _fits(point + direction * i, water):
			return false
	return _fits(point + direction * distance, water)


func _spawn(view: Rect2, player: Vector2, water: bool) -> void:
	var area := view.grow_individual(-36, -85, -36, -50)
	if not area.has_area():
		return
	for attempt in 40:
		var p := area.position + area.size * Vector2(_rng.randf(), _rng.randf())
		if p.distance_to(player) < 80 or not _fits(p, water):
			continue
		var dir := Vector2.from_angle(_rng.randf_range(-0.55, 0.55))
		if _rng.randf() < 0.5:
			dir = -dir
		var count := _rng.randi_range(2, 4)
		var length := (count - 1) * GAP
		if not area.has_point(p - dir * length * STEP):
			continue
		if not _clear_path(p, -dir, length * STEP, water):
			continue
		if not _clear_path(p, dir, 26.0, water):
			continue
		var flock := Flock.new()
		flock.water = water
		flock.head = p
		flock.direction = dir
		flock.lifetime = _rng.randf_range(15.0, 27.0)
		var ducks := water or _rng.randf() < 0.35
		if ducks:
			flock.rows.append(Pose.SWIM if water else Pose.DUCK)
		else:
			flock.rows.append(Pose.HEN if _rng.randf() < 0.62 else Pose.ROOSTER)
		for i in range(1, count):
			var young := Pose.PADDLE if water else Pose.DUCKLING
			if not ducks:
				young = Pose.HEN if i == 1 and flock.rows[0] == Pose.ROOSTER else Pose.CHICK
			flock.rows.append(young)
		for i in length + 1:
			flock.trail.append(p - dir * i * STEP)
		_flocks.append(flock)
		return


func _move(flock: Flock, delta: float) -> void:
	flock.pause -= delta
	if flock.pause > 0:
		return
	if flock.remaining <= 0:
		for attempt in 12:
			var arc := 0.85 if attempt < 6 else PI
			var dir := flock.direction.rotated(_rng.randf_range(-arc, arc))
			var distance := _rng.randf_range(28, 84)
			if not _clear_path(flock.head, dir, distance, flock.water):
				continue
			# Avoid turning straight back through the rest of the flock.
			if dir.dot(flock.direction) < -0.7:
				continue
			flock.direction = dir
			flock.remaining = distance
			flock.speed = _rng.randf_range(13, 23) if flock.water else _rng.randf_range(39, 70)
			break
		if flock.remaining <= 0:
			flock.pause = 0.65
			return
	var travel := minf(flock.remaining, delta * flock.speed)
	flock.head += flock.direction * travel
	flock.remaining -= travel
	while flock.head.distance_to(flock.trail[0]) >= STEP:
		flock.trail.push_front(flock.trail[0].move_toward(flock.head, STEP))
		flock.trail.pop_back()
	if flock.remaining <= 0:
		flock.pause = _rng.randf_range(0.12, 0.55) if flock.water else _rng.randf_range(0.55, 2.1)


func _draw() -> void:
	for flock in _flocks:
		var alpha := clampf(minf(flock.age, flock.lifetime - flock.age) / 0.55, 0, 1)
		for i in flock.rows.size():
			var point := flock.head if i == 0 else flock.trail[i * GAP]
			var forward := flock.direction if i == 0 else flock.trail[i * GAP - 3] - point
			var beat := flock.age + i * 0.31
			var frame := int(beat * (4 if flock.water else 12)) % 6
			if flock.pause > 0:
				frame = [0, 6, 7, 6, 0, 0][int(beat * 7) % 6]
			draw_set_transform(point.round(), 0, Vector2(-1 if forward.x < 0 else 1, 1))
			var span := 9 if i == 0 or flock.rows[i] == Pose.HEN else 6
			if flock.water:
				for side in [-1, 1]:
					var wave := fmod(beat * 1.7, 1.0)
					var wake := Vector2(-span - roundf(6 * wave), side * (2 + roundf(2 * wave)))
					draw_line(wake, wake + Vector2(-5, side * 2), Color(0.83, 1, 1, alpha * (1 - wave)), 1)
				draw_rect(Rect2(-span, 0, 2 * span, 2), Color(0.08, 0.31, 0.43, 0.5 * alpha))
			else:
				draw_rect(Rect2(-span, -1, 2 * span, 3), Color(0.19, 0.11, 0.16, 0.36 * alpha))
			draw_texture_rect_region(SHEET, Rect2(Vector2(-16, -21), FRAME),
				Rect2(Vector2(frame, flock.rows[i]) * FRAME, FRAME), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
