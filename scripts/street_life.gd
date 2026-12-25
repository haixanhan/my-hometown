extends Node2D

const SPRITES: Texture2D = preload("res://assets/characters/street_life.png")
const VISITOR_SPRITES: Texture2D = preload("res://assets/characters/residents/visitors.png")
const TOWN_TRAFFIC: Texture2D = preload("res://assets/characters/town_traffic.png")
const LIVESTOCK: Texture2D = preload("res://assets/characters/suburb_livestock.png")
const INSECT_SPRITES: Texture2D = preload("res://assets/characters/field_insects.png")
const INSECT_FRAME := Vector2i(12, 8)
const INSECT_SPEED := 18.0
const LIVESTOCK_FRAME := Vector2i(64, 48)
const LIVESTOCK_ROWS := {&"buffalo": 0, &"cow": 2}
const TRAFFIC_FRAME := Vector2i(64, 56)
const VISITOR_FRAME := 40
const FRAME_SIZE := Vector2i(48, 32)
const FRAME_COUNT := 6
const BIRD_HEIGHT := 46.0
const TRAFFIC_LIMIT := 8
const RETAIN_MARGIN: float = 48.0
const MEDIUM_MARGIN: float = 240.0
const MEDIUM_STEP: float = 0.2
const FAR_STEP: float = 0.5
const ROAD_VEHICLES: Array[StringName] = [&"scooter", &"bicycle", &"cyclo", &"car"]
const MOTOR_VEHICLES: Array[StringName] = [&"scooter", &"car"]
const CITY_ROWS := {&"bicycle": 0, &"cyclo": 3, &"car": 6, &"vendor": 9}
const SPEED_RANGES := {
	&"scooter": Vector2(67, 94), &"bicycle": Vector2(51, 65),
	&"cyclo": Vector2(40, 53), &"car": Vector2(80, 106),
}
const VEHICLE_HALF_LENGTHS := {&"scooter": 17.0, &"bicycle": 18.0, &"cyclo": 25.0, &"car": 29.0}

class RouteActor:
	var id: String
	var kind: StringName
	var mode: StringName
	var route: Array[Vector2]
	var position: Vector2
	var target: int = 1
	var direction: int = 1
	var row: int
	var speed: float
	var wait: float = 0.0
	var animation_time: float
	var offscreen_time: float = 0.0
	var facing_left: bool
	var sprite: Sprite2D


class Visitor:
	var route := Curve2D.new()
	var bounds: Rect2
	var hours: Vector2
	var look: int
	var offset: float
	var direction := 1.0
	var waiting: float
	var facing := 0
	var gait := 0.0
	var sprite: Sprite2D


class Insect:
	var position: Vector2
	var velocity: Vector2
	var kind: int  # 0=butterfly, 1=dragonfly
	var frame_time: float = 0.0
	var life: float
	var sprite: Sprite2D


var _rng := RandomNumberGenerator.new()
var _player: Node2D
var _terrain: Node
var _clock: Node
var _weather: Node
var _actors: Array[RouteActor] = []
var _visitors: Array[Visitor] = []
var _insects: Array[Insect] = []
var _bird_spots: Array[Vector2] = []
var _lanes: Array = []
var _bird_wait: float = 4.0
var _traffic_wait: float = 3.0
var _lane_index: int = 0
var _vehicle_index: int = 0
var _last_minute: int = -1
var _time_rate: float = 1.0
var _time_limit: int = TRAFFIC_LIMIT
var _traffic_limit: int = TRAFFIC_LIMIT
var _traffic_speed: float = 1.0


