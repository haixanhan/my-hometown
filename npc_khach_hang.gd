extends Area2D

const BREAD_QUEST_ID: String = "deliver_bread"

var player_nearby: bool = false
var can_interact: bool = true

@onready var dialogue_manager: CanvasLayer = get_node("../UI")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		can_interact = true

	if not player_nearby:
		return

	if dialogue_manager.dialogue_active:
		return

	if Input.is_action_just_pressed("interact") and can_interact:
		can_interact = false
		start_conversation()


func start_conversation() -> void:
	var quest_status: int = QuestManager.get_quest_status(
		BREAD_QUEST_ID
	)

	match quest_status:
		QuestManager.QuestStatus.NOT_STARTED:
			show_no_quest_dialogue()

		QuestManager.QuestStatus.ACTIVE:
			deliver_bread()

		QuestManager.QuestStatus.READY_TO_COMPLETE:
			show_already_delivered_dialogue()

		QuestManager.QuestStatus.COMPLETED:
			show_completed_dialogue()


func show_no_quest_dialogue() -> void:
	var lines: Array[String] = [
		"Chào cháu.",
		"Chú đang đợi bánh mì từ quán Cô Lan."
	]

	dialogue_manager.start_dialogue(
		"Khách hàng",
		lines
	)


func deliver_bread() -> void:
	var lines: Array[String] = [
		"Đây là bánh mì Cô Lan gửi à?",
		"Cảm ơn cháu nhé.",
		"Cháu quay lại báo với Cô Lan giúp chú."
	]

	dialogue_manager.start_dialogue(
		"Khách hàng",
		lines
	)

	QuestManager.set_ready_to_complete(
		BREAD_QUEST_ID
	)


func show_already_delivered_dialogue() -> void:
	var lines: Array[String] = [
		"Cảm ơn cháu, chú đã nhận được bánh mì rồi.",
		"Cháu quay lại gặp Cô Lan nhé."
	]

	dialogue_manager.start_dialogue(
		"Khách hàng",
		lines
	)


func show_completed_dialogue() -> void:
	var lines: Array[String] = [
		"Bánh mì hôm nay ngon lắm.",
		"Cảm ơn cháu đã mang đến nhé."
	]

	dialogue_manager.start_dialogue(
		"Khách hàng",
		lines
	)


func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		player_nearby = true
		print("Nhấn E để nói chuyện với khách hàng")


func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_nearby = false
