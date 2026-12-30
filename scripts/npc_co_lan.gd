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
			start_first_conversation()

		QuestManager.QuestStatus.ACTIVE:
			start_active_quest_conversation()

		QuestManager.QuestStatus.READY_TO_COMPLETE:
			start_complete_conversation()

		QuestManager.QuestStatus.COMPLETED:
			start_finished_conversation()


func start_first_conversation() -> void:
	if not InventoryManager.can_add_item(BREAD_ITEM_ID):
		var inventory_full_lines: Array[String] = [
			"Túi đồ của cháu đầy rồi. Dọn bớt đồ rồi quay lại lấy bánh nhé."
		]
		dialogue_manager.start_dialogue("Cô Lan", inventory_full_lines)
		return

	var lines: Array[String] = [
		"Chào cháu, hôm nay cô đông khách quá.",
		"Cháu giúp cô giao bánh mì cho khách ở cuối đường nhé?",
		"Khách mặc áo màu xanh và đang đứng gần công viên.",
		"Cô gửi cháu một ổ bánh mì. Chú ấy sẽ đưa tiền công cho cháu luôn nhé."
	]

	dialogue_manager.start_dialogue(
		"Cô Lan",
		lines
	)

	if QuestManager.start_quest(BREAD_QUEST_ID):
		InventoryManager.add_item(BREAD_ITEM_ID, 1)
		print("Đã nhận 1 bánh mì.")


func start_active_quest_conversation() -> void:
	var lines: Array[String] = [
		"Khách đang đợi bánh mì ở cuối đường.",
		"Cháu giúp cô giao sớm nhé."
	]

	dialogue_manager.start_dialogue(
		"Cô Lan",
		lines
	)


func start_complete_conversation() -> void:
	var reward: int = QuestManager.complete_quest(
		BREAD_QUEST_ID
	)
	if reward <= 0:
		push_warning("Không thể nhận phần thưởng nhiệm vụ: " + BREAD_QUEST_ID)
		return

	WalletManager.add_money(reward)

	var lines: Array[String] = [
		"Cháu giao bánh mì xong rồi à?",
		"Cảm ơn cháu nhiều nhé!",
		"Cô gửi cháu " + WalletManager.format_vnd(reward) + " tiền công."
	]

	dialogue_manager.start_dialogue(
		"Cô Lan",
		lines
	)


func start_finished_conversation() -> void:
	var lines: Array[String] = [
		"Cảm ơn cháu đã giúp cô giao bánh mì.",
		"Khi nào rảnh lại ghé cô chơi nhé."
	]

	dialogue_manager.start_dialogue(
		"Cô Lan",
		lines,
		"NPC_CoLan"
	)


func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		player_nearby = true
		interaction_manager.register_npc(self)


func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_nearby = false
		interaction_manager.unregister_npc(self)