func rebuild(layout: Dictionary, player: Node2D, terrain: Node, clock: Node, weather: Node) -> void:
	for insect: Insect in _insects:
		if insect.sprite != null:
			remove_child(insect.sprite)
			insect.sprite.queue_free()
	_insects.clear()
	for actor: RouteActor in _actors:
		_release_sprite(actor)
	_actors.clear()
	_bird_spots.clear()
	_player = player
	_terrain = terrain
	_clock = clock
	_weather = weather
	_lanes = layout.get("lanes", [])
	_lane_index = 0
	_vehicle_index = 0
	_bird_wait = _rng.randf_range(4.0, 9.0)
	_traffic_wait = _rng.randf_range(3.0, 6.0)
	for point: Array in layout.get("perches", []):
		_bird_spots.append(_point(point))
	for point: Array in layout.get("insects", []):
		var insect := Insect.new()
		insect.position = _point(point)
		insect.kind = _rng.randi_range(0, 1)
		insect.velocity = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.5, 0.5)).normalized() * INSECT_SPEED
		insect.life = _rng.randf_range(8.0, 16.0)
		_insects.append(insect)
	for pet: Dictionary in layout.get("pets", []):
		var route: Array[Vector2] = []
		for point: Array in pet["route"]:
			route.append(_point(point))
		var mode := StringName(pet["kind"])
		var livestock: bool = LIVESTOCK_ROWS.has(mode)
		var row: int = LIVESTOCK_ROWS.get(mode, 2 if mode == &"dog" else 4)
		var speed: float = _rng.randf_range(13.0, 21.0) if livestock else _rng.randf_range(24.0, 38.0)
		var animal: RouteActor = _spawn(&"pet", route, row, speed, mode)
		animal.id = pet["id"]
		if livestock:
			animal.wait = _rng.randf_range(0.9, 3.0)
	for route: Array[Vector2] in layout.get("vendors", []):
		_spawn(&"vendor", route, CITY_ROWS[&"vendor"], _rng.randf_range(22.0, 32.0), &"vendor")
	_configure_visitors(layout["visitors"])


func _process(delta: float) -> void:
	var minute: int = _clock.get_minutes()
	if minute != _last_minute:
		_last_minute = minute
		_update_traffic_hours(minute)
	var rain: float = _weather.rain_intensity()
	_traffic_speed = lerpf(1.0, 0.60, rain)
	_traffic_limit = maxi(1, roundi(_time_limit * lerpf(1.0, 0.57, rain)))

	var near: Rect2 = _terrain.entity_view()
	_update_visitors(delta, minute, rain, near)
	var medium: Rect2 = near.grow(MEDIUM_MARGIN)
	var retain: Rect2 = near.grow(RETAIN_MARGIN)
	var traffic_range: Rect2 = medium.grow(126.0)
	for index in range(_actors.size() - 1, -1, -1):
		var actor: RouteActor = _actors[index]
		if actor.kind == &"vehicle" and not traffic_range.has_point(actor.position):
			_release_sprite(actor)
			_actors.remove_at(index)
			continue
		if actor.kind == &"vendor" and (minute < 350 or minute >= 1170 or rain >= 0.72):
			_release_sprite(actor)
			continue
		var in_range: bool = (near if actor.sprite == null else retain).has_point(actor.position)
		if actor.kind != &"bird" and in_range:
			in_range = _terrain.is_position_active(actor.position)
		var step: float = _simulation_step(actor, delta, in_range, medium.has_point(actor.position))
		if step > 0.0 and not _advance(actor, step):
			_release_sprite(actor)
			_actors.remove_at(index)
			continue
		if in_range:
			_draw_actor(actor)
		else:
			_release_sprite(actor)

	# Update insects
	var near_rect: Rect2 = _terrain.entity_view()
	for index in range(_insects.size() - 1, -1, -1):
		var insect: Insect = _insects[index]
		insect.life -= delta
		if insect.life <= 0.0:
			if insect.sprite != null:
				remove_child(insect.sprite)
				insect.sprite.queue_free()
			_insects.remove_at(index)
			continue
		# Wander
		insect.velocity += Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-3.0, 3.0)) * delta
		var spd: float = insect.velocity.length()
		if spd > INSECT_SPEED * 1.5:
			insect.velocity = insect.velocity.normalized() * INSECT_SPEED * 1.5
		elif spd < INSECT_SPEED * 0.5:
			insect.velocity = insect.velocity.normalized() * INSECT_SPEED * 0.5
		insect.position += insect.velocity * delta
		insect.frame_time += delta * (6.0 if insect.kind == 0 else 10.0)
		# Draw if near
		if near_rect.grow(60.0).has_point(insect.position):
			if insect.sprite == null:
				var sprite := Sprite2D.new()
				sprite.texture = INSECT_SPRITES
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				sprite.region_enabled = true
				sprite.region_filter_clip_enabled = true
				sprite.z_index = 2
				sprite.scale = Vector2(1.0, 1.0)
				add_child(sprite)
				insect.sprite = sprite
			insect.sprite.global_position = insect.position
			var frame: int = int(insect.frame_time) % 2
			var col: int = frame + (insect.kind * 2)
			insect.sprite.region_rect = Rect2(col * INSECT_FRAME.x, insect.kind * INSECT_FRAME.y, INSECT_FRAME.x, INSECT_FRAME.y)
		else:
			if insect.sprite != null:
				remove_child(insect.sprite)
				insect.sprite.queue_free()
				insect.sprite = null
		_bird_wait -= delta
		if _bird_wait <= 0.0 and not _bird_spots.is_empty():
			_spawn_birds()
			_bird_wait = _rng.randf_range(12.0, 26.0)
	_traffic_wait -= delta * _time_rate * lerpf(1.0, 0.55, rain)
	if _traffic_wait <= 0.0 and not _lanes.is_empty():
		var spawned: bool = _spawn_traffic(minute, rain)
		_traffic_wait = _rng.randf_range(7.0, 11.0) if spawned else 1.4


