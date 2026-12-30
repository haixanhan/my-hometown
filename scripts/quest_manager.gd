extends Node

signal quest_updated(quest_id: String, new_status: int)

const CATALOG = preload("res://scripts/quest_catalog.gd")
const SLICE_CATALOG = preload("res://scripts/quest_slice_catalog.gd")
const SLICE = preload("res://scripts/quest_slice.gd")
const MAIN_STORY = preload("res://scripts/main_story_state.gd")
const FESTIVAL = preload("res://scripts/festival_state.gd")
const LEGACY_PROGRESS := {
	"deliver_bread": [],
	"find_lost_cat": ["not_found", "following", "returned"],
	"buy_fish_sauce": ["need_fish_sauce", "has_fish_sauce", "returned"],
}

enum QuestStatus {
	NOT_STARTED,
	ACTIVE,
	READY_TO_COMPLETE,
	COMPLETED
}

var _definitions: Dictionary = {}
var _states: Dictionary = {}
var _quest_update_order: Array[String] = []
var slice: SLICE
var story: MAIN_STORY
var festival: FESTIVAL


func _ready() -> void:
	var result: Dictionary = CATALOG.load_core()
	if result.has("error"):
		push_error("Danh mục nhiệm vụ: " + String(result["error"]))
		return
	var definitions: Dictionary = result["definitions"]
	for id: String in LEGACY_PROGRESS:
		if not definitions.has(id) or definitions[id].get("progress_order", []) != LEGACY_PROGRESS[id]:
			push_error("Danh mục thiếu nhiệm vụ hoặc sai mã tiến độ hiện có: " + id)
			return
	_definitions = definitions
	for id: String in _definitions:
		_states[id] = _initial_state(id)
	var slice_data: Dictionary = SLICE_CATALOG.load_data()
	if slice_data.has("error"):
		push_error("Danh mục nhiệm vụ khu phố: " + String(slice_data["error"]))
		return
	slice = SLICE.new(slice_data)
	slice.changed.connect(_on_slice_changed)
	var campaign := MAIN_STORY.new()
	if not campaign.configure(_definitions, get_quest_status):
		push_error("Danh mục Một Góc Phố Nhỏ không hợp lệ.")
		return
	story = campaign
	var fest := FESTIVAL.new()
	if not fest.configure(story, WalletManager):
		push_error("Danh mục festival không hợp lệ.")
		return
	festival = fest
	story.party_guard = _party_guard
	festival.changed.connect(_on_festival_changed)


func has_valid_catalog() -> bool:
	return not _definitions.is_empty() and slice != null and story != null and festival != null


func _initial_state(quest_id: String) -> Dictionary:
	var state: Dictionary = {"status": QuestStatus.NOT_STARTED}
	var order: Array = _definitions[quest_id].get("progress_order", [])
	if not order.is_empty():
		state["objective_progress"] = order.front()
	return state


func get_quest_status(quest_id: String) -> int:
	if slice != null and slice.definitions.has(quest_id):
		return slice.status(quest_id)
	if not _states.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return QuestStatus.NOT_STARTED

	return _states[quest_id]["status"]


func start_quest(quest_id: String) -> bool:
	if not _states.has(quest_id):
		push_warning("Không thể bắt đầu nhiệm vụ: " + quest_id)
		return false

	if _states[quest_id]["status"] != QuestStatus.NOT_STARTED:
		return false

	_states[quest_id]["status"] = QuestStatus.ACTIVE
	_record_quest_update(quest_id)
	_log_transition(quest_id, QuestStatus.ACTIVE)

	quest_updated.emit(
		quest_id,
		QuestStatus.ACTIVE
	)

	return true


func set_ready_to_complete(quest_id: String) -> void:
	if not _states.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return

	if _states[quest_id]["status"] != QuestStatus.ACTIVE:
		return

	var order: Array = _definitions[quest_id].get("progress_order", [])
	if not order.is_empty() and _states[quest_id]["objective_progress"] != order.back():
		push_warning("Chưa hoàn thành mục tiêu của nhiệm vụ: " + quest_id)
		return

	_states[quest_id]["status"] = QuestStatus.READY_TO_COMPLETE
	_record_quest_update(quest_id)
	_log_transition(quest_id, QuestStatus.READY_TO_COMPLETE)

	quest_updated.emit(
		quest_id,
		QuestStatus.READY_TO_COMPLETE
	)


