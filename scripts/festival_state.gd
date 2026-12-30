extends RefCounted

signal changed(fest_id: String)

const PATH := "res://data/quests/festival.json"
const SAVE_VERSION := 4
enum Program { UNSET = -1, BASIC, PARADE, FIREWORKS }
const PARADE_REPUTATION := 20
const FIREWORKS_REPUTATION := 50
const PROGRAM_NAMES := ["Trung thu ấm cúng", "Trung thu rộn ràng", "Trung thu đáng nhớ"]
var program: int = Program.UNSET
var party_done := false
var wish := ""
const WISHES := ["together", "home", "dream"]
const LOCKED := 0
const AVAILABLE := 1
const ACTIVE := 2
const READY := 3
const COMPLETE := 4
const F2_IDS: Array[String] = ["fest_01", "fest_02", "fest_03", "fest_04", "fest_05", "fest_06"]
const F3_IDS: Array[String] = ["fest_07", "fest_08", "fest_09", "fest_10"]
const F4_IDS: Array[String] = ["fest_11", "fest_12", "fest_13", "fest_14", "fest_15"]

var pillars: Dictionary = {}
var points: Dictionary = {}
var quests: Array = []
var definitions: Dictionary = {}
var _story: RefCounted
var _wallet: Node
var _records: Dictionary = {}


func configure(story_state: RefCounted, wallet_manager: Node) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary or int(data.get("version", 0)) != 2:
		return false
	if not data.get("pillars") is Dictionary or not data.get("points") is Dictionary or not data.get("quests") is Array:
		return false
	_story = story_state
	_wallet = wallet_manager
	pillars = data["pillars"]
	points = data["points"]
	quests = data["quests"]
	for entry: Variant in quests:
		if not entry is Dictionary or not _valid_quest(entry) or definitions.has(entry["id"]):
			return false
		definitions[entry["id"]] = entry
	return F2_IDS.all(func(id: String) -> bool: return definitions.has(id))


func _valid_quest(quest: Dictionary) -> bool:
	if not _id(quest.get("id")) or not _text(quest.get("title")) or not _text(quest.get("summary")):
		return false
	if quest.get("type") not in ["B", "P"] or not pillars.has(quest.get("pillar")):
		return false
	if int(quest.get("chapter", 0)) not in range(1, 5):
		return false
	if not quest.has("steps"):
		return true
	if not quest["steps"] is Array or quest["steps"].is_empty() or int(quest.get("reward_money", -1)) < 0:
		return false
	var seen: Dictionary = {}
	for step: Variant in quest["steps"]:
		if not step is Dictionary or not _id(step.get("id")) or seen.has(step["id"]):
			return false
		if not _text(step.get("target")) or not _text(step.get("title")) or not _text(step.get("text")) or not _text(step.get("action")):
			return false
		var options: Variant = step.get("options", [])
		if not options is Array:
			return false
		for option: Variant in options:
			if not option is Dictionary or not _id(option.get("id")) or not _text(option.get("label")) or not _text(option.get("feedback")):
				return false
			if int(option.get("cost", 0)) < 0:
				return false
		if step.has("answer") and not options.any(func(option: Dictionary) -> bool: return option["id"] == step["answer"]):
			return false
		seen[step["id"]] = true
	return true


func board_open() -> bool:
	return status("fest_01") != LOCKED or not _records.is_empty()


func status(id: String) -> int:
	var quest: Dictionary = definitions.get(id, {})
	if quest.is_empty() or not quest.has("steps"):
		return LOCKED
	var record: Dictionary = _records.get(id, {})
	if id == "fest_14" and party_done and wish.is_empty():
		# A migrated story already held its celebration. It has no new payout.
		return COMPLETE
	if id == "fest_14" and not party_done and not can_open():
		return LOCKED
	if record.get("claimed", false) and (id != "fest_14" or party_done):
		return COMPLETE
	if id == "fest_14" and not party_done and not record.is_empty():
		return ACTIVE
	if not record.is_empty():
		return READY if record["done"].size() == quest["steps"].size() else ACTIVE
	return AVAILABLE if _available(quest) else LOCKED