func _spawn_traffic(minute: int, rain: float) -> bool:
	var vehicles := 0
	for actor: RouteActor in _actors:
		vehicles += int(actor.kind == &"vehicle")
	if vehicles >= _traffic_limit:
		return false
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	for attempt in _lanes.size():
		var lane: Dictionary = _lanes[_lane_index]
		_lane_index = (_lane_index + 1) % _lanes.size()
		var route: Array[Vector2] = _lane_near_camera(lane["points"], view)
		if route.is_empty():
			continue
		var choices: Array[StringName] = ROAD_VEHICLES
		if minute < 345 or minute >= 1240 or rain >= 0.65:
			choices = MOTOR_VEHICLES
		var mode: StringName = choices[_vehicle_index % choices.size()]
		# The single cross-town route has sections drawn as local alleys.
		if lane["id"] == "trung_tam/lanes/0" and mode == &"car":
			mode = &"scooter"
		if not _entry_is_clear(route[0], mode):
			continue
		_vehicle_index += 1
		var speed: Vector2 = SPEED_RANGES[mode]
		_spawn(&"vehicle", route, 6, _rng.randf_range(speed.x, speed.y), mode)
		return true
	return false


func _lane_near_camera(lane: Array, view: Rect2) -> Array[Vector2]:
	var incoming: Rect2 = view.grow(54.0)
	var route: Array[Vector2] = []
	for index in range(1, lane.size()):
		var start: Vector2 = _point(lane[index - 1])
		var finish: Vector2 = _point(lane[index])
		var steps: int = maxi(1, ceili(start.distance_to(finish) / 22.0))
		var previous: Vector2 = start
		for sample in range(steps + 1):
			var position: Vector2 = start.lerp(finish, float(sample) / steps)
			if incoming.has_point(position) and not view.grow(35.0).has_point(previous):
				route.append(previous)
				if previous.distance_squared_to(finish) > 4.0:
					route.append(finish)
				for next in range(index + 1, lane.size()):
					route.append(_point(lane[next]))
				return route if route.size() >= 2 else []
			previous = position
	return route