func complete_quest(quest_id: String) -> int:
	if not _states.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return 0

	if _states[quest_id]["status"] != QuestStatus.READY_TO_COMPLETE:
		return 0

	_states[quest_id]["status"] = QuestStatus.COMPLETED
	_record_quest_update(quest_id)
	_log_transition(quest_id, QuestStatus.COMPLETED)
	if quest_id == "buy_fish_sauce":
		InventoryManager.grant_ticket()

	quest_updated.emit(
		quest_id,
		QuestStatus.COMPLETED
	)

	return int(_definitions[quest_id]["reward_money"])


func reset_quest(quest_id: String) -> void:
	if not _states.has(quest_id):
		return

	if _states[quest_id]["status"] == QuestStatus.NOT_STARTED:
		return

	_states[quest_id] = _initial_state(quest_id)
	_record_quest_update(quest_id)
	_log_transition(quest_id, QuestStatus.NOT_STARTED)

	quest_updated.emit(
		quest_id,
		QuestStatus.NOT_STARTED
	)


func reset_all_quests() -> void:
	var reset_quest_ids: Array[String] = []
	for quest_id: String in _definitions:
		var initial: Dictionary = _initial_state(quest_id)
		if _states[quest_id] != initial:
			reset_quest_ids.append(quest_id)
		_states[quest_id] = initial

	_quest_update_order.clear()
	if slice != null:
		slice.restore({})
	if story != null:
		story.restore({})
	if festival != null:
		festival.restore({})
	for quest_id in reset_quest_ids:
		quest_updated.emit(quest_id, QuestStatus.NOT_STARTED)


func _log_transition(quest_id: String, new_status: int) -> void:
	if quest_id == "deliver_bread":
		match new_status:
			QuestStatus.NOT_STARTED:
				print("Đã reset nhiệm vụ: ", quest_id)
			QuestStatus.ACTIVE:
				print("Đã nhận nhiệm vụ: ", _definitions[quest_id]["title"])
			QuestStatus.READY_TO_COMPLETE:
				print("Đã giao bánh mì.")
			QuestStatus.COMPLETED:
				print("Đã hoàn thành nhiệm vụ: ", _definitions[quest_id]["title"])
				print("Phần thưởng: ", int(_definitions[quest_id]["reward_money"]), " đồng")
		return

	var status_name: String = ""
	match new_status:
		QuestStatus.NOT_STARTED:
			status_name = "NOT_STARTED"
		QuestStatus.ACTIVE:
			status_name = "ACTIVE"
		QuestStatus.READY_TO_COMPLETE:
			status_name = "READY_TO_COMPLETE"
		QuestStatus.COMPLETED:
			status_name = "COMPLETED"

	print("Quest transition: ", quest_id, " -> ", status_name)


func set_objective_progress(quest_id: String, new_progress: String) -> bool:
	if not _states.has(quest_id):
		push_warning("Không tìm thấy nhiệm vụ: " + quest_id)
		return false

	if _states[quest_id]["status"] != QuestStatus.ACTIVE:
		return false

	var progress_order: Array = _definitions[quest_id].get("progress_order", [])
	if progress_order.is_empty():
		push_warning("Nhiệm vụ không hỗ trợ tiến độ mục tiêu: " + quest_id)
		return false

	var current_progress: String = _states[quest_id]["objective_progress"]
	var current_index: int = progress_order.find(current_progress)
	var new_index: int = progress_order.find(new_progress)
	if current_index < 0 or new_index != current_index + 1:
		push_warning("Tiến độ nhiệm vụ không hợp lệ: " + new_progress)
		return false

	_states[quest_id]["objective_progress"] = new_progress
	_record_quest_update(quest_id)
	quest_updated.emit(quest_id, QuestStatus.ACTIVE)
	return true


func get_objective_progress(quest_id: String) -> String:
	if not _states.has(quest_id):
		return ""

	return _states[quest_id].get("objective_progress", "")


func get_earned_reputation(region: String = "") -> int:
	var total: int = 0
	for id: String in _definitions:
		var definition: Dictionary = _definitions[id]
		if _states[id]["status"] == QuestStatus.COMPLETED and (region.is_empty() or definition.get("reputation_region") == region):
			total += int(definition.get("reputation_reward", 0))
	return total + (slice.reputation(region) if slice != null else 0)


func core_reward_summary(id: String) -> String:
	if not _definitions.has(id):
		return ""
	var quest: Dictionary = _definitions[id]
	var parts := PackedStringArray(["+" + WalletManager.format_vnd(quest.reward_money)])
	if quest.get("reputation_reward", 0) > 0:
		parts.append("+%d danh tiếng" % quest.reputation_reward)
	if id == "buy_fish_sauce":
		parts.append("+1 phiếu giao hàng")
	return " · ".join(parts)


