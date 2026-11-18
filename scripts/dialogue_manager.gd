extends CanvasLayer

@onready var dialogue_box: Panel = \
	$ScreenUI/DialogueBox

@onready var speaker_name: Label = \
	$ScreenUI/DialogueBox/SpeakerName

@onready var dialogue_text: Label = \
	$ScreenUI/DialogueBox/DialogueText

@onready var continue_hint: Label = \
	$ScreenUI/DialogueBox/ContinueHint


var dialogue_active: bool = false
var can_advance: bool = false

var dialogue_lines: Array[String] = []
var current_line_index: int = 0
var current_speaker: String = ""


func _ready() -> void:
	dialogue_box.z_index = 10
	dialogue_box.hide()

	dialogue_active = false
	can_advance = false


func _process(_delta: float) -> void:
	if not dialogue_active:
		return

	# Sau khi NPC mở hội thoại, người chơi phải thả E.
	if not Input.is_action_pressed("interact"):
		can_advance = true

	if can_advance and Input.is_action_just_pressed("interact"):
		can_advance = false
		show_next_line()


func start_dialogue(
	speaker: String,
	lines: Array[String]
) -> void:
	if dialogue_active:
		return

	if lines.is_empty():
		return

	current_speaker = speaker
	dialogue_lines = lines.duplicate()
	current_line_index = 0

	dialogue_active = true
	can_advance = false

	speaker_name.text = current_speaker
	dialogue_box.show()

	display_current_line()


func display_current_line() -> void:
	if current_line_index >= dialogue_lines.size():
		close_dialogue()
		return

	dialogue_text.text = dialogue_lines[current_line_index]

	print(
		"Dialogue line: ",
		current_line_index + 1,
		"/",
		dialogue_lines.size()
	)

	if current_line_index == dialogue_lines.size() - 1:
		continue_hint.text = "Nhấn E để đóng"
	else:
		continue_hint.text = "Nhấn E để tiếp tục"


func show_next_line() -> void:
	current_line_index += 1

	if current_line_index >= dialogue_lines.size():
		close_dialogue()
	else:
		display_current_line()


func close_dialogue() -> void:
	dialogue_box.hide()

	dialogue_active = false
	can_advance = false

	dialogue_lines.clear()
	current_line_index = 0
	current_speaker = ""

	print("Đã đóng hội thoại")
