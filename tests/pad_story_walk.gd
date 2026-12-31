extends "res://tests/story_walk.gd"
## Same story checkpoints and wayfinding as the walking test, with joypad events.
## Button targeting uses the parent's focus helper. Test real focus navigation separately.


func _bind_game() -> void:
	await super._bind_game()
	# Keep the walking test's fixed wallet assertion independent of random gifts and fines.
	var life: Node = _game.player.life_rpg
	life.luck.set_process(false)
	life.luck.book.cool = 75
	life.incidents.set_process(false)


func _key(key: Key) -> void:
	await preload("res://tests/pad_input.gd").tap(self,key)


func _axis(index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)


func _move_input(delta: Vector2, margin: float) -> void:
	_axis(JOY_AXIS_LEFT_X, signf(delta.x) if absf(delta.x)>margin else 0.0)
	_axis(JOY_AXIS_LEFT_Y, signf(delta.y) if absf(delta.y)>margin else 0.0)
	Input.flush_buffered_events()


func _hold_shift(pressed: bool) -> void:
	_axis(JOY_AXIS_TRIGGER_RIGHT,1.0 if pressed else 0.0)
