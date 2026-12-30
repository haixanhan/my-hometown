extends Area2D

const QUEST_ID: String = "buy_fish_sauce"
const ITEM_ID: String = "nuoc_mam"
const NEED_FISH_SAUCE: String = "need_fish_sauce"
const HAS_FISH_SAUCE: String = "has_fish_sauce"
const RETURNED: String = "returned"

var player_nearby: bool = false
var can_interact: bool = true

@onready var dialogue_manager: CanvasLayer = \
	get_node("../UI")
@onready var interaction_manager: Node = \
	get_node("../UI/InteractionManager")


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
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
	var quest_status: int = QuestManager.get_quest_status(QUEST_ID)
	match quest_status:
		QuestManager.QuestStatus.NOT_STARTED:
			start_first_conversation()
		QuestManager.QuestStatus.ACTIVE:
			deliver_fish_sauce()
		QuestManager.QuestStatus.READY_TO_COMPLETE:
			complete_quest()
		QuestManager.QuestStatus.COMPLETED:
			start_finished_conversation()


func start_first_conversation() -> void:
	var lines: Array[String] = [
		"Cháu giúp bà mua một chai nước mắm ở tiệm Cô Hoa nhé.",
		"Bà gửi cháu 25.000 đồng để mua chai nước mắm.",
		"Nếu cháu có sẵn nước mắm thì mang về cho bà luôn cũng được."
	]
	dialogue_manager.start_dialogue("Bà Sáu", lines)

	if not QuestManager.start_quest(QUEST_ID):
		return

	WalletManager.add_money(QuestManager.get_quest_advance(QUEST_ID))
	if InventoryManager.has_item(ITEM_ID):
		if not QuestManager.set_objective_progress(
			QUEST_ID,
			HAS_FISH_SAUCE
		):
			push_warning("Could not update fish-sauce quest progress.")


func deliver_fish_sauce() -> void:
	var progress: String = QuestManager.get_objective_progress(QUEST_ID)
	if progress != RETURNED:
		if not InventoryManager.has_item(ITEM_ID):
			var lines: Array[String] = [
				"Cháu mua nước mắm ở tiệm Cô Hoa chưa?",
				"Bà đợi chai nước mắm của cháu nhé."
			]
			dialogue_manager.start_dialogue("Bà Sáu", lines)
			return

		if progress == NEED_FISH_SAUCE:
			if not QuestManager.set_objective_progress(
				QUEST_ID,
				HAS_FISH_SAUCE
			):
				push_warning("Could not update fish-sauce quest progress.")
				return
			progress = HAS_FISH_SAUCE

		if progress != HAS_FISH_SAUCE:
			push_warning("Unexpected fish-sauce quest progress: " + progress)
			return
		if not InventoryManager.remove_item(ITEM_ID, 1):
			push_warning("Could not remove the delivered fish sauce.")
			return
		if not QuestManager.set_objective_progress(QUEST_ID, RETURNED):
			push_warning("Could not update fish-sauce return progress.")
			return

	QuestManager.set_ready_to_complete(QUEST_ID)
	if QuestManager.get_quest_status(QUEST_ID) == \
		QuestManager.QuestStatus.READY_TO_COMPLETE:
		complete_quest()


func complete_quest() -> void:
	var reward: int = QuestManager.complete_quest(QUEST_ID)
	if reward <= 0:
		push_warning("Could not grant fish-sauce quest reward.")
		return

	var life: Node = get_parent().player.life_rpg
	life.state.humor["sauce"] = life._clock.get_day()
	WalletManager.add_money(reward)
	var lines: Array[String] = [
		"Đúng chai nước mắm bà cần rồi. Cảm ơn cháu nhé!",
		"Bà gửi cháu " + WalletManager.format_vnd(reward) + " tiền công.",
		"Bà cho cháu phiếu giao hàng. Mỗi ngày đặt một đơn ở tiệm Cô Hoa hoặc quán phở Bác Năm nhé.",
		"Phiếu ở thanh đồ của cháu rồi." if InventoryManager.has_item(InventoryManager.TICKET) else "Đồ mang theo đầy rồi, bà để phiếu ở nhà cho cháu nhé."
	]
	var from_shop: bool = "market_list" in QuestManager.story.notes
	QuestManager.story.remember("market_list")
	QuestManager.story.finish("market_list")
	lines.append("Cô Hoa ghi trên giấy rồi đó, cháu xem bảng ở cổng chợ nhé!" if from_shop else "Ở chợ cần người phụ, cháu ghé bảng phân việc ngay cổng nhé!")
	dialogue_manager.start_dialogue("Bà Sáu", lines)


func start_finished_conversation() -> void:
	var lines: Array[String] = [
		"Cảm ơn cháu đã giúp bà mua nước mắm hôm trước nhé."
	]
	dialogue_manager.start_dialogue("Bà Sáu", lines)


func get_interaction_prompt() -> String:
	return "Nói chuyện với Bà Sáu"


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = true
	interaction_manager.call("register_npc", self)


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = false
	interaction_manager.call("unregister_npc", self)
