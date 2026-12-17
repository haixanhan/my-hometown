extends CanvasLayer

const OPEN_DURATION: float = 0.18
const CLOSE_DURATION: float = 0.12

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
@onready var interaction_manager: Node = \
	get_node_or_null("InteractionManager")


var dialogue_active: bool = false
var can_advance: bool = false
var closing_dialogue: bool = false

var dialogue_lines: Array[String] = []
var current_line_index: int = 0
var current_speaker: String = ""
var dialogue_box_base_position: Vector2
var continue_hint_base_position: Vector2
var typing_progress: float = 0.0
var dialogue_tween: Tween
var hint_tween: Tween


func _ready() -> void:
	dialogue_box.z_index = 40
	dialogue_box.hide()
	dialogue_box_base_position = dialogue_box.position
	continue_hint_base_position = continue_hint.position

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
			return

		show_next_line()
		return

	if typewriter_enabled:
		typing_progress += delta * typewriter_speed
		dialogue_text.visible_characters = mini(
			int(typing_progress),
			dialogue_text.get_total_character_count()
		)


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
	_play_open_animation()
	_start_continue_hint_animation()

	display_current_line()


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
	typing_progress = 0.0
	if typewriter_enabled:
		dialogue_text.visible_characters = 0
	else:
		dialogue_text.visible_characters = \
			dialogue_text.get_total_character_count()

	print(
		"Dialogue line: ",
		current_line_index + 1,
		"/",
		dialogue_lines.size()
	)

	if current_line_index == dialogue_lines.size() - 1:
		continue_hint.text = "E  Đóng"
	else:
		continue_hint.text = "E  Tiếp tục"


func _play_open_animation() -> void:
	if dialogue_tween != null and dialogue_tween.is_running():
		dialogue_tween.kill()

	dialogue_box.position = dialogue_box_base_position + Vector2(0.0, 6.0)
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
		"position",
		dialogue_box_base_position,
		OPEN_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _start_continue_hint_animation() -> void:
	_stop_continue_hint_animation()
	hint_tween = create_tween().set_loops()
	hint_tween.tween_property(
		continue_hint,
		"position:y",
		continue_hint_base_position.y - 2.0,
		0.3
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hint_tween.tween_property(
		continue_hint,
		"position:y",
		continue_hint_base_position.y,
		0.3
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_continue_hint_animation() -> void:
	if hint_tween != null and hint_tween.is_running():
		hint_tween.kill()

	continue_hint.position = continue_hint_base_position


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

	_stop_continue_hint_animation()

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
		"position",
		dialogue_box_base_position + Vector2(0.0, 4.0),
		CLOSE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	dialogue_tween.set_parallel(false)
	dialogue_tween.tween_callback(_finish_close_dialogue)


func _finish_close_dialogue() -> void:
	dialogue_box.hide()
	dialogue_box.position = dialogue_box_base_position
	dialogue_box.modulate.a = 1.0
	continue_hint.position = continue_hint_base_position

	dialogue_active = false
	closing_dialogue = false
	can_advance = false
	dialogue_closed.emit()

	dialogue_lines.clear()
	current_line_index = 0
	current_speaker = ""

	print("Đã đóng hội thoại")
