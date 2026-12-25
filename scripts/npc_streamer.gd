extends Node

const ROUTINES = preload("res://scripts/daily_routines.gd")

enum Level { FAR, MEDIUM, NEAR }

const MEDIUM_MARGIN: float = 240.0
const RETAIN_MARGIN: float = 48.0
const ROUTINE_SPEED: float = 43.0

class NpcState:
	var data: Dictionary
	var actor: Area2D
	var scene_position: Vector2
	var anchor: Vector2
	var performance: Dictionary = {}
	var level: Level = Level.FAR
	var built_in: bool
	var failed: bool
	var route: Curve2D
	var route_length: float
	var routine_progress: float = 0.0
	var routine_target: float = 0.0
	var activity: int = ROUTINES.Activity.WORK

var positions: Dictionary = {}
var _states: Dictionary = {}
var _world_root: Node2D
var _interaction: Node
var _shop: Control
var _terrain: Node
var _indoor_keeper: NpcState
var _routines: ROUTINES
var _clock: Node
var _weather: Node
var _walking: Array[NpcState] = []


func configure(
	records: Array, world_root: Node2D, interaction: Node, shop: Control, terrain: Node
) -> bool:
	_world_root = world_root
	_interaction = interaction
	_shop = shop
	_terrain = terrain
	for data: Dictionary in records:
		var id: String = data["id"]
		var state := NpcState.new()
		state.data = data
		state.actor = _world_root.get_node_or_null(NodePath(id)) as Area2D
		state.built_in = state.actor != null
		var path: String = data.get("scene_path", "")
		if _states.has(id) or (not state.built_in and not ResourceLoader.exists(path, "PackedScene")):
			push_error("Invalid outdoor NPC: " + id)
			return false
		state.scene_position = Vector2(data["position"][0], data["position"][1])
		state.anchor = Vector2(data["anchor"][0], data["anchor"][1])
		if state.built_in:
			state.actor.global_position = state.scene_position
			_configure_identity(state.actor, data)
			_set_active(state.actor, false)
		_states[id] = state
		positions[id] = state.anchor
	return true


func configure_routines(routines: ROUTINES, clock: Node, weather: Node, walkable: Callable) -> void:
	_routines = routines
	_clock = clock
	_weather = weather
	set_physics_process(false)
	for id: String in _states:
		var state: NpcState = _states[id]
		var route: Curve2D = routines.route_for(id)
		if route == null:
			continue
		var length: float = route.get_baked_length()
		if length <= 0.0:
			continue
		var samples: int = ceili(length / 4.0)
		var safe: bool = true
		for index in range(samples + 1):
			var point: Vector2 = state.anchor + route.sample_baked(length * float(index) / samples)
			if not walkable.call(point):
				push_warning("Blocked daily route for %s at %s" % [id, point])
				safe = false
				break
		if safe:
			state.route = route
			state.route_length = length


func refresh(near: Rect2) -> void:
	var medium: Rect2 = near.grow(MEDIUM_MARGIN)
	var retain: Rect2 = near.grow(RETAIN_MARGIN)
	var pinned: bool = _conversation_in_progress()
	var minute: int = _clock.get_minutes()
	var rainy: bool = _weather.is_heavy_rain()
	_walking.clear()
	for state: NpcState in _states.values():
		if state == _indoor_keeper:
			continue
		if state.actor != null:
			state.scene_position = state.actor.global_position
			var sprite: AnimatedSprite2D = _sprite(state.actor)
			state.anchor = sprite.global_position if sprite != null else state.scene_position
			positions[state.data["id"]] = state.anchor
		if state.failed:
			continue
		if state.level == Level.NEAR and pinned:
			_present_activity(state, state.activity)
			continue
		var activity: Vector2i = _routines.activity_at(state.data["id"], minute, rainy)
		state.activity = activity.x
		state.routine_target = float(activity.y)
		var travelling: bool = state.route != null and not is_equal_approx(state.routine_progress, state.routine_target)
		if travelling and not retain.has_point(state.anchor):
			var destination: Vector2 = state.anchor + _route_shift(state, state.routine_target)
			if not retain.has_point(destination):
				_move_along_route(state, state.routine_target, false)
				travelling = false
		var near_margin: float = RETAIN_MARGIN if state.level == Level.NEAR else 0.0
		var far_margin: float = RETAIN_MARGIN if state.level != Level.FAR else 0.0
		var next := Level.FAR
		if near.grow(near_margin).has_point(state.anchor) and _terrain.is_position_active(state.anchor):
			next = Level.NEAR
		elif medium.grow(far_margin).has_point(state.anchor):
			next = Level.MEDIUM
		if next != state.level:
			_apply_level(state, next)
			state.level = next
		if state.failed:
			continue
		if travelling:
			_walking.append(state)
		elif state.level == Level.NEAR:
			_present_activity(state, state.activity)
	set_physics_process(not _walking.is_empty())