func _configure_visitors(entries: Array) -> void:
	for visitor: Visitor in _visitors:
		_release_visitor(visitor)
	_visitors.clear()
	for entry: Dictionary in entries:
		var hours: Variant = entry["hours"]
		var look: Variant = entry["look"]
		if not hours is Array or hours.size() != 2 or not (look is int or look is float):
			continue
		if not hours.all(func(hour: Variant) -> bool: return (hour is int or hour is float) and hour >= 0 and hour <= 1440):
			continue
		if look < 0 or look > 2 or hours[0] >= hours[1]:
			continue
		var visitor := Visitor.new()
		visitor.hours = Vector2(hours[0], hours[1])
		visitor.look = int(look)
		visitor.bounds = Rect2(entry["path"][0], Vector2.ZERO)
		for point: Vector2 in entry["path"]:
			visitor.route.add_point(point)
			visitor.bounds = visitor.bounds.expand(point)
		if visitor.route.get_baked_length() < 20.0:
			continue
		visitor.offset = visitor.route.get_baked_length() * _rng.randf_range(0.17, 0.83)
		visitor.waiting = _rng.randf_range(0.0, 2.5)
		_visitors.append(visitor)


func _update_visitors(delta: float, minute: int, rain: float, near: Rect2) -> void:
	for visitor: Visitor in _visitors:
		var position: Vector2 = visitor.route.sample_baked(visitor.offset)
		if not near.grow(60.0).intersects(visitor.bounds.grow(1.0)) or not _terrain.is_position_active(position):
			_release_visitor(visitor)
			continue
		var scheduled: bool = minute >= visitor.hours.x and minute < visitor.hours.y and rain < 0.65
		if not scheduled and visitor.sprite == null:
			continue
		if visitor.sprite == null:
			visitor.sprite = Sprite2D.new()
			visitor.sprite.add_to_group("marker_occluder")
			visitor.sprite.texture = VISITOR_SPRITES
			visitor.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			visitor.sprite.region_enabled = true
			visitor.sprite.region_filter_clip_enabled = true
			visitor.sprite.offset.y = -14.0
			visitor.sprite.modulate.a = 0.0
			add_child(visitor.sprite)
		var alpha: float = move_toward(visitor.sprite.modulate.a, 1.0 if scheduled else 0.0, delta * 1.85)
		visitor.sprite.modulate.a = alpha
		if alpha <= 0.0:
			_release_visitor(visitor)
			continue
		var frame := 0
		visitor.waiting = maxf(0.0, visitor.waiting - delta)
		if is_zero_approx(visitor.waiting):
			var limit: float = visitor.route.get_baked_length()
			var next: float = clampf(visitor.offset + visitor.direction * (24.0 + visitor.look * 4.0) * delta, 0.0, limit)
			var step: Vector2 = visitor.route.sample_baked(next)
			var travel: Vector2 = step - position
			var player_offset: Vector2 = _player.global_position - position
			if player_offset.length_squared() > 18.0 * 18.0 or player_offset.dot(travel) < 0.0:
				visitor.offset = next
				position = step
				if travel.length_squared() > 0.001:
					visitor.facing = (2 if travel.x > 0.0 else 1) if absf(travel.x) >= absf(travel.y) else (0 if travel.y > 0.0 else 3)
					visitor.gait += delta * 8.0
					frame = int(visitor.gait) % FRAME_COUNT
			if is_zero_approx(visitor.offset) or is_equal_approx(visitor.offset, limit):
				visitor.direction = 1.0 if is_zero_approx(visitor.offset) else -1.0
				visitor.waiting = _rng.randf_range(1.6, 4.3)
		visitor.sprite.global_position = position
		visitor.sprite.region_rect = Rect2(frame * VISITOR_FRAME,
			(visitor.look * 4 + visitor.facing) * VISITOR_FRAME, VISITOR_FRAME, VISITOR_FRAME)


func _release_visitor(visitor: Visitor) -> void:
	if visitor.sprite != null:
		remove_child(visitor.sprite)
		visitor.sprite.queue_free()
		visitor.sprite = null


func _update_traffic_hours(minute: int) -> void:
	if (minute >= 390 and minute < 540) or (minute >= 990 and minute < 1140):
		_time_rate = 1.65
		_time_limit = TRAFFIC_LIMIT
	elif minute < 330 or minute >= 1320:
		_time_rate = 0.33
		_time_limit = 2
	else:
		_time_rate = 1.0
		_time_limit = 5


