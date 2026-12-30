extends AnimatedSprite2D

const ROUTINES = preload("res://scripts/daily_routines.gd")
const BUBBLE = preload("res://scripts/ui/interaction_bubble.gd")
const WALK := {
	&"idle_down": &"walk_down", &"idle_up": &"walk_up",
	&"idle_left": &"walk_left", &"idle_right": &"walk_right",
}

@export var speaker_name: String
@export var attends_shop: bool = false

var _dialogue: Node
var _shop: Control
var _player: Node2D
var _work_wait: float
var _speaking: bool = false
var _next_work_pose: StringName = &"work"
var _activity: int = ROUTINES.Activity.WORK
var _walk_pose: StringName = &"walk_down"
var _rest_offset: Vector2
var _umbrella: bool = false
var _bubble: BUBBLE


func _ready() -> void:
	var world: Node = get_parent().get_parent()
	_dialogue = world.get_node_or_null("UI")
	_shop = world.get_node_or_null("UI/ScreenUI/ShopWindow") as Control
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_work_wait = randf_range(0.5, 4.0)
	_rest_offset = offset


func set_daily_activity(activity: int, direction: Vector2, umbrella: bool) -> void:
	if _umbrella != umbrella:
		_umbrella = umbrella
		if _bubble != null:
			_bubble.position.y = -34.0 if _umbrella else -25.0
		queue_redraw()
	if activity == ROUTINES.Activity.WALK:
		_walk_pose = WALK[_facing(direction)]
	elif _activity != activity:
		offset = _rest_offset
		if _is_work_pose() and activity != ROUTINES.Activity.WORK:
			_play_pose(&"idle_down")
	_activity = activity


func set_interaction_hint(shown: bool) -> void:
	if _bubble == null and shown:
		_bubble = BUBBLE.new()
		_bubble.name = "InteractionBubble"
		_bubble.position.y = -34.0 if _umbrella else -25.0
		_bubble.z_index = 5
		add_child(_bubble)
	if _bubble != null:
		_bubble.set_active(shown)


func capture_streaming_state() -> Dictionary:
	return {
		"animation": str(animation), "frame": frame, "progress": frame_progress,
		"playing": is_playing(), "work_wait": _work_wait, "next_work_pose": str(_next_work_pose),
		"speaking": _speaking,
	}


func restore_streaming_state(state: Dictionary) -> void:
	var pose := StringName(state["animation"])
	if sprite_frames == null or not sprite_frames.has_animation(pose):
		return
	animation = pose
	if state["playing"]:
		play()
	else:
		pause()
	set_frame_and_progress(mini(int(state["frame"]), sprite_frames.get_frame_count(pose) - 1), float(state["progress"]))
	_work_wait = float(state["work_wait"])
	_next_work_pose = StringName(state["next_work_pose"])
	_speaking = state["speaking"]


var _glance := 0.0


func glance_at_player() -> void:
	_glance = 2.6


func greet_customer() -> void:
	if _activity != ROUTINES.Activity.WORK or _is_interacting() or not is_playing():
		return
	if animation.begins_with("idle_") and sprite_frames.has_animation(&"wave_down"):
		_play_pose(_gesture("wave", _facing_player()))


func _gesture(kind: String, facing: StringName) -> StringName:
	return StringName(kind + "_" + String(facing).get_slice("_", 1))


func _process(delta: float) -> void:
	if _glance>0:
		_glance = maxf(0,_glance-delta)
		if _activity==ROUTINES.Activity.WORK and not _is_interacting():
			_play_pose(_facing_player())
			_work_wait = 0.5
			return
	if _is_interacting():
		_speaking = true
		offset = _rest_offset
		var facing := _facing_player()
		var talk := _gesture("talk", facing)
		_play_pose(talk if sprite_frames.has_animation(talk) else facing)
		return
	if _activity == ROUTINES.Activity.REST and sprite_frames.has_animation(&"rest_down"):
		_speaking = false
		# Preserve paused loops across streaming. Finished work and wave poses still transition.
		if not is_playing() and (animation.begins_with("idle_") or animation.begins_with("rest_")):
			return
		_play_pose(_gesture("rest", animation))
		return
	if animation.begins_with("rest_"):
		_play_pose(_gesture("idle", animation))
	if animation.begins_with("wave_"):
		if _activity == ROUTINES.Activity.WORK and is_playing():
			return
		_play_pose(_gesture("idle", animation))
		_work_wait = randf_range(1.1, 3.6)
	if _speaking or (_is_work_pose() and not is_playing()):
		_speaking = false
		_work_wait = randf_range(1.1, 3.6)
		_play_pose(&"idle_down")
	if _activity == ROUTINES.Activity.WALK:
		_play_pose(_walk_pose)
		return
	if animation.begins_with("walk_"):
		_play_pose(WALK.find_key(animation))
	if _activity != ROUTINES.Activity.WORK:
		return
	if _is_work_pose():
		return
	_work_wait -= delta
	if _work_wait <= 0.0:
		_play_pose(_next_work_pose)
		if sprite_frames != null and sprite_frames.has_animation(&"work_alt"):
			_next_work_pose = &"work_alt" if _next_work_pose == &"work" else &"work"


func _is_work_pose() -> bool:
	return animation == &"work" or animation == &"work_alt"


func _is_interacting() -> bool:
	if attends_shop and _shop != null and _shop.visible:
		return true
	return (
		_dialogue != null
		and bool(_dialogue.get("dialogue_active"))
		and _dialogue.get("current_speaker") == speaker_name
	)


func _facing_player() -> StringName:
	if not is_instance_valid(_player):
		return &"idle_down"
	return _facing(_player.global_position - global_position)


func _facing(direction: Vector2) -> StringName:
	if absf(direction.x) > absf(direction.y):
		return &"idle_right" if direction.x > 0.0 else &"idle_left"
	return &"idle_down" if direction.y >= 0.0 else &"idle_up"


func _draw() -> void:
	if not _umbrella:
		return
	draw_rect(Rect2(0, -20, 1, 12), Color("#dacbab"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13, -18), Vector2(-10, -23), Vector2(-5, -26), Vector2(5, -26),
		Vector2(10, -23), Vector2(13, -18), Vector2(6, -19), Vector2(0, -17), Vector2(-6, -19),
	]), Color("#284348"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11, -19), Vector2(-7, -23), Vector2(-3, -25), Vector2(3, -25),
		Vector2(8, -22), Vector2(11, -19), Vector2(3, -20), Vector2(-3, -19),
	]), Color("#82aca0"))
	draw_rect(Rect2(-2, -27, 4, 1), Color("#d8ba83"))


func _play_pose(pose: StringName) -> void:
	if sprite_frames != null and sprite_frames.has_animation(pose):
		if animation != pose or not is_playing():
			play(pose)