func _physics_process(delta: float) -> void:
	if _conversation_in_progress():
		return
	for index in range(_walking.size() - 1, -1, -1):
		var state: NpcState = _walking[index]
		var progress: float = move_toward(state.routine_progress, state.routine_target, ROUTINE_SPEED * delta / state.route_length)
		var near: bool = state.level == Level.NEAR
		var movement: Vector2 = _move_along_route(state, progress, near)
		if is_equal_approx(state.routine_progress, state.routine_target):
			_walking.remove_at(index)
			if near:
				_present_activity(state, state.activity)
		elif near:
			var activity: int = ROUTINES.Activity.REST if movement.is_zero_approx() else ROUTINES.Activity.WALK
			_present_activity(state, activity, movement)
	set_physics_process(not _walking.is_empty())


func _move_along_route(state: NpcState, progress: float, require_terrain: bool) -> Vector2:
	var shift: Vector2 = _route_shift(state, progress)
	if require_terrain and not _terrain.is_position_active(state.anchor + shift):
		return Vector2.ZERO
	state.routine_progress = progress
	state.scene_position += shift
	state.anchor += shift
	positions[state.data["id"]] = state.anchor
	if state.actor != null:
		state.actor.global_position = state.scene_position
	return shift


func _route_shift(state: NpcState, progress: float) -> Vector2:
	return (
		state.route.sample_baked(progress * state.route_length)
		- state.route.sample_baked(state.routine_progress * state.route_length)
	)


func _present_activity(state: NpcState, activity: int, direction: Vector2 = Vector2.ZERO) -> void:
	var sprite: AnimatedSprite2D = _sprite(state.actor)
	if sprite != null and sprite.has_method("set_daily_activity"):
		sprite.call("set_daily_activity", activity, direction, state.activity == ROUTINES.Activity.SHELTER)


func _conversation_in_progress() -> bool:
	return bool(_interaction.get("dialogue_open")) or _shop.visible


func _apply_level(state: NpcState, next: Level) -> void:
	if next == Level.FAR and not state.built_in:
		var sprite: AnimatedSprite2D = _sprite(state.actor)
		if sprite != null and sprite.has_method("capture_streaming_state"):
			state.performance = sprite.call("capture_streaming_state")
		_set_active(state.actor, false)
		_world_root.remove_child(state.actor)
		state.actor.queue_free()
		state.actor = null
		return
	if state.actor == null:
		state.actor = _spawn(state)
		if state.actor == null:
			state.failed = true
			return
	_set_active(state.actor, next == Level.NEAR)


func _spawn(state: NpcState) -> Area2D:
	var scene := ResourceLoader.load(state.data["scene_path"], "PackedScene") as PackedScene
	if scene == null:
		push_error("Could not load outdoor NPC scene: " + str(state.data["id"]))
		return null
	var instance: Node = scene.instantiate()
	var actor := instance as Area2D
	if actor == null:
		if instance != null:
			instance.free()
		push_error("Outdoor NPC scene requires an Area2D root: " + str(state.data["id"]))
		return null
	actor.name = state.data["id"]
	actor.position = _world_root.to_local(state.scene_position)
	actor.process_mode = Node.PROCESS_MODE_DISABLED
	actor.hide()
	_world_root.add_child(actor)
	if actor.has_method("configure_from_area_data") and not actor.call("configure_from_area_data", state.data):
		_world_root.remove_child(actor)
		actor.queue_free()
		return null
	_configure_identity(actor, state.data)
	var sprite: AnimatedSprite2D = _sprite(actor)
	if sprite != null and not state.performance.is_empty():
		sprite.call("restore_streaming_state", state.performance)
	return actor


