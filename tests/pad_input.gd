extends RefCounted

const PAD_KEYS := {KEY_ENTER:JOY_BUTTON_A, KEY_E:JOY_BUTTON_A, KEY_SPACE:JOY_BUTTON_A,
	KEY_ESCAPE:JOY_BUTTON_B, KEY_J:JOY_BUTTON_LEFT_SHOULDER, KEY_M:JOY_BUTTON_BACK,
	KEY_L:JOY_BUTTON_RIGHT_STICK, KEY_K:JOY_BUTTON_RIGHT_SHOULDER, KEY_I:JOY_BUTTON_Y}


static func tap(tree: SceneTree, key: Key) -> void:
	var code: int = JOY_BUTTON_X if key >= KEY_1 and key <= KEY_5 else PAD_KEYS.get(key,-1)
	tree.call("_check", code >= 0, "Button mapped for %d" % key)
	if code < 0:
		return
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code as JoyButton
		event.pressed = down
		Input.parse_input_event(event)
		await tree.create_timer(0.06).timeout
