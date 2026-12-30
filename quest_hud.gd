extends Panel

const SLIDE_IN_DURATION: float = 0.2
const COMPLETION_HOLD_DURATION: float = 2.0
const COMPLETION_FADE_DURATION: float = 0.25
const OBJECTIVE_HIGHLIGHT_COLOR: Color = Color(0.92549, 0.721569, 0.372549, 1.0)

@onready var quest_title: Label = $QuestTitle
@onready var quest_objective: Label = $QuestObjective
@onready var _interaction: Node = get_node("../../InteractionManager")

var display_tween: Tween
var objective_tween: Tween
var rest_position: Vector2
var objective_default_color: Color
var _game_minute: int


func _ready() -> void:
	z_index = 10
	rest_position = position
	objective_default_color = quest_objective.get_theme_color("font_color")
	quest_title.text = ""
	quest_objective.text = ""
	hide()
	if not _interaction.input_device_changed.is_connected(_update_bindings):
		_interaction.input_device_changed.connect(_update_bindings)

	if not QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.connect(_on_quest_updated)
	if QuestManager.story != null and not QuestManager.story.changed.is_connected(_on_story_updated):
		QuestManager.story.changed.connect(_on_story_updated)

	refresh_quest_display()


func refresh_quest_display() -> void:
	var latest_quest_id: String = QuestManager.get_latest_active_quest_id()
	if not latest_quest_id.is_empty() and (QuestManager.story == null or not QuestManager.story.tracked):
		show_ongoing_quest(latest_quest_id)
		return
	var chapter: Dictionary = QuestManager.story.current() if QuestManager.story != null else {}
	if chapter.is_empty():
		if not latest_quest_id.is_empty():
			show_ongoing_quest(latest_quest_id)
			return
		_hide_quest()
		return

	if chapter.has("legacy"):
		var status: int = QuestManager.get_quest_status(chapter["legacy"])
		if status in [QuestManager.QuestStatus.ACTIVE, QuestManager.QuestStatus.READY_TO_COMPLETE]:
			show_ongoing_quest(chapter["legacy"])
			return
	quest_title.text = chapter["quest"]["title"]
	if _interaction.guidance == null or not _interaction.guidance.learned("journal"):
		quest_title.text += " · LB" if _interaction.using_gamepad else " · J"
	_set_objective_text(QuestManager.get_story_objective(chapter))
	_show_with_slide_if_hidden()


func show_ongoing_quest(quest_id: String) -> void:
	quest_title.text = QuestManager.get_quest_title(quest_id)
	_set_objective_text(QuestManager.get_quest_objective(quest_id, _game_minute))

	_show_with_slide_if_hidden()


func update_game_minute(now: int) -> void:
	_game_minute = now
	var id: String = QuestManager.get_latest_active_quest_id()
	if visible and id == "q11" and quest_title.text == QuestManager.get_quest_title(id):
		quest_objective.text = QuestManager.get_quest_objective(id, now)
		_fit_objective()


func show_completed_quest(quest_id: String) -> void:
	quest_title.text = QuestManager.get_quest_title(quest_id)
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
	new_text = _objective_hint(new_text, _interaction.using_gamepad)
	var objective_changed: bool = quest_objective.text != new_text
	quest_objective.text = new_text
	_fit_objective()

	if objective_changed:
		_highlight_objective()


func _update_bindings(gamepad: bool) -> void:
	var old := " · J" if gamepad else " · LB"
	if quest_title.text.ends_with(old):
		quest_title.text = quest_title.text.trim_suffix(old) + (" · LB" if gamepad else " · J")
	quest_objective.text = _objective_hint(quest_objective.text, gamepad)
	_fit_objective()


func _objective_hint(text: String, gamepad: bool) -> String:
	var key := " · E" if gamepad else " · A"
	var journal := "Xem J" if gamepad else "Xem LB"
	if text.ends_with(key):
		return text.trim_suffix(key) + (" · A" if gamepad else " · E")
	if text.ends_with(journal):
		return text.trim_suffix(journal) + ("Xem LB" if gamepad else "Xem J")
	return text


func _fit_objective() -> void:
	size.y = 62 if quest_objective.get_line_count() > 1 else 46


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
		0.42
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
	refresh_quest_display()


func _kill_display_tween() -> void:
	if display_tween != null and display_tween.is_running():
		display_tween.kill()


func _on_story_updated(_id: String) -> void:
	if quest_objective.text != "HOÀN THÀNH":
		refresh_quest_display()


func _on_quest_updated(
	quest_id: String,
	new_status: int
) -> void:
	if new_status == QuestManager.QuestStatus.COMPLETED:
		var rewards := QuestManager.core_reward_summary(quest_id)
		if not rewards.is_empty() and _interaction.notices != null:
			_interaction.notices.post("Hoàn thành · %s\n%s" % [QuestManager.get_quest_title(quest_id),rewards],1)
			refresh_quest_display()
		else:
			show_completed_quest(quest_id)
		return

	refresh_quest_display()