func get_quest_advance(quest_id: String) -> int:
	if not _definitions.has(quest_id):
		return 0

	return int(_definitions[quest_id].get("advance_money", 0))


func get_fish_sauce_reserve() -> int:
	if get_quest_status("buy_fish_sauce") == QuestStatus.ACTIVE and not InventoryManager.has_item("nuoc_mam"):
		return get_quest_advance("buy_fish_sauce")
	return 0


func get_save_data() -> Dictionary:
	var data: Dictionary = {
		"quests": _states.duplicate(true),
		"update_order": _quest_update_order.duplicate()
	}
	if slice != null:
		var extra: Dictionary = slice.capture()
		if not extra.is_empty():
			data["vertical_slice"] = extra
	if story != null:
		var main_story: Dictionary = story.capture()
		if not main_story.is_empty():
			data["main_story"] = main_story
	if festival != null:
		var fest: Dictionary = festival.capture()
		if not fest.is_empty():
			data["festival"] = fest
	return data


func can_restore_save_data(saved_data: Variant) -> bool:
	if not has_valid_catalog() or not saved_data is Dictionary:
		return false

	var data: Dictionary = saved_data
	var saved_quests_variant: Variant = data.get("quests")
	var update_order_variant: Variant = data.get("update_order")
	if not saved_quests_variant is Dictionary or not update_order_variant is Array:
		return false

	var saved_quests: Dictionary = saved_quests_variant
	for quest_id_variant in saved_quests:
		if typeof(quest_id_variant) != TYPE_STRING:
			return false
		if not _definitions.has(quest_id_variant):
			continue

		var saved_quest_variant: Variant = saved_quests[quest_id_variant]
		if not saved_quest_variant is Dictionary:
			return false
		var saved_quest: Dictionary = saved_quest_variant
		var status_variant: Variant = saved_quest.get("status")
		if not _is_integer_value(status_variant):
			return false
		var status: int = int(float(status_variant))
		if status < QuestStatus.NOT_STARTED or status > QuestStatus.COMPLETED:
			return false

		var definition: Dictionary = _definitions[quest_id_variant]
		if definition.has("progress_order") and saved_quest.has("objective_progress"):
			var progress_variant: Variant = saved_quest["objective_progress"]
			if typeof(progress_variant) != TYPE_STRING:
				return false
			var progress_order: Array = definition["progress_order"]
			if not progress_order.has(progress_variant):
				return false

	for quest_id_variant in update_order_variant:
		if typeof(quest_id_variant) != TYPE_STRING:
			return false

	return (
		slice.can_restore(data.get("vertical_slice", {}))
		and story.can_restore(data.get("main_story", {}), saved_quests)
		and festival.can_restore(data.get("festival", {}))
		and _valid_party_progress(data.get("festival", {}), data.get("main_story", {}).get("responses", {}))
	)


func restore_save_data(saved_data: Variant) -> bool:
	if not can_restore_save_data(saved_data):
		push_warning("Cannot restore quest data: save data is invalid.")
		return false

	var data: Dictionary = saved_data
	slice.restore(data.get("vertical_slice", {}))
	story.restore(data.get("main_story", {}))
	festival.restore(data.get("festival", {}))
	var saved_quests: Dictionary = data["quests"]
	for id: String in _definitions:
		var state: Dictionary = _initial_state(id)
		var saved_quest: Dictionary = saved_quests.get(id, {})
		state["status"] = int(saved_quest.get("status", QuestStatus.NOT_STARTED))
		if state.has("objective_progress") and saved_quest.has("objective_progress"):
			state["objective_progress"] = saved_quest["objective_progress"]
		_states[id] = state

	_quest_update_order.clear()
	for quest_id_variant in data["update_order"]:
		var quest_id: String = str(quest_id_variant)
		if _definitions.has(quest_id) and not _quest_update_order.has(quest_id):
			_quest_update_order.append(quest_id)

	return true


func get_latest_active_quest_id() -> String:
	if slice != null and not slice.tracked.is_empty() and slice.status(slice.tracked) in [QuestStatus.ACTIVE, QuestStatus.READY_TO_COMPLETE]:
		return slice.tracked
	for index in range(_quest_update_order.size() - 1, -1, -1):
		var quest_id: String = _quest_update_order[index]
		var status: int = get_quest_status(quest_id)
		if status == QuestStatus.ACTIVE or status == QuestStatus.READY_TO_COMPLETE:
			return quest_id

	return ""


