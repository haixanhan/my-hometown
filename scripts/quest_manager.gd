extends Node

signal quest_updated(quest_id: String, new_status: int)

enum QuestStatus {
	NOT_STARTED,
	ACTIVE,
	READY_TO_COMPLETE,
	COMPLETED
}

var quests: Dictionary = {
	"deliver_bread": {
		"title": "Giao bánh mì",
		"description": "Mang bánh mì của Cô Lan đến cho khách ở cuối đường.",
		"status": QuestStatus.NOT_STARTED,
		"reward": 20000
	}
}


func get_quest_status(quest_id: String) -> int:
	if not quests.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return QuestStatus.NOT_STARTED

	return quests[quest_id]["status"]


func start_quest(quest_id: String) -> void:
	if not quests.has(quest_id):
		push_warning("Không thể bắt đầu nhiệm vụ: " + quest_id)
		return

	if quests[quest_id]["status"] != QuestStatus.NOT_STARTED:
		return

	quests[quest_id]["status"] = QuestStatus.ACTIVE

	quest_updated.emit(
		quest_id,
		QuestStatus.ACTIVE
	)

	print(
		"Đã nhận nhiệm vụ: ",
		quests[quest_id]["title"]
	)


func set_ready_to_complete(quest_id: String) -> void:
	if not quests.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return

	if quests[quest_id]["status"] != QuestStatus.ACTIVE:
		return

	quests[quest_id]["status"] = QuestStatus.READY_TO_COMPLETE

	quest_updated.emit(
		quest_id,
		QuestStatus.READY_TO_COMPLETE
	)

	print(
		"Đã giao bánh mì. Hãy quay lại gặp Cô Lan."
	)


func complete_quest(quest_id: String) -> int:
	if not quests.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return 0

	if quests[quest_id]["status"] != QuestStatus.READY_TO_COMPLETE:
		return 0

	quests[quest_id]["status"] = QuestStatus.COMPLETED

	quest_updated.emit(
		quest_id,
		QuestStatus.COMPLETED
	)

	var reward: int = quests[quest_id]["reward"]

	print(
		"Đã hoàn thành nhiệm vụ: ",
		quests[quest_id]["title"]
	)

	print(
		"Phần thưởng: ",
		reward,
		" đồng"
	)

	return reward


func reset_quest(quest_id: String) -> void:
	if not quests.has(quest_id):
		return

	quests[quest_id]["status"] = QuestStatus.NOT_STARTED

	quest_updated.emit(
		quest_id,
		QuestStatus.NOT_STARTED
	)

	print("Đã reset nhiệm vụ: ", quest_id)

func get_quest_title(quest_id: String) -> String:
	if not quests.has(quest_id):
		return ""

	return str(quests[quest_id]["title"])


func get_quest_description(quest_id: String) -> String:
	if not quests.has(quest_id):
		return ""

	return str(quests[quest_id]["description"])


func get_quest_objective(quest_id: String) -> String:
	if not quests.has(quest_id):
		return ""

	var status: int = quests[quest_id]["status"]

	match status:
		QuestStatus.NOT_STARTED:
			return ""

		QuestStatus.ACTIVE:
			return "Mang bánh mì đến cho khách ở cuối đường."

		QuestStatus.READY_TO_COMPLETE:
			return "Quay lại gặp Cô Lan."

		QuestStatus.COMPLETED:
			return "Nhiệm vụ đã hoàn thành."

	return ""
