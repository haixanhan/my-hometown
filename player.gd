extends CharacterBody2D

const SPEED: float = 200.0

@onready var dialogue_manager = get_node("../UI")
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_facing: StringName = &"down"


func _ready() -> void:
	_update_animation(Vector2.ZERO)


func _physics_process(_delta: float) -> void:
	if dialogue_manager.dialogue_active:
		velocity = Vector2.ZERO
		move_and_slide()
		_update_animation(Vector2.ZERO)
		return

	var direction := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	velocity = direction * SPEED
	move_and_slide()
	_update_animation(velocity)


func _update_animation(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		if absf(direction.x) > absf(direction.y):
			last_facing = &"right" if direction.x > 0.0 else &"left"
		else:
			last_facing = &"down" if direction.y > 0.0 else &"up"

	var prefix: String = "walk_" if not direction.is_zero_approx() else "idle_"
	var animation_name: StringName = StringName(prefix + String(last_facing))
	if animated_sprite.animation != animation_name or not animated_sprite.is_playing():
		animated_sprite.play(animation_name)
