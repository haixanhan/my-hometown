extends Area2D

const BREAD_QUEST_ID: String = "deliver_bread"
const BREAD_ITEM_ID: String = "banh_mi"

var player_nearby: bool = false
var can_interact: bool = true

@onready var dialogue_manager: CanvasLayer = get_node("../UI")
@onready var interaction_manager: Node = \
	get_node("../UI/InteractionManager")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		can_interact = true

	if not player_nearby:
		return

	if dialogue_manager.dialogue_active or _gameplay_input_locked():
		return

	if Input.is_action_just_pressed("interact") and can_interact and interaction_manager.can_interact_with(self):
		can_interact = false
		start_conversation()


func _gameplay_input_locked() -> bool:
	return (
		interaction_manager != null
		and bool(interaction_manager.call("is_gameplay_input_locked"))
	)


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
	if not InventoryManager.has_item(BREAD_ITEM_ID, 1):
		var missing_item_lines: Array[String] = [
			"Cháu chưa mang bánh mì đến à?",
			"Quay lại gặp Cô Lan kiểm tra giúp chú nhé."
		]

		dialogue_manager.start_dialogue(
			"Khách hàng",
			missing_item_lines
		)
		return

	if not InventoryManager.remove_item(BREAD_ITEM_ID, 1):
		var missing_item_lines: Array[String] = [
			"Cháu chưa mang bánh mì đến à?",
			"Quay lại gặp Cô Lan kiểm tra giúp chú nhé."
		]

		dialogue_manager.start_dialogue(
			"Khách hàng",
			missing_item_lines
		)
		return

	QuestManager.set_ready_to_complete(BREAD_QUEST_ID)
	var reward: int = QuestManager.complete_quest(BREAD_QUEST_ID)
	var lines: Array[String] = ["Chú nhận được bánh mì rồi. Bánh còn nóng hổi!"]
	if reward > 0:
		WalletManager.add_money(reward)
		lines.append("Cô Lan nhờ chú gửi cháu " + WalletManager.format_vnd(reward) + " tiền công. Cảm ơn cháu nhé!")
	else:
		lines.append("Cháu quay lại báo với Cô Lan giúp chú.")

	dialogue_manager.start_dialogue(
		"Khách hàng",
		lines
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
		interaction_manager.register_npc(self)


func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_nearby = false
		interaction_manager.unregister_npc(self)
