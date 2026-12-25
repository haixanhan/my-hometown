extends CharacterBody2D

const SPEED: float = 140.0
const SPRINT_SPEED: float = 196.0

@onready var dialogue_manager = get_node("../UI")
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_manager: Node = \
	get_node_or_null("../UI/InteractionManager")
@onready var area_manager: Node = get_node_or_null("../AreaManager")

var last_facing: StringName = &"down"
var life_rpg: Node

var _move_accum: float = 0.0
var _steps: int = 0


func _ready() -> void:
	_update_animation(Vector2.ZERO)


func _physics_process(delta: float) -> void:
	if dialogue_manager.dialogue_active or _gameplay_input_locked():
		velocity = Vector2.ZERO
		move_and_slide()
		_update_animation(Vector2.ZERO)
		AudioManager.update_footsteps(delta, false)
		return

	var direction := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	var sprinting: bool = not direction.is_zero_approx() and life_rpg != null and life_rpg.can_sprint() and Input.is_physical_key_pressed(KEY_SHIFT)
	velocity = direction * (SPRINT_SPEED if sprinting else SPEED)
	if (
		not direction.is_zero_approx() and area_manager != null
		and not area_manager.call("allows_motion", global_position, global_position + velocity * delta, true)
	):
		velocity = Vector2.ZERO
	move_and_slide()
	if sprinting:
		life_rpg.record_sprint(get_position_delta().length())
	_move_accum += get_position_delta().length()
	while _move_accum >= 32.0:
		_move_accum -= 32.0
		_steps += 1
		if _steps % 10 == 0 and life_rpg != null:
			life_rpg.spend_energy(1)
	_update_animation(velocity, sprinting)
	AudioManager.update_footsteps(
		delta,
		not get_real_velocity().is_zero_approx()
	)


func _gameplay_input_locked() -> bool:
	if interaction_manager == null:
		return false
	return bool(interaction_manager.call("is_gameplay_input_locked"))


func set_facing(direction: String) -> void:
	if not ["up", "down", "left", "right"].has(direction):
		push_error("Player received an invalid facing direction: " + direction)
		return
	last_facing = StringName(direction)
	_update_animation(Vector2.ZERO)


func _update_animation(direction: Vector2, sprinting: bool = false) -> void:
	var prefix: String = "idle_"
	if not direction.is_zero_approx():
		prefix = "run_" if sprinting else "walk_"
		if absf(direction.x) > absf(direction.y):
			last_facing = &"right" if direction.x > 0.0 else &"left"
		else:
			last_facing = &"down" if direction.y > 0.0 else &"up"

	var animation_name: StringName = StringName(prefix + String(last_facing))
	if animated_sprite.animation != animation_name or not animated_sprite.is_playing():
		animated_sprite.play(animation_name)