func _available(quest: Dictionary) -> bool:
	for step_id: String in quest.get("after_story", []):
		if not _story.call("did", step_id):
			return false
	for id: String in quest.get("after_fest", []):
		if status(id) != COMPLETE:
			return false
	var count_rule: Dictionary = quest.get("after_story_count", {})
	if not count_rule.is_empty():
		var count: int = 0
		for step_id: String in count_rule["ids"]:
			if _story.call("did", step_id):
				count += 1
		if count < int(count_rule["count"]):
			return false
	var any_rules: Array = quest.get("unlock_any", [])
	if not any_rules.is_empty():
		var matched := false
		for rule: String in any_rules:
			var parts: PackedStringArray = rule.split(":", false, 1)
			if parts.size() == 2 and ((parts[0] == "story" and _story.call("did", parts[1])) or (parts[0] == "fest" and status(parts[1]) == COMPLETE)):
				matched = true
		if not matched:
			return false
	return true


func can_open() -> bool:
	return party_open() and _available(definitions["fest_14"])


func watching_pending() -> bool:
	return not party_done and _story.call("did", "start_festival") and response("open_party") in ["now", "later"]


func finish_party(choice: String) -> bool:
	if not watching_pending() or not can_open() or choice not in WISHES:
		return false
	wish = choice
	party_done = true
	changed.emit("fest_14")
	return true


func start(id: String) -> bool:
	if status(id) != AVAILABLE:
		return false
	_records[id] = {"done": [], "decisions": {}, "claimed": false}
	changed.emit(id)
	return true


func pending_step(id: String) -> Dictionary:
	if id == "fest_14" and not party_done and response("open_party") != "":
		return {"id": "watch", "target": "festival", "title": "Đêm Rằm", "text": "Cả sân đang chờ bạn.", "action": "Xem Đêm Rằm"}
	var quest: Dictionary = definitions.get(id, {})
	var done: Array = _records.get(id, {}).get("done", [])
	for step: Dictionary in quest.get("steps", []):
		if step["id"] not in done:
			return step
	return {}


func active_at(target: String) -> Dictionary:
	for id: String in F2_IDS + F3_IDS + F4_IDS:
		if status(id) != ACTIVE:
			continue
		var step: Dictionary = pending_step(id)
		if step.get("target") == target:
			return {"id": id, "quest": definitions[id], "step": step}
	return {}


static func program_for(reputation: int) -> int:
	if reputation >= FIREWORKS_REPUTATION:
		return Program.FIREWORKS
	return Program.PARADE if reputation >= PARADE_REPUTATION else Program.BASIC


func advance(id: String, step_id: String, option_id: String = "", reputation: int = -1) -> String:
	if step_id == "watch":
		return "Hãy xem hết đêm hội."
	if id == "fest_14" and step_id == "check_board" and option_id == "wait" and status(id) == ACTIVE and pending_step(id).get("id") == step_id:
		return ""
	if status(id) != ACTIVE:
		return "Việc này chưa được nhận hoặc đã hoàn thành."
	var step: Dictionary = pending_step(id)
	if step.get("id") != step_id:
		return "Hãy hoàn thành mục hiện tại trước."
	var options: Array = step.get("options", [])
	if not options.is_empty():
		var selected: Dictionary = {}
		for option: Dictionary in options:
			if option["id"] == option_id:
				selected = option
				break
		if selected.is_empty():
			return "Hãy chọn một phương án."
		if step.has("answer") and step["answer"] != option_id:
			return selected["feedback"]
		var cost: int = int(selected.get("cost", 0))
		if cost > 0 and not _wallet.spend_money(cost):
			return "Chưa đủ tiền mua vật liệu. Có thể chọn ngồi dạy bọn trẻ thay vì mua."
		if step_id == "open_party":
			if reputation < 0 or program != Program.UNSET:
				return "Hãy kiểm tra lại chương trình trước khi khai hội."
			# Freeze before changed emits, including saves taken during the film.
			program = program_for(reputation)
		_records[id]["decisions"][step_id] = option_id
	_records[id]["done"].append(step_id)
	changed.emit(id)
	return ""


func claim(id: String) -> String:
	if status(id) != READY:
		return "Chưa có phần thưởng để nhận."
	var reward: int = int(definitions[id].get("reward_money", 0))
	if reward > _wallet.MAX_BALANCE - _wallet.get_balance():
		return "Ví đã đạt giới hạn. Hãy chi bớt rồi nhận thưởng."
	_records[id]["claimed"] = true
	if reward > 0:
		_wallet.add_money(reward)
	changed.emit(id)
	return ""


func did(id: String) -> bool:
	return status(id) == COMPLETE


func response(id: String) -> String:
	for quest_id: String in _records:
		var decision: String = str(_records[quest_id]["decisions"].get(id, ""))
		if not decision.is_empty():
			return decision
	return ""