func _simulation_step(actor: RouteActor, delta: float, near: bool, medium: bool) -> float:
	if near:
		var step: float = delta + actor.offscreen_time
		actor.offscreen_time = 0.0
		return step
	if not medium and actor.kind in [&"pet", &"vendor"]:
		actor.offscreen_time = 0.0
		return 0.0
	actor.offscreen_time += delta
	var interval: float = MEDIUM_STEP if medium else FAR_STEP
	if actor.offscreen_time < interval:
		return 0.0
	var step: float = actor.offscreen_time
	actor.offscreen_time = 0.0
	return step


func _advance(actor: RouteActor, delta: float) -> bool:
	var idle: bool = actor.wait > 0.0
	if idle:
		actor.wait = maxf(0.0, actor.wait - delta)
		if actor.kind != &"vendor":
			actor.animation_time += delta * 4.0
		return true

	var target: Vector2 = actor.route[actor.target]
	var travel: Vector2 = target - actor.position
	if absf(travel.x) > 0.5:
		actor.facing_left = travel.x < 0.0
	var distance: float = actor.speed * delta
	if actor.kind == &"vehicle":
		_update_vehicle_facing(actor, travel)
		distance = _traffic_travel(actor, target, distance * _traffic_speed)
	elif actor.kind == &"vendor":
		_update_vehicle_facing(actor, travel)
		var to_player: Vector2 = _player.global_position - actor.position
		if to_player.length_squared() < 24.0 * 24.0 and to_player.dot(travel) > 0.0:
			distance = 0.0
	actor.position = actor.position.move_toward(target, distance)
	actor.animation_time += 9.0 * distance / actor.speed
	if not actor.position.is_equal_approx(target):
		return true
	var at_end: bool = actor.target == actor.route.size() - 1
	var patrol: bool = actor.kind in [&"pet", &"vendor"]
	if at_end and not patrol:
		return false
	if patrol and (at_end or actor.target == 0):
		actor.direction = -1 if at_end else 1
		actor.wait = _rng.randf_range(2.5, 6.5) if LIVESTOCK_ROWS.has(actor.mode) else _rng.randf_range(1.4, 4.0)
	actor.target += actor.direction
	return true


func _entry_is_clear(entry: Vector2, mode: StringName) -> bool:
	for actor: RouteActor in _actors:
		if actor.kind == &"vehicle" and actor.position.distance_to(entry) < _vehicle_gap(mode, actor.mode) + 20.0:
			return false
	return true


func _vehicle_gap(first: StringName, second: StringName) -> float:
	return float(VEHICLE_HALF_LENGTHS[first]) + float(VEHICLE_HALF_LENGTHS[second]) + 9.0


func _traffic_travel(actor: RouteActor, target: Vector2, distance: float) -> float:
	var position: Vector2 = actor.position
	var direction: Vector2 = position.direction_to(target)
	var player_offset: Vector2 = _player.global_position - position
	var ahead: float = player_offset.dot(direction)
	var travel: float = distance
	var stop_at: float = float(VEHICLE_HALF_LENGTHS[actor.mode]) + 9.0
	if absf(player_offset.cross(direction)) < 18.0 and ahead > -4.0 and ahead < stop_at + 44.0:
		travel = minf(distance * smoothstep(stop_at, stop_at + 44.0, ahead), maxf(0.0, ahead - stop_at))
	for other: RouteActor in _actors:
		if other == actor or other.kind != &"vehicle":
			continue
		var offset: Vector2 = other.position - position
		var gap: float = offset.dot(direction)
		if absf(offset.cross(direction)) < 15.0 and gap > 0.0:
			var clearance: float = _vehicle_gap(actor.mode, other.mode)
			travel = minf(travel, minf(distance * smoothstep(clearance, clearance + 44.0, gap), maxf(0.0, gap - clearance)))
	return travel


func _update_vehicle_facing(actor: RouteActor, travel: Vector2) -> void:
	var base: int = CITY_ROWS.get(actor.mode, 6)
	if absf(travel.x) >= absf(travel.y):
		actor.row = base
		actor.facing_left = travel.x < 0.0
	else:
		actor.row = base + (1 if travel.y > 0.0 else 2)
		actor.facing_left = false


