extends RefCounted

const PATH := "res://data/quests/vertical_slice.json"
const ITEMS = preload("res://scripts/item_database.gd")
const LIFE = preload("res://scripts/life_state.gd")
const REGIONS := ["neighborhood", "cho", "ben_xe"]
const POINT_KINDS := ["produce", "door", "stall", "wallet", "desk", "cat", "visit", "awning", "chair", "clue", "gate", "festival"]
const STEP_TYPES := ["buy", "bring", "point", "talk", "visit", "choice", "game"]


static func load_data() -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK:
		return {"error": "Không đọc được danh mục Q01–Q15, dòng %d." % json.get_error_line()}
	var result: Dictionary = validate(json.data)
	if result.has("error"):
		return result
	for index: int in range(1, 16):
		if not result["definitions"].has("q%02d" % index):
			return {"error": "Thiếu nhiệm vụ Q%02d." % index}
	for id: String in ["herbs", "white", "alley_gate", "rain_awning", "weekend_stall"]:
		if not result["points"].has(id):
			return {"error": "Thiếu địa điểm " + id}
	return result


static func validate(data: Variant) -> Dictionary:
	if not data is Dictionary or data.get("version") != 1:
		return {"error": "Phiên bản danh mục Q01–Q15 không hợp lệ."}
	var points: Variant = data.get("points")
	var quests: Variant = data.get("quests")
	if not points is Dictionary or not quests is Array or quests.is_empty():
		return {"error": "Thiếu danh mục nhiệm vụ hoặc địa điểm."}
	for id: Variant in points:
		var point: Variant = points[id]
		if not _id(id) or not point is Array or point.size() != 4:
			return {"error": "Địa điểm không hợp lệ: " + str(id)}
		if point[0] not in REGIONS or not _pair(point[1], 0, 1535) or not _text(point[2]) or point[3] not in POINT_KINDS:
			return {"error": "Dữ liệu địa điểm không hợp lệ: " + id}

	var definitions: Dictionary = {}
	for record: Variant in quests:
		if not record is Dictionary or not _id(record.get("id")) or definitions.has(record["id"]):
			return {"error": "ID nhiệm vụ thiếu hoặc trùng."}
		var error: String = _validate_quest(record, points, definitions)
		if not error.is_empty():
			return {"error": "%s: %s" % [record["id"], error]}
		definitions[record["id"]] = record
	return {"definitions": definitions, "points": points}


static func _validate_quest(record: Dictionary, points: Dictionary, prior: Dictionary) -> String:
	if record.has("active_note") and not _text(record["active_note"]):
		return "Thiếu nội dung active_note"
	for key: String in ["title", "description", "thanks", "ready_objective"]:
		if not _text(record.get(key)):
			return "Thiếu nội dung " + key
	if not _target(record.get("offer"), points) or (record.get("finish") != "" and not _target(record.get("finish"), points)):
		return "Người giao hoặc điểm trả không tồn tại."
	if record.get("region") not in REGIONS or not integer(record.get("money"), 0, 1000000) or not integer(record.get("rep"), 0, 100):
		return "Khu vực hoặc phần thưởng không hợp lệ."
	var friends: Variant = record.get("friends")
	if not friends is Dictionary:
		return "Thiếu danh sách quan hệ."
	for friend: Variant in friends:
		if not LIFE.NEIGHBORS.has(friend) or not integer(friends[friend], 1, 10):
			return "Điểm quan hệ không hợp lệ."
	for key: String in ["kit", "turn_in", "reward"]:
		if not _items(record.get(key, {})):
			return "Vật phẩm không hợp lệ tại " + key
	var after: Variant = record.get("after", [])
	if not after is Array:
		return "Điều kiện nhiệm vụ không hợp lệ."
	for id: Variant in after:
		if not prior.has(id):
			return "Điều kiện phải tham chiếu nhiệm vụ được khai báo trước: " + str(id)
	if record.get("event", "") not in ["", "wallet", "rain"] or not _schedule(record):
		return "Điều kiện thời gian không hợp lệ."
	if record.has("minutes") and not integer(record["minutes"], 1, 1440):
		return "Thời hạn không hợp lệ."
	var stages: Variant = record.get("stages")
	if not stages is Array or stages.is_empty():
		return "Thiếu mục tiêu."
	var seen: Dictionary = {}
	for stage: Variant in stages:
		if not stage is Array or stage.is_empty():
			return "Nhóm mục tiêu trống."
		for step: Variant in stage:
			if not step is Dictionary or not _id(step.get("id")) or seen.has(step["id"]):
				return "ID mục tiêu thiếu hoặc trùng."
			if not _validate_step(step, points):
				return "Dữ liệu mục tiêu không hợp lệ: " + step["id"]
			seen[step["id"]] = true
	return ""


static func _validate_step(step: Dictionary, points: Dictionary) -> bool:
	var type: Variant = step.get("type")
	var target: Variant = step.get("target")
	if type not in STEP_TYPES or not _text(step.get("label")) or not _schedule(step):
		return false
	if not (LIFE.NEIGHBORS.has(target) if type == "talk" else points.has(target)):
		return false
	if step.has("hud") and not _text(step["hud"]):
		return false
	if step.has("line") and not _text(step["line"]):
		return false
	for key: String in ["give", "take", "has"]:
		if not _items(step.get(key, {})):
			return false
	if type == "buy":
		return integer(step.get("price"), 1, 100000) and not step.get("give", {}).is_empty()
	if type == "bring":
		return not step.get("has", {}).is_empty()
	if type not in ["game", "choice"]:
		return true
	var options: Variant = step.get("options")
	if not options is Array or options.size() < 2 or not _text(step.get("detail")):
		return false
	if type == "game":
		return options.all(_text) and integer(step.get("answer"), 0, options.size() - 1)
	var ids: Array = []
	for option: Variant in options:
		if not option is Dictionary or not _id(option.get("id")) or ids.has(option["id"]):
			return false
		if not _text(option.get("label")) or not _text(option.get("result")):
			return false
		if not integer(option.get("money"), 0, 100000) or not integer(option.get("rep"), 0, 100):
			return false
		if option.has("friend") and not LIFE.NEIGHBORS.has(option["friend"]):
			return false
		ids.append(option["id"])
	return true


static func _target(value: Variant, points: Dictionary) -> bool:
	return value is String and (points.has(value) or LIFE.NEIGHBORS.has(value))


static func _schedule(data: Dictionary) -> bool:
	if data.has("weekday") and not integer(data["weekday"], 1, 7):
		return false
	return not data.has("hours") or (_pair(data["hours"], 0, 1440) and data["hours"][0] != data["hours"][1])


static func _items(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for id: Variant in data:
		if not id is String or ITEMS.get_definition(id).is_empty() or not integer(data[id], 1, 27):
			return false
	return true


static func _pair(data: Variant, minimum: int, maximum: int) -> bool:
	return data is Array and data.size() == 2 and integer(data[0], minimum, maximum) and integer(data[1], minimum, maximum)


static func integer(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == floorf(value)


static func _id(value: Variant) -> bool:
	return value is String and value.is_valid_identifier()


static func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()