func _configure_identity(actor: Area2D, data: Dictionary) -> void:
	actor.add_to_group("area_npc")
	actor.set_meta("area_id", data["region"])


func _set_active(actor: Area2D, active: bool) -> void:
	if not active:
		_interaction.call("unregister_npc", actor)
		if "player_nearby" in actor:
			actor.set("player_nearby", false)
		if actor.has_method("clear_return_overlaps"):
			actor.call("clear_return_overlaps")
	actor.visible = active
	actor.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


func _sprite(actor: Area2D) -> AnimatedSprite2D:
	return actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


func place_indoor_keeper(id: String, position: Vector2) -> void:
	var state: NpcState = _states.get(id)
	if state == null or not state.built_in:
		push_warning("Interior keeper requires a built-in NPC: " + id)
		return
	_indoor_keeper = state
	state.actor.global_position = position
	_set_active(state.actor, true)
	refresh_indoor_activity(_clock.get_minutes())


func refresh_indoor_activity(minute: int) -> void:
	if _indoor_keeper != null:
		_indoor_keeper.activity = _routines.activity_at(_indoor_keeper.data["id"], minute, false).x
		_present_activity(_indoor_keeper, _indoor_keeper.activity)


func return_indoor_keeper() -> void:
	if _indoor_keeper == null:
		return
	_set_active(_indoor_keeper.actor, false)
	_indoor_keeper.actor.global_position = _indoor_keeper.scene_position
	_indoor_keeper = null


func get_save_data() -> Dictionary:
	var saved: Dictionary = {}
	for id: String in _states:
		var state: NpcState = _states[id]
		var position: Vector2 = state.scene_position
		var performance: Dictionary = state.performance
		if state.actor != null:
			if state != _indoor_keeper:
				position = state.actor.global_position
			var sprite: AnimatedSprite2D = _sprite(state.actor)
			if sprite != null and sprite.has_method("capture_streaming_state"):
				performance = sprite.call("capture_streaming_state")
		var original: Array = state.data["position"]
		if performance.is_empty() and position == Vector2(original[0], original[1]) and is_zero_approx(state.routine_progress):
			continue
		saved[id] = {"position": {"x": position.x, "y": position.y}, "performance": performance}
		if not is_zero_approx(state.routine_progress):
			saved[id]["routine_progress"] = state.routine_progress
	return saved


func restore_save_data(saved: Dictionary, layout: RefCounted) -> void:
	for id: String in saved:
		var state: NpcState = _states.get(id)
		if state == null:
			continue
		var npc: Dictionary = saved[id]
		var position := Vector2(npc["position"]["x"], npc["position"]["y"])
		# Only rebase the former homes and their old daily walks. Preserve custom positions.
		if (id == "NPC_BacTu" and position == Vector2(660, 163)) or (
			id == "NPC_BaSau" and Rect2(505, 152, 29, 50).has_point(position)) or (
			id == "NPC_CoHanh" and Rect2(2755, 456, 45, 11).has_point(position)):
			state.performance = npc["performance"]
			continue
		var anchor: Vector2 = state.anchor + (position - state.scene_position)
		if not layout.region_at(anchor).is_empty():
			state.scene_position = position
			state.anchor = anchor
			positions[id] = anchor
			if state.route != null:
				var progress: float = float(npc.get("routine_progress", 0.0))
				var origin := Vector2(state.data["anchor"][0], state.data["anchor"][1])
				var expected: Vector2 = origin + state.route.sample_baked(progress * state.route_length)
				if expected.distance_squared_to(anchor) <= 1.0:
					state.routine_progress = progress
				else:
					state.route = null
		state.performance = npc["performance"]
		if state.actor != null:
			state.actor.global_position = state.scene_position
			var sprite: AnimatedSprite2D = _sprite(state.actor)
			if sprite != null and not state.performance.is_empty() and sprite.has_method("restore_streaming_state"):
				sprite.call("restore_streaming_state", state.performance)


func status_counts() -> Dictionary:
	var counts: Dictionary = {"near": 0, "medium": 0, "far": 0, "failed": 0}
	for state: NpcState in _states.values():
		if state == _indoor_keeper:
			counts["near"] += 1
		elif state.failed:
			counts["failed"] += 1
		else:
			counts[["far", "medium", "near"][state.level]] += 1
	return counts