func pillar_complete(pillar: String) -> bool:
	for id: String in pillars[pillar]["required"]:
		if not did(id):
			return false
	return true


func party_open() -> bool:
	for id: String in ["food", "light", "lion", "fireworks", "union"]:
		if not pillar_complete(id):
			return false
	return true


func sparkle() -> int:
	var total: int = 0
	for quest: Dictionary in quests:
		if quest["type"] == "P" and did(quest["id"]):
			total += 1
	return mini(total, 6)


func pillar_progress(pillar: String) -> Dictionary:
	var required: Array = pillars[pillar]["required"]
	var done: int = 0
	for id: String in required:
		if did(id):
			done += 1
	return {"done": done, "total": required.size()}


func capture() -> Dictionary:
	return {} if _records.is_empty() and not party_done else {
		"version": SAVE_VERSION, "records": _records.duplicate(true), "party_done": party_done, "wish": wish,
		"program": program,
	}


func can_restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if data.get("version") == 1:
		return data.get("responses") is Dictionary and data["responses"].keys().all(func(id: Variant) -> bool: return definitions.has(str(id)))
	# JSON numbers are floats. Normalize before matching an integer array.
	var raw: Variant = data.get("version")
	if not (raw is int or raw is float) or raw != floorf(raw):
		return false
	var version := int(raw)
	if version in [3, SAVE_VERSION]:
		if not data.get("party_done") is bool or data.get("wish") not in ["", "together", "home", "dream"]:
			return false
		if not data.party_done and not data.wish.is_empty():
			return false
	if version not in [2, 3, SAVE_VERSION] or not data.get("records") is Dictionary:
		return false
	if version in [3, SAVE_VERSION] and data.party_done and not data.wish.is_empty():
		var party: Variant = data.records.get("fest_14")
		if not party is Dictionary or party.get("done") != ["check_board", "open_party"]:
			return false
	for id: Variant in data["records"]:
		if not definitions.has(str(id)) or not _valid_record(definitions[str(id)], data["records"][id]):
			return false
	if version == SAVE_VERSION:
		var opening: Dictionary = data.records.get("fest_14", {})
		var confirmed: bool = "open_party" in opening.get("done", [])
		if confirmed != (opening.get("decisions", {}).get("open_party") in ["now", "later"]) and not data.party_done:
			return false
		var level: Variant = data.get("program")
		if data.party_done or confirmed:
			return level == Program.BASIC or level == Program.PARADE or level == Program.FIREWORKS
		return level == Program.UNSET
	return true


func _valid_record(quest: Dictionary, record: Variant) -> bool:
	if not record is Dictionary or not record.get("done") is Array or not record.get("decisions") is Dictionary or not record.get("claimed") is bool:
		return false
	var ids: Array = quest.get("steps", []).map(func(step: Dictionary) -> String: return step["id"])
	for i in record["done"].size():
		if i >= ids.size() or record["done"][i] != ids[i]:
			return false
	return not record["claimed"] or record["done"].size() == ids.size()


func restore(data: Dictionary) -> void:
	_records.clear()
	party_done = data.get("party_done", _story.call("did", "start_festival"))
	wish = data.get("wish", "")
	# Previous releases always showed the complete program, even at zero sparkle.
	program = Program.FIREWORKS if party_done else Program.UNSET
	if data.get("version") == SAVE_VERSION:
		program = int(data.program)
	if data.get("version") == 1:
		for id: Variant in data.get("responses", {}):
			var quest_id := str(id)
			var quest: Dictionary = definitions.get(quest_id, {})
			if quest.has("steps"):
				_records[quest_id] = {
					"done": quest["steps"].map(func(step: Dictionary) -> String: return step["id"]),
					"decisions": {}, "claimed": true,
				}
		if _records.has("fest_14") and not party_done:
			_records.fest_14.decisions = {"check_board": "ready", "open_party": "now"}
			program = Program.FIREWORKS
		return
	_records = data.get("records", {}).duplicate(true)
	# Older builds could mark the board ready without showing the party.
	if data.get("version") == 2 and not party_done and _records.has("fest_14"):
		var old: Dictionary = _records["fest_14"]
		if old.claimed:
			old.decisions = {"check_board": "ready", "open_party": "now"}
		else:
			_records.erase("fest_14")
	if data.get("version") != SAVE_VERSION and response("open_party") in ["now", "later"]:
		program = Program.FIREWORKS


func _id(value: Variant) -> bool:
	return value is String and value.is_valid_identifier()


func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()