func _spawn_birds() -> void:
	var closest: Array[Vector2] = []
	for spot: Vector2 in _bird_spots:
		if spot.distance_to(_player.global_position) < 265.0:
			closest.append(spot)
	var origin: Vector2 = _player.global_position + Vector2(_rng.randf_range(-100.0, 100.0), -BIRD_HEIGHT)
	if not closest.is_empty():
		origin = closest[_rng.randi_range(0, closest.size() - 1)]
	var direction: float = -1.0 if _rng.randf() < 0.5 else 1.0
	for index in range(_rng.randi_range(2, 3)):
		var start: Vector2 = origin + Vector2(-index * 12.0 * direction, index * 5.0)
		var rise := Vector2(direction * 46.0, -32.0)
		var bird: RouteActor = _spawn(&"bird", [start, start + rise, start + Vector2(direction * 375.0, -77.0)], 0, 63.0 + index * 5.0)
		bird.facing_left = direction < 0.0
		bird.wait = 2.0 + index * 0.17 if not closest.is_empty() else 0.0


func _spawn(kind: StringName, route: Array[Vector2], row: int, speed: float, mode: StringName = &"") -> RouteActor:
	var actor := RouteActor.new()
	actor.kind = kind
	actor.mode = mode
	actor.route = route
	actor.position = route[0]
	actor.row = row
	actor.speed = speed
	actor.animation_time = _rng.randf_range(0.0, 5.0)
	actor.facing_left = route[1].x < route[0].x
	if kind in [&"vehicle", &"vendor"]:
		_update_vehicle_facing(actor, route[1] - route[0])
	_actors.append(actor)
	return actor


func _draw_actor(actor: RouteActor) -> void:
	var city_atlas: bool = CITY_ROWS.has(actor.mode)
	var livestock: bool = LIVESTOCK_ROWS.has(actor.mode)
	var cell: Vector2i = LIVESTOCK_FRAME if livestock else (TRAFFIC_FRAME if city_atlas else FRAME_SIZE)
	if actor.sprite == null:
		var sprite := Sprite2D.new()
		sprite.texture = LIVESTOCK if livestock else (TOWN_TRAFFIC if city_atlas else SPRITES)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.region_enabled = true
		sprite.region_filter_clip_enabled = true
		sprite.offset.y = -5.0 if actor.kind == &"bird" else (-18.0 if city_atlas else (-15.0 if livestock else -12.0))
		if actor.kind == &"bird":
			sprite.z_index = 2
		add_child(sprite)
		actor.sprite = sprite
	actor.sprite.global_position = actor.position
	actor.sprite.flip_h = actor.facing_left
	var frame_x: int = int(actor.animation_time) % FRAME_COUNT
	var frame_y: int = actor.row + int(actor.wait > 0.0 and not city_atlas)
	actor.sprite.region_rect = Rect2(Vector2(cell.x * frame_x, cell.y * frame_y), Vector2(cell))
	if actor.kind == &"vehicle":
		var near_end: float = minf(actor.position.distance_to(actor.route[0]), actor.position.distance_to(actor.route[-1]))
		actor.sprite.modulate.a = smoothstep(0.0, 52.0, near_end)


func _release_sprite(actor: RouteActor) -> void:
	if actor.sprite == null:
		return
	remove_child(actor.sprite)
	actor.sprite.queue_free()
	actor.sprite = null


func status_counts() -> Dictionary:
	var counts: Dictionary = {"vehicles": 0, "near_vehicles": 0, "near_animals": 0,
		"traffic_limit": _traffic_limit, "near_visitors": 0, "near_vendors": 0}
	for visitor: Visitor in _visitors:
		counts["near_visitors"] += int(visitor.sprite != null)
	for actor: RouteActor in _actors:
		if actor.kind == &"vehicle":
			counts["vehicles"] += 1
			counts["near_vehicles"] += int(actor.sprite != null)
		elif actor.kind == &"vendor":
			counts["near_vendors"] += int(actor.sprite != null)
		else:
			counts["near_animals"] += int(actor.sprite != null)
	return counts


func _point(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))
