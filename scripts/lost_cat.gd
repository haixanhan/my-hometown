extends CharacterBody2D

const QUEST_ID: String = "find_lost_cat"
const NOT_FOUND: String = "not_found"
const FOLLOWING: String = "following"
const FOLLOW_SPEED: float = 140.0
const FOLLOW_DISTANCE: float = 34.0
const STOP_DISTANCE: float = 24.0
const RECOVERY_DISTANCE: float = 240.0
const FOLLOW_STALL_SECONDS: float = 1.0
const ALERT_DISTANCE: float = 106.0
const TROT_SPEED: float = 77.0
const FLEE_SPEED: float = 176.0
const FACINGS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const WALK_STRIDE := 32.0
const RUN_STRIDE := 48.0

@onready var body_collision_shape: CollisionShape2D = \
	get_node_or_null("CollisionShape2D") as CollisionShape2D
@onready var interaction_area: Area2D = \
	get_node_or_null("InteractionArea") as Area2D
@onready var dialogue_manager: CanvasLayer = \
	get_node_or_null("../UI") as CanvasLayer
@onready var interaction_manager: Node = \
	get_node_or_null("../UI/InteractionManager")
@onready var _area_manager: Node = get_node_or_null("../AreaManager")
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

var player: CharacterBody2D
var player_nearby: bool = false
var can_interact: bool = true
var pending_follow_after_dialogue: bool = false
var is_following: bool = false
var recovery_warning_issued: bool = false
var area_id: String = "neighborhood"
var _park_region: String
var _park_route: Curve2D
var _route_length: float
var _route_offset: float
var _route_direction: float = 1.0
var _pause_left: float
var _burst_left: float
var _trot_left: float = 3.1
var _sprite_phase: float
var _facing := "se"
var _action := "idle"
var _rest_time := 0.0
var _follow_stall: float = 0.0


func configure_park_route(region: String, route: Curve2D) -> void:
	_park_region = region
	_park_route = route
	_route_length = route.get_baked_length()
	global_position = route.get_point_position(0)
	area_id = region


func get_interaction_prompt() -> String:
	return "Bắt mèo" if _is_searching() else "Xem mèo"


func _ready() -> void:
	var player_node: Node = get_tree().get_first_node_in_group("player")
	player = player_node as CharacterBody2D
	if player == null:
		push_warning("LostCat cannot find a CharacterBody2D in group 'player'.")

	if body_collision_shape == null:
		push_warning("LostCat is missing its body CollisionShape2D.")
	if interaction_area == null:
		push_warning("LostCat is missing InteractionArea.")
	else:
		if not interaction_area.body_entered.is_connected(_on_body_entered):
			interaction_area.body_entered.connect(_on_body_entered)
		if not interaction_area.body_exited.is_connected(_on_body_exited):
			interaction_area.body_exited.connect(_on_body_exited)

	if dialogue_manager == null:
		push_warning("LostCat is missing DialogueManager at ../UI.")
	else:
		if not dialogue_manager.is_connected(
			"dialogue_closed",
			_on_dialogue_closed
		):
			dialogue_manager.connect(
				"dialogue_closed",
				_on_dialogue_closed
			)

	if interaction_manager == null:
		push_warning("LostCat is missing InteractionManager.")
	if get_node_or_null("../NPC_BacTu") == null:
		push_warning("LostCat cannot find NPC_BacTu at ../NPC_BacTu.")
	if get_node_or_null("/root/QuestManager") == null:
		push_warning("QuestManager Autoload is missing.")


