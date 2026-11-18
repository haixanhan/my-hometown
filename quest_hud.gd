extends Panel

const BREAD_QUEST_ID: String = "deliver_bread"
const SLIDE_IN_DURATION: float = 0.2
const COMPLETION_HOLD_DURATION: float = 2.0
const COMPLETION_FADE_DURATION: float = 0.25
const OBJECTIVE_HIGHLIGHT_COLOR: Color = Color(0.92549, 0.721569, 0.372549, 1.0)

@onready var quest_title: Label = $QuestTitle
@onready var quest_objective: Label = $QuestObjective

var display_tween: Tween
var objective_tween: Tween
var rest_position: Vector2
var objective_default_color: Color


func _ready() -> void:
	z_index = 1
	rest_position = position
	objective_default_color = quest_objective.get_theme_color("font_color")
	quest_title.text = ""
	quest_objective.text = ""
	hide()

	if not QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.connect(_on_quest_updated)

	refresh_quest_display()


func refresh_quest_display() -> void:
	var status: int = QuestManager.get_quest_status(
		BREAD_QUEST_ID
	)

	match status:
		QuestManager.QuestStatus.NOT_STARTED:
			_hide_quest()

		QuestManager.QuestStatus.ACTIVE:
			show_active_quest()

		QuestManager.QuestStatus.READY_TO_COMPLETE:
			show_ready_to_complete()

		QuestManager.QuestStatus.COMPLETED:
			show_completed_quest()


func show_active_quest() -> void:
	quest_title.text = QuestManager.get_quest_title(
		BREAD_QUEST_ID
	)
	_set_objective_text(
		QuestManager.get_quest_objective(BREAD_QUEST_ID)
	)

	_show_with_slide_if_hidden()


func show_ready_to_complete() -> void:
	quest_title.text = QuestManager.get_quest_title(
		BREAD_QUEST_ID
	)
	_set_objective_text(
		QuestManager.get_quest_objective(BREAD_QUEST_ID)
	)

	_show_with_slide_if_hidden()


func show_completed_quest() -> void:
	quest_title.text = QuestManager.get_quest_title(
		BREAD_QUEST_ID
	)
	_set_objective_text("HOÀN THÀNH")

	_kill_display_tween()
	position = rest_position
	modulate.a = 1.0
	show()

	display_tween = create_tween()
	display_tween.tween_interval(COMPLETION_HOLD_DURATION)
	display_tween.tween_property(
		self,
		"modulate:a",
		0.0,
		COMPLETION_FADE_DURATION
	)
	display_tween.tween_callback(_hide_after_completion)


func _set_objective_text(new_text: String) -> void:
	var objective_changed: bool = quest_objective.text != new_text
	quest_objective.text = new_text

	if objective_changed:
		_highlight_objective()


func _highlight_objective() -> void:
	if objective_tween != null and objective_tween.is_running():
		objective_tween.kill()

	_set_objective_color(objective_default_color)
	objective_tween = create_tween()
	objective_tween.tween_method(
		_set_objective_color,
		objective_default_color,
		OBJECTIVE_HIGHLIGHT_COLOR,
		0.08
	)
	objective_tween.tween_method(
		_set_objective_color,
		OBJECTIVE_HIGHLIGHT_COLOR,
		objective_default_color,
		0.45
	)


func _set_objective_color(color: Color) -> void:
	quest_objective.add_theme_color_override("font_color", color)


func _show_with_slide_if_hidden() -> void:
	var should_slide_in: bool = not visible
	_kill_display_tween()
	modulate.a = 1.0
	show()

	if should_slide_in:
		position = rest_position + Vector2(-24.0, 0.0)
		display_tween = create_tween()
		display_tween.tween_property(
			self,
			"position",
			rest_position,
			SLIDE_IN_DURATION
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		position = rest_position


func _hide_quest() -> void:
	_kill_display_tween()
	if objective_tween != null and objective_tween.is_running():
		objective_tween.kill()

	position = rest_position
	modulate.a = 1.0
	quest_title.text = ""
	quest_objective.text = ""
	_set_objective_color(objective_default_color)
	hide()


func _hide_after_completion() -> void:
	position = rest_position
	modulate.a = 1.0
	hide()


func _kill_display_tween() -> void:
	if display_tween != null and display_tween.is_running():
		display_tween.kill()


func _on_quest_updated(
	quest_id: String,
	_new_status: int
) -> void:
	if quest_id != BREAD_QUEST_ID:
		return

	refresh_quest_display()
