extends Panel

const BREAD_QUEST_ID: String = "deliver_bread"

@onready var header_label: Label = $HeaderLabel
@onready var quest_title: Label = $QuestTitle
@onready var quest_objective: Label = $QuestObjective

var completion_timer: float = 0.0
var waiting_to_hide: bool = false


func _ready() -> void:
	hide()

	QuestManager.quest_updated.connect(
		_on_quest_updated
	)

	refresh_quest_display()


func _process(delta: float) -> void:
	if not waiting_to_hide:
		return

	completion_timer -= delta

	if completion_timer <= 0.0:
		waiting_to_hide = false
		hide()


func refresh_quest_display() -> void:
	var status: int = QuestManager.get_quest_status(
		BREAD_QUEST_ID
	)

	match status:
		QuestManager.QuestStatus.NOT_STARTED:
			hide()

		QuestManager.QuestStatus.ACTIVE:
			show_active_quest()

		QuestManager.QuestStatus.READY_TO_COMPLETE:
			show_ready_to_complete()

		QuestManager.QuestStatus.COMPLETED:
			show_completed_quest()


func show_active_quest() -> void:
	header_label.text = "NHIỆM VỤ"
	quest_title.text = QuestManager.get_quest_title(
		BREAD_QUEST_ID
	)
	quest_objective.text = QuestManager.get_quest_objective(
		BREAD_QUEST_ID
	)

	waiting_to_hide = false
	show()


func show_ready_to_complete() -> void:
	header_label.text = "NHIỆM VỤ"
	quest_title.text = QuestManager.get_quest_title(
		BREAD_QUEST_ID
	)
	quest_objective.text = "Quay lại gặp Cô Lan."

	waiting_to_hide = false
	show()


func show_completed_quest() -> void:
	header_label.text = "HOÀN THÀNH"
	quest_title.text = QuestManager.get_quest_title(
		BREAD_QUEST_ID
	)
	quest_objective.text = "Đã nhận 20.000 đồng."

	completion_timer = 2.0
	waiting_to_hide = true

	show()


func _on_quest_updated(
	quest_id: String,
	_new_status: int
) -> void:
	if quest_id != BREAD_QUEST_ID:
		return

	refresh_quest_display()