func _process(_delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		can_interact = true

	if not player_nearby or dialogue_manager == null:
		return
	if dialogue_manager.get("dialogue_active"):
		return
	if _gameplay_input_locked():
		return

	if Input.is_action_just_pressed("interact") and can_interact and interaction_manager.can_interact_with(interaction_area):
		can_interact = false
		interact_with_cat()


func _gameplay_input_locked() -> bool:
	return (
		interaction_manager != null
		and bool(interaction_manager.call("is_gameplay_input_locked"))
	)


func _physics_process(delta: float) -> void:
	var before: Vector2 = global_position
	velocity = Vector2.ZERO
	if (
		player != null and dialogue_manager != null and not _gameplay_input_locked()
		and not pending_follow_after_dialogue and not bool(dialogue_manager.get("dialogue_active"))
	):
		if is_following:
			_follow_player(delta)
		elif _is_searching() and _park_route != null:
			_roam_park(delta)
	_update_sprite(global_position - before, delta)


func _follow_player(delta: float) -> void:
	if QuestManager.get_quest_status(QUEST_ID) != QuestManager.QuestStatus.ACTIVE:
		velocity = Vector2.ZERO
		is_following = false
		return
	if QuestManager.get_objective_progress(QUEST_ID) != FOLLOWING:
		velocity = Vector2.ZERO
		is_following = false
		return

	if global_position.distance_to(player.global_position) > RECOVERY_DISTANCE:
		if _recover_near_player():
			_follow_stall = 0.0
			return

	if global_position.distance_to(player.global_position) <= STOP_DISTANCE:
		velocity = Vector2.ZERO
		_follow_stall = 0.0
		return

	var trailing_direction: Vector2 = player.velocity.normalized()
	if trailing_direction.is_zero_approx():
		trailing_direction = Vector2.DOWN
	var target_position: Vector2 = \
		player.global_position - trailing_direction * FOLLOW_DISTANCE
	var target_distance: float = global_position.distance_to(target_position)
	if target_distance <= 4.0:
		velocity = Vector2.ZERO
		_follow_stall = 0.0
		return

	var movement_speed: float = minf(FOLLOW_SPEED, target_distance * 6.0)
	velocity = global_position.direction_to(target_position) * movement_speed
	var previous: Vector2 = global_position
	if _area_manager != null and not _area_manager.call("allows_motion", global_position, global_position + velocity * delta):
		velocity = Vector2.ZERO
	else:
		move_and_slide()
	if global_position.distance_squared_to(previous) > 0.25:
		_follow_stall = 0.0
	else:
		_follow_stall += delta
		if _follow_stall >= FOLLOW_STALL_SECONDS:
			_follow_stall = 0.0
			_recover_near_player()


func _is_searching() -> bool:
	return (
		QuestManager.get_quest_status(QUEST_ID) == QuestManager.QuestStatus.ACTIVE
		and QuestManager.get_objective_progress(QUEST_ID) == NOT_FOUND
	)


func _roam_park(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	var close: bool = global_position.distance_squared_to(player.global_position) <= ALERT_DISTANCE * ALERT_DISTANCE
	if close and _burst_left <= 0.0:
		_burst_left = randf_range(1.15, 1.55)
		var forward: Vector2 = _sample_route(_route_offset + 48.0)
		var backward: Vector2 = _sample_route(_route_offset - 48.0)
		var ahead_is_safer: bool = forward.distance_squared_to(player.global_position) > backward.distance_squared_to(player.global_position)
		_route_direction = 1.0 if ahead_is_safer else -1.0
	var running: bool = _burst_left > 0.0
	var speed: float = FLEE_SPEED if running else TROT_SPEED
	var distance: float = speed * delta
	var next_offset: float = fposmod(_route_offset + _route_direction * distance, _route_length)
	var destination: Vector2 = _sample_route(next_offset)
	if not _area_manager.allows_motion(global_position, destination):
		return
	if move_and_collide(destination - global_position) != null:
		_route_offset = _park_route.get_closest_offset(global_position)
		_burst_left = 0.0
		_pause_left = 0.42
		return
	_route_offset = next_offset
	if running:
		_burst_left -= delta
		if _burst_left <= 0.0:
			_pause_left = randf_range(0.45, 0.7)
	else:
		_trot_left -= delta
		if _trot_left <= 0.0:
			_trot_left = randf_range(2.5, 4.5)
			_pause_left = randf_range(0.2, 0.45)
			if randf() < 0.3:
				_route_direction *= -1.0


func _sample_route(offset: float) -> Vector2:
	return _park_route.sample_baked(fposmod(offset, _route_length))


func _update_sprite(motion: Vector2, delta: float) -> void:
	var distance := motion.length()
	var speed := distance / delta
	# Ignore recovery jumps. Turning keeps the same point in the stride.
	var moving := speed > 1.0 and speed <= FLEE_SPEED * 1.1
	var action := "idle"
	if moving:
		_facing = FACINGS[posmod(roundi(motion.angle() / (TAU / 8.0)), 8)]
		_rest_time = 0.0
		action = "run" if speed >= (100.0 if _action == "run" else 110.0) else "walk"
	else:
		_rest_time = fposmod(_rest_time + delta, 9.0)
		if _rest_time >= 3.0:
			action = "sit"
		elif _rest_time >= 2.0:
			action = "wag"
	if action != _action:
		_sprite_phase = 0.0
		_action = action
	var clip := StringName(action + "_" + _facing)
	var frames := _sprite.sprite_frames
	var count := frames.get_frame_count(clip)
	var advance := delta * frames.get_animation_speed(clip)
	if moving:
		advance = distance * count / (RUN_STRIDE if action == "run" else WALK_STRIDE)
	_sprite_phase = fposmod(_sprite_phase + advance, count)
	_sprite.animation = clip
	_sprite.frame = floori(_sprite_phase)


func interact_with_cat() -> void:
	if not player_nearby or not interaction_area.overlaps_body(player) or pending_follow_after_dialogue:
		return
	var status: int = QuestManager.get_quest_status(QUEST_ID)
	if status == QuestManager.QuestStatus.NOT_STARTED:
		_start_dialogue([
			"Một con mèo đang chơi trong công viên."
		])
		return
	if status != QuestManager.QuestStatus.ACTIVE:
		_start_dialogue([
			"Con mèo đã được đưa về bên Bác Tư rồi."
		])
		return

	var progress: String = QuestManager.get_objective_progress(QUEST_ID)
	if progress == NOT_FOUND:
		pending_follow_after_dialogue = true
		_start_dialogue([
			"Mèo đã chịu đứng yên. Đây đúng là mèo của Bác Tư.",
			"Dẫn mèo về gặp bác nhé."
		])
	elif progress == FOLLOWING:
		_start_dialogue([
			"Mèo đang theo cháu rồi.",
			"Đưa nó lại gần Bác Tư nhé."
		])
	else:
		_start_dialogue([
			"Con mèo đã được đưa về bên Bác Tư rồi."
		])


func mark_returned(return_position: Vector2) -> void:
	pending_follow_after_dialogue = false
	is_following = false
	_follow_stall = 0.0
	velocity = Vector2.ZERO
	global_position = return_position.snapped(Vector2.ONE)


func set_area_active(is_active: bool) -> void:
	if visible == is_active:
		return
	visible = is_active
	process_mode = (
		Node.PROCESS_MODE_INHERIT
		if is_active
		else Node.PROCESS_MODE_DISABLED
	)
	player_nearby = false
	velocity = Vector2.ZERO
	if body_collision_shape != null:
		body_collision_shape.set_deferred("disabled", not is_active)
	if interaction_area != null:
		if not is_active and interaction_manager != null:
			interaction_manager.call("unregister_npc", interaction_area)
		interaction_area.set_deferred("monitoring", is_active)
		interaction_area.set_deferred("monitorable", is_active)
		for child in interaction_area.get_children():
			if child is CollisionShape2D:
				(child as CollisionShape2D).set_deferred(
					"disabled",
					not is_active
				)


func move_with_player_to(target_position: Vector2) -> void:
	global_position = target_position.snapped(Vector2.ONE)
	velocity = Vector2.ZERO
	if body_collision_shape == null or body_collision_shape.shape == null:
		push_warning("LostCat cannot check its transfer position.")
		return
	if not _is_position_clear(global_position):
		_recover_near_player()


func get_save_data() -> Dictionary:
	return {
		"position": {
			"x": global_position.x,
			"y": global_position.y
		},
		"is_following": is_following,
		"area_id": area_id
	}


func restore_save_data(saved_data: Variant) -> bool:
	if not saved_data is Dictionary:
		return false

	var cat_data: Dictionary = saved_data
	var position_variant: Variant = cat_data.get("position")
	if not position_variant is Dictionary:
		return false
	var position_data: Dictionary = position_variant
	var x_value: Variant = position_data.get("x")
	var y_value: Variant = position_data.get("y")
	if not _is_number_value(x_value) or not _is_number_value(y_value):
		return false

	var following_variant: Variant = cat_data.get("is_following")
	if typeof(following_variant) != TYPE_BOOL:
		return false
	var saved_area_id: Variant = cat_data.get("area_id")
	if typeof(saved_area_id) != TYPE_STRING or str(saved_area_id).is_empty():
		return false

	global_position = Vector2(float(x_value), float(y_value))
	area_id = str(saved_area_id)
	pending_follow_after_dialogue = false
	var quest_status: int = QuestManager.get_quest_status(QUEST_ID)
	var objective_progress: String = QuestManager.get_objective_progress(
		QUEST_ID
	)
	is_following = (
		bool(following_variant)
		and quest_status == QuestManager.QuestStatus.ACTIVE
		and objective_progress == FOLLOWING
	)
	velocity = Vector2.ZERO
	if _park_route != null and (quest_status == QuestManager.QuestStatus.NOT_STARTED or _is_searching()):
		_route_offset = _park_route.get_closest_offset(global_position)
		if area_id != _park_region or global_position.distance_squared_to(_sample_route(_route_offset)) > 4.0:
			_route_offset = 0.0
			global_position = _park_route.get_point_position(0)
		area_id = _park_region
	return true


func _start_dialogue(lines: Array[String]) -> void:
	if dialogue_manager == null:
		push_warning("Cannot start dialogue: DialogueManager is missing.")
		return

	dialogue_manager.call("start_dialogue", "Mèo", lines)


func _on_dialogue_closed() -> void:
	if not pending_follow_after_dialogue:
		return
	pending_follow_after_dialogue = false

	var quest_status: int = QuestManager.get_quest_status(QUEST_ID)
	if quest_status != QuestManager.QuestStatus.ACTIVE:
		return
	if QuestManager.get_objective_progress(QUEST_ID) != NOT_FOUND:
		return
	if not QuestManager.set_objective_progress(QUEST_ID, FOLLOWING):
		push_warning("LostCat could not update quest progress to following.")
		return

	is_following = true
	print("Lost cat found.")
	print("Lost cat follow started.")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = true
	if interaction_manager != null and interaction_area != null:
		interaction_manager.call("register_npc", interaction_area)


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = false
	if interaction_manager != null and interaction_area != null:
		interaction_manager.call("unregister_npc", interaction_area)


func _recover_near_player() -> bool:
	if body_collision_shape == null or body_collision_shape.shape == null:
		if not recovery_warning_issued:
			push_warning("LostCat cannot recover without a body collision shape.")
			recovery_warning_issued = true
		return false

	var backward: Vector2 = -player.velocity.normalized()
	if backward.is_zero_approx():
		backward = Vector2.DOWN
	var sideward: Vector2 = Vector2(-backward.y, backward.x)
	var candidate_directions: Array[Vector2] = [
		backward,
		(backward + sideward * 0.6).normalized(),
		(backward - sideward * 0.6).normalized(),
		sideward,
		-sideward
	]

	for candidate_direction in candidate_directions:
		var candidate: Vector2 = (
			player.global_position + candidate_direction * FOLLOW_DISTANCE
		).snapped(Vector2.ONE)
		if not _is_position_clear(candidate):
			continue

		global_position = candidate
		velocity = Vector2.ZERO
		recovery_warning_issued = false
		print("Lost cat recovered near Player.")
		return true

	if not recovery_warning_issued:
		push_warning("LostCat could not find a clear recovery position.")
		recovery_warning_issued = true
	return false


func _is_position_clear(candidate: Vector2) -> bool:
	if _area_manager != null:
		if not _area_manager.call("contains_actor_position", candidate):
			return false
		if not _area_manager.call("allows_motion", candidate, candidate):
			return false
	var query: PhysicsShapeQueryParameters2D = \
		PhysicsShapeQueryParameters2D.new()
	query.shape = body_collision_shape.shape
	var query_transform: Transform2D = global_transform
	query_transform.origin = candidate
	query.transform = query_transform
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]

	var collisions: Array[Dictionary] = \
		get_world_2d().direct_space_state.intersect_shape(query, 1)
	return collisions.is_empty()


func _is_number_value(value: Variant) -> bool:
	var value_type: int = typeof(value)
	if value_type != TYPE_INT and value_type != TYPE_FLOAT:
		return false
	return is_finite(float(value))
