extends CharacterBody2D

const MOVE_SPEED: float = 160.0
const MIN_POSITION: Vector2 = Vector2(8.0, 8.0)
const MAX_POSITION: Vector2 = Vector2(632.0, 344.0)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_facing: StringName = &"down"


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)
	velocity = direction * MOVE_SPEED
	move_and_slide()
	global_position = Vector2(
		clampf(global_position.x, MIN_POSITION.x, MAX_POSITION.x),
		clampf(global_position.y, MIN_POSITION.y, MAX_POSITION.y)
	)
	_update_animation(direction)


func _update_animation(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		if absf(direction.x) > absf(direction.y):
			last_facing = &"right" if direction.x > 0.0 else &"left"
		else:
			last_facing = &"down" if direction.y > 0.0 else &"up"

	var prefix: String = "walk_" if not direction.is_zero_approx() else "idle_"
	var animation_name: StringName = StringName(prefix + String(last_facing))
	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)