func _record_quest_update(quest_id: String) -> void:
	_quest_update_order.erase(quest_id)
	_quest_update_order.append(quest_id)


func get_quest_title(quest_id: String) -> String:
	if festival != null and festival.definitions.has(quest_id):
		return festival.definitions[quest_id]["title"]
	if story != null and story.titles.has(quest_id):
		return story.titles[quest_id]
	if slice != null and slice.definitions.has(quest_id):
		return slice.definitions[quest_id]["title"]
	if not _definitions.has(quest_id):
		return ""

	return _definitions[quest_id]["title"]


func get_quest_description(quest_id: String) -> String:
	if slice != null and slice.definitions.has(quest_id):
		return slice.definitions[quest_id]["description"]
	if not _definitions.has(quest_id):
		return ""

	var description: String = _definitions[quest_id]["description"]
	if description.contains("{advance}"):
		var advance := WalletManager.format_vnd(get_quest_advance(quest_id))
		return description.replace("{advance}", advance.trim_suffix(" đ") + " đồng")
	return description


func get_story_objective(current: Dictionary) -> String:
	if current.has("legacy"):
		var objective := get_quest_objective(current["legacy"])
		return current["text"] if objective.is_empty() else objective
	var steps: Array = current["steps"]
	var step: Dictionary = steps.front()
	if steps.size() > 1:
		for candidate: Dictionary in steps:
			if candidate["target"] == story.tracked_target:
				return candidate.get("hud", candidate["title"])
		return current.get("group_hud", "Còn %d mục tiêu · Xem J" % current["remaining"])
	if step.id == "photo_confirm" and story.photo_meeting:
		return "Hỏi Tuấn tại đây hoặc ở Bến xe"
	if step["id"] == "start_festival" and festival.can_open():
		return "Ra sân chung chọn giờ khai hội"
	return step.get("hud", step["title"])


func get_quest_objective(quest_id: String, now: int = -1) -> String:
	if slice != null and slice.definitions.has(quest_id):
		var status: int = slice.status(quest_id)
		if status == QuestStatus.ACTIVE:
			var step: Dictionary = slice.pending_steps(quest_id).front()
			var objective: String = step.get("hud", step["label"])
			var remaining: int = slice.remaining(quest_id, now) if now >= 0 else -1
			if remaining >= 0:
				objective = "%d phút · %s" % [remaining, objective]
			return objective
		if status == QuestStatus.READY_TO_COMPLETE:
			return slice.definitions[quest_id]["ready_objective"]
		return "Nhiệm vụ đã hoàn thành." if status == QuestStatus.COMPLETED else ""
	if not _states.has(quest_id):
		return ""

	var definition: Dictionary = _definitions[quest_id]
	var state: Dictionary = _states[quest_id]
	var status: int = state["status"]

	if status == QuestStatus.NOT_STARTED:
		return ""
	if status == QuestStatus.ACTIVE:
		if state.has("objective_progress"):
			return definition["objectives"][state["objective_progress"]]
		return definition["active_objective"]
	if status == QuestStatus.READY_TO_COMPLETE:
		return definition["ready_objective"]
	if status == QuestStatus.COMPLETED:
		return "Nhiệm vụ đã hoàn thành."

	return ""


func _on_slice_changed(id: String) -> void:
	quest_updated.emit(id, slice.status(id) if not id.is_empty() else QuestStatus.NOT_STARTED)


func _on_festival_changed(id: String) -> void:
	quest_updated.emit(id, QuestStatus.COMPLETED if festival.did(id) else QuestStatus.ACTIVE)


func _is_integer_value(value: Variant) -> bool:
	var value_type: int = typeof(value)
	if value_type != TYPE_INT and value_type != TYPE_FLOAT:
		return false

	var number: float = float(value)
	return is_finite(number) and number == floorf(number)

func _party_guard(step: String) -> bool:
	if step == "start_festival":
		return festival.can_open() and festival.response("open_party") in ["now", "later"]
	return festival.party_done

func _valid_party_progress(saved: Dictionary, answers: Dictionary) -> bool:
	if saved.get("version") != 3 and saved.get("version") != FESTIVAL.SAVE_VERSION:
		return true
	if saved.party_done:
		return answers.has("start_festival")
	if answers.has("join_festival"):
		return false
	if answers.has("start_festival"):
		var party: Dictionary = saved.records.get("fest_14", {})
		return party.get("done") == ["check_board", "open_party"] and party.decisions.get("open_party") in ["now", "later"]
	return true
