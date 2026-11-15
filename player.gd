extends CharacterBody2D

const SPEED: float = 200.0

@onready var dialogue_manager = get_node("../UI")


func _physics_process(_delta: float) -> void:
	if dialogue_manager.dialogue_active:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	velocity = direction * SPEED
	move_and_slide()
