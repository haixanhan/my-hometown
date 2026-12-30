extends Node2D

const SHEET: Texture2D = preload("res://assets/characters/field_insects.png")
const FRAME := Vector2(16, 12)
const REGIONS := ["canh_dong","ngoai_o","cong_vien","bo_song","truong_hoc","neighborhood","cho","trung_tam","ben_xe"]
const LIMITS := [5,5,6,6,4,3,2,2,2]
const ROWS := [[0,1,5,6,7],[2,3,8,9],[4]]
const SHADOW := Color(0.17, 0.12, 0.18, 0.36)
enum Species { BUTTERFLY, DRAGONFLY, FROG }


class Animal:
	var species: Species
	var row: int
	var point: Vector2
	var origin: Vector2
	var target: Vector2
	var age := 0.0
	var lifetime: float
	var phase: float
	var elapsed := 0.0
	var duration := 0.0
	var rest := 0.0
	var left := false
	var startled := 0.0


var _rng := RandomNumberGenerator.new()
var _animals: Array[Animal] = []
var _habitats: Array[Rect2i] = []
var _layers: Dictionary
var _spawn_in := 0.0
var _burst_wait := 20.0
var _flight := false
var _region := -1


func configure(world: RefCounted, layers: Dictionary) -> void:
	name = "FieldWildlife"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	_layers = layers
	_animals.clear()
	_habitats.clear()
	for region: String in REGIONS:
		_habitats.append(world.cells_for(region) if world.has_region(region) else Rect2i())
	_spawn_in = 0.0
	queue_redraw()


func _habitat(point: Vector2) -> int:
	var ground: TileMapLayer = _layers["Ground"]
	var cell := ground.local_to_map(ground.to_local(point))
	for i in _habitats.size():
		if _habitats[i].has_point(cell):
			return i
	return -1


func _suitable(point: Vector2) -> bool:
	var ground: TileMapLayer = _layers["Ground"]
	var cell := ground.local_to_map(ground.to_local(point))
	if _layers["Buildings"].get_cell_source_id(cell) >= 0 or ground.get_cell_source_id(cell) < 0:
		return false
	var road: TileData = _layers["Roads"].get_cell_tile_data(cell)
	if road != null:
		return _region >= 2 and road.get_custom_data("navigation_surface") == "walk" and _layers["Props"].get_cell_source_id(cell) < 0
	var props: TileMapLayer = _layers["Props"]
	if props.get_cell_source_id(cell) >= 0:
		# Wildflowers and tufts are part of the meadow.
		if props.get_cell_source_id(cell) != 7 or props.get_cell_atlas_coords(cell) not in [
				Vector2i(6, 9), Vector2i(7, 9), Vector2i(3, 10)]:
			return false
	var uv := ground.get_cell_atlas_coords(cell)
	match ground.get_cell_source_id(cell):
		0: return uv.x < 2 and uv.y in [0, 6]
		7: return uv.y == 0 and uv.x in [6, 7]
		8: return uv.y == 1 and uv.x < 3
	return false


func advance(delta: float, minute: int, rain: float, player: Vector2) -> void:
	var region := _habitat(player)
	_region = region
	if region < 0:
		if not _animals.is_empty():
			_animals.clear()
			queue_redraw()
		_spawn_in = 0.0
		return
	var flying := minute >= 360 and minute < 1140 and rain < 0.65
	_flight = flying
	_burst_wait -= delta
	var density: float = [0.4,0.75,1.0][AudioManager.density]
	var limit := ceili(LIMITS[region]*density*(1.0-0.6*rain)) if flying else (2 if region < 2 else 0)
	# The streamer's retention window can span a camera transition or a map edge.
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var retained := view.grow(18)
	var redraw := not _animals.is_empty()
	for i in range(_animals.size() - 1, -1, -1):
		var animal := _animals[i]
		animal.age += delta
		if (not flying and animal.species != Species.FROG) or (i>=limit and _burst_wait<60):
			animal.lifetime = minf(animal.lifetime, animal.age + 0.45)
		if animal.age >= animal.lifetime or not retained.has_point(animal.point) \
				or _habitat(animal.point) != region or not _suitable(animal.point):
			_animals.remove_at(i)
			continue
		animal.startled -= delta
		if animal.species != Species.FROG and animal.startled <= 0 and animal.point.distance_squared_to(player) < 32*32:
			animal.startled = 1.2
			animal.rest = 0
			_choose_target(animal,region,player.direction_to(animal.point))
		_move(animal, delta, region)
	_spawn_in -= delta
	if _spawn_in <= 0.0 and _animals.size() < limit:
		_spawn(view, player, region, flying)
		_spawn_in = _rng.randf_range(0.25, 0.55)
	if redraw or not _animals.is_empty():
		queue_redraw()


