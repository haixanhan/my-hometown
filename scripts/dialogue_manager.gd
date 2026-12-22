extends CanvasLayer

const OPEN_DURATION: float = 0.18
const CLOSE_DURATION: float = 0.12
const MIN_BOX_HEIGHT: float = 84.0

signal dialogue_started
signal dialogue_closed

@export var typewriter_enabled: bool = true
@export_range(1.0, 120.0, 1.0) var typewriter_speed: float = 45.0

@onready var dialogue_box: Panel = \
	$ScreenUI/DialogueBox

@onready var speaker_name: Label = \
	$ScreenUI/DialogueBox/SpeakerNameplate/SpeakerName

@onready var dialogue_text: Label = \
	$ScreenUI/DialogueBox/DialogueText

@onready var continue_hint: Label = \
	$ScreenUI/DialogueBox/ContinueHint
@onready var line_counter: Label = $ScreenUI/DialogueBox/LineCounter
@onready var interaction_manager: Node = \
	get_node_or_null("InteractionManager")


var dialogue_active: bool = false
var can_advance: bool = false
var closing_dialogue: bool = false

var dialogue_lines: Array[String] = []
var current_line_index: int = 0
var current_speaker: String = ""
var typing_progress: float = 0.0
var dialogue_tween: Tween


func _ready() -> void:
	dialogue_text.add_theme_color_override("font_color", Color("#38212a"))
	speaker_name.add_theme_color_override("font_color", Color("#fff0c2"))
	continue_hint.add_theme_color_override("font_color", Color("#713120"))
	line_counter.add_theme_color_override("font_color", Color("#68423f"))
	dialogue_box.offset_left = 38
	dialogue_box.offset_right = -38
	dialogue_box.z_index = 40
	dialogue_box.hide()
	if interaction_manager != null:
		interaction_manager.input_device_changed.connect(_on_input_device_changed)

	dialogue_active = false
	can_advance = false


func _process(delta: float) -> void:
	if not dialogue_active:
		return

	if closing_dialogue:
		return
	if _gameplay_input_locked():
		return

	# Sau khi NPC mở hội thoại, người chơi phải thả E.
	if not Input.is_action_pressed("interact"):
		can_advance = true

	if can_advance and Input.is_action_just_pressed("interact"):
		can_advance = false

		if dialogue_text.visible_characters < dialogue_text.get_total_character_count():
			dialogue_text.visible_characters = \
				dialogue_text.get_total_character_count()
			typing_progress = float(dialogue_text.visible_characters)
			_refresh_continue_hint()
			return

		show_next_line()
		return

	if typewriter_enabled:
		typing_progress += delta * typewriter_speed
		var previous: int = dialogue_text.visible_characters
		dialogue_text.visible_characters = mini(
			int(typing_progress),
			dialogue_text.get_total_character_count()
		)
		if previous != dialogue_text.visible_characters and dialogue_text.visible_ratio >= 1.0:
			_refresh_continue_hint()


func start_dialogue(
	speaker: String,
	lines: Array[String]
) -> void:
	if _gameplay_input_locked():
		return
	if dialogue_active:
		return

	if lines.is_empty():
		return

	current_speaker = speaker
	dialogue_lines = lines.duplicate()
	current_line_index = 0

	dialogue_active = true
	can_advance = false
	closing_dialogue = false
	dialogue_started.emit()

	speaker_name.text = current_speaker
	dialogue_box.show()
	display_current_line()
	_play_open_animation()


func _gameplay_input_locked() -> bool:
	return (
		interaction_manager != null
		and bool(interaction_manager.call("is_gameplay_input_locked"))
	)


func display_current_line() -> void:
	if current_line_index >= dialogue_lines.size():
		close_dialogue()
		return

	dialogue_text.text = dialogue_lines[current_line_index]
	var rows: int = dialogue_text.get_line_count()
	var text_height: float = rows * (dialogue_text.get_line_height() + 2.0)
	dialogue_box.offset_top = dialogue_box.offset_bottom - maxf(MIN_BOX_HEIGHT, 52.0 + text_height)
	typing_progress = 0.0
	if typewriter_enabled:
		dialogue_text.visible_characters = 0
	else:
		dialogue_text.visible_characters = \
			dialogue_text.get_total_character_count()

	line_counter.text = "%d / %d" % [current_line_index + 1, dialogue_lines.size()]
	line_counter.visible = dialogue_lines.size() > 1
	_refresh_continue_hint()


func _refresh_continue_hint() -> void:
	var key: String = "A" if interaction_manager != null and interaction_manager.using_gamepad else "E"
	if dialogue_text.visible_ratio < 1.0:
		continue_hint.text = key + "  ·  Hiện hết"
	elif current_line_index == dialogue_lines.size() - 1:
		continue_hint.text = key + "  ·  Đóng"
	else:
		continue_hint.text = key + "  ·  Tiếp tục"


func _on_input_device_changed(_gamepad: bool) -> void:
	if dialogue_active:
		_refresh_continue_hint()


func _play_open_animation() -> void:
	if dialogue_tween != null and dialogue_tween.is_running():
		dialogue_tween.kill()

	dialogue_box.offset_transform_position = Vector2(0.0, 4.0)
	dialogue_box.modulate.a = 0.0

	dialogue_tween = create_tween()
	dialogue_tween.set_parallel(true)
	dialogue_tween.tween_property(
		dialogue_box,
		"modulate:a",
		1.0,
		OPEN_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	dialogue_tween.tween_property(
		dialogue_box,
		"offset_transform_position",
		Vector2.ZERO,
		OPEN_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func show_next_line() -> void:
	current_line_index += 1

	if current_line_index >= dialogue_lines.size():
		close_dialogue()
	else:
		display_current_line()


func close_dialogue() -> void:
	if closing_dialogue:
		return

	closing_dialogue = true
	can_advance = false

	if dialogue_tween != null and dialogue_tween.is_running():
		dialogue_tween.kill()

	dialogue_tween = create_tween()
	dialogue_tween.set_parallel(true)
	dialogue_tween.tween_property(
		dialogue_box,
		"modulate:a",
		0.0,
		CLOSE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	dialogue_tween.tween_property(
		dialogue_box,
		"offset_transform_position",
		Vector2(0.0, 3.0),
		CLOSE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	dialogue_tween.set_parallel(false)
	dialogue_tween.tween_callback(_finish_close_dialogue)


func _finish_close_dialogue() -> void:
	dialogue_box.hide()
	dialogue_box.offset_transform_position = Vector2.ZERO
	dialogue_box.modulate.a = 1.0

	dialogue_active = false
	closing_dialogue = false
	can_advance = false
	dialogue_closed.emit()

	dialogue_lines.clear()
	current_line_index = 0
	current_speaker = ""