func _spawn(view: Rect2, player: Vector2, region: int, flying: bool) -> void:
	# Draw from the visible interior, leaving the HUD edges and the player clear.
	var area := view.grow_individual(-48, -93, -48, -58)
	if not area.has_area():
		return
	for attempt in 24:
		var point := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
		if point.x < view.position.x + 114 and point.y > view.end.y - 125:
			continue
		if point.distance_to(player) < 48 or _habitat(point) != region or not _suitable(point):
			continue
		if attempt < 15 and _layers["Roads"].get_cell_source_id(_layers["Ground"].local_to_map(point)) >= 0:
			continue
		var crowded := false
		var counts := [0, 0, 0]
		for other in _animals:
			crowded = crowded or point.distance_to(other.point) < 66
			counts[other.species] += 1
		if crowded:
			continue
		var animal := Animal.new()
		animal.species = Species.FROG
		if flying:
			# Variety without synchronizing the order or location of arrivals.
			var rare: int = counts.min() if region < 2 else mini(counts[0],counts[1])
			var choices: Array[Species] = []
			for species: Species in [Species.BUTTERFLY, Species.DRAGONFLY, Species.FROG]:
				if counts[species] == rare and (species != Species.FROG or region < 2):
					choices.append(species)
			if region >= 2 and choices.size() == 2:
				choices.append(Species.DRAGONFLY if region == 3 else Species.BUTTERFLY)
			animal.species = choices[_rng.randi_range(0, choices.size()-1)]
		animal.row = ROWS[animal.species][_rng.randi_range(0,ROWS[animal.species].size()-1)]
		animal.point = point
		animal.lifetime = _rng.randf_range(9, 17)
		animal.phase = _rng.randf_range(0, TAU)
		animal.rest = _rng.randf_range(0.15, 0.65)
		_animals.append(animal)
		return


func flutter(point: Vector2) -> bool:
	if not _flight or _region < 0 or _burst_wait > 0 or _habitat(point) != _region or not _suitable(point):
		return false
	_burst_wait = 65
	# Retain frogs and a dragonfly in the two rural habitats.
	var cap := 5 if _region<2 else 7
	var count := mini(3+AudioManager.density,3 if _region<2 else 5)
	for species in [Species.BUTTERFLY, Species.DRAGONFLY]:
		for i in range(_animals.size()-1,-1,-1):
			if _animals.size()+count<=cap:
				break
			if _animals[i].species==species:
				_animals.remove_at(i)
	count = mini(count,cap-_animals.size())
	for i in count:
		var animal := Animal.new()
		animal.species = Species.BUTTERFLY
		animal.row = ROWS[0][i]
		animal.point = point
		animal.phase = i*1.7
		animal.lifetime = _rng.randf_range(3,5)
		animal.startled = 1.1
		_choose_target(animal,_region,Vector2.from_angle(i*1.36))
		_animals.append(animal)
	return true


func _move(animal: Animal, delta: float, region: int) -> void:
	if animal.rest > 0.0:
		animal.rest -= delta
		if animal.rest > 0.0:
			return
		_choose_target(animal, region)
		return
	animal.elapsed = minf(animal.elapsed + delta, animal.duration)
	var t := animal.elapsed / animal.duration
	if animal.species != Species.FROG:
		t = smoothstep(0.0, 1.0, t)
	animal.point = animal.origin.lerp(animal.target, t)
	if animal.elapsed >= animal.duration:
		match animal.species:
			Species.BUTTERFLY: animal.rest = _rng.randf_range(0.15, 1.25)
			Species.DRAGONFLY: animal.rest = _rng.randf_range(0.45, 1.35)
			Species.FROG: animal.rest = _rng.randf_range(1.0, 3.0)


func _choose_target(animal: Animal, region: int, away := Vector2.ZERO) -> void:
	var frog := animal.species == Species.FROG
	for attempt in 8:
		var direction := Vector2.from_angle(_rng.randf_range(0, TAU))
		if away != Vector2.ZERO:
			direction = away.rotated(_rng.randf_range(-1.25,1.25))
		var distance := _rng.randf_range(14, 27) if frog else _rng.randf_range(22, 54)
		var target := animal.point + direction * distance
		if _habitat(target) != region or not _suitable(target):
			continue
		if not _suitable(animal.point.lerp(target, 0.33)) or not _suitable(animal.point.lerp(target, 0.67)):
			continue
		animal.origin = animal.point
		animal.target = target
		animal.left = direction.x < 0
		animal.elapsed = 0.0
		match animal.species:
			Species.BUTTERFLY: animal.duration = distance / (55.0 if animal.startled > 0 else 20.0 + animal.row)
			Species.DRAGONFLY: animal.duration = distance / (145.0 if animal.startled > 0 else 80.0 + animal.row*3)
			Species.FROG: animal.duration = 0.36
		return
	animal.rest = 0.6


func _draw() -> void:
	for animal in _animals:
		var beat := animal.age + animal.phase
		var offset := Vector2.ZERO
		var frame := 0
		match animal.species:
			Species.BUTTERFLY:
				offset = Vector2(3*sin(beat*4), -12 + 3*sin(beat*6))
				frame = int(beat*13) % 4
			Species.DRAGONFLY:
				offset.y = -15 + sin(beat*5)
				frame = int(beat*22) % 4
			Species.FROG:
				if animal.rest > 0.0:
					frame = 1 if animal.rest < 0.13 else 0
				else:
					var t := animal.elapsed / animal.duration
					offset.y = -36.0*t*(1.0-t)
					frame = 2 if t < 0.72 else 3
		var alpha := clampf(minf(animal.age, animal.lifetime-animal.age)/0.4, 0.0, 1.0)
		if animal.rest > 0.55 and animal.species != Species.FROG:
			offset *= .3
			frame = int(beat*4)%4
		var shadow := SHADOW
		shadow.a *= alpha * (1.0 + offset.y/30.0)
		draw_rect(Rect2(animal.point.round() + Vector2(-2, 0), Vector2(7, 2)), shadow)
		var facing := Vector2(-1, 1) if animal.left else Vector2.ONE
		draw_set_transform((animal.point + offset).round(), 0, facing)
		var uv := Vector2(frame, animal.row) * FRAME
		draw_texture_rect_region(SHEET, Rect2(Vector2(-8, -10), FRAME), Rect2(uv, FRAME), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
