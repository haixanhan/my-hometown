extends RefCounted

const PATH := "res://data/quests/core.json"
const SCHEMA_VERSION := 1
const MAX_SAVE_INTEGER := 9007199254740991.0


static func load_core() -> Dictionary:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return {"error": "Không mở được " + PATH}
	return parse(file.get_as_text())


static func parse(source: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(source) != OK:
		return {"error": "JSON dòng %d: %s" % [json.get_error_line(), json.get_error_message()]}
	if not json.data is Dictionary or json.data.get("schema_version") != SCHEMA_VERSION:
		return {"error": "Phiên bản danh mục nhiệm vụ không hợp lệ."}
	var records: Variant = json.data.get("quests")
	if not records is Array or records.is_empty():
		return {"error": "Danh mục cần có danh sách nhiệm vụ."}

	var definitions: Dictionary = {}
	for record: Variant in records:
		if not record is Dictionary:
			return {"error": "Mỗi nhiệm vụ phải là một đối tượng JSON."}
		var id: Variant = record.get("id")
		if not id is String or not id.is_valid_identifier():
			return {"error": "ID nhiệm vụ không hợp lệ."}
		if definitions.has(id):
			return {"error": "Trùng ID nhiệm vụ " + id}
		var error: String = _validate_definition(record)
		if not error.is_empty():
			return {"error": "%s: %s" % [id, error]}
		definitions[id] = record
	return {"definitions": definitions}


static func _validate_definition(record: Dictionary) -> String:
	for key: String in ["title", "description", "ready_objective"]:
		if not _has_text(record.get(key)):
			return "Thiếu " + key
	if not _valid_amount(record.get("reward_money")):
		return "Tiền thưởng không hợp lệ."
	for key: String in ["advance_money", "reputation_reward"]:
		if record.has(key) and not _valid_amount(record[key]):
			return "Giá trị không hợp lệ ở " + key
	if record.has("reputation_region") and not _has_text(record["reputation_region"]):
		return "Khu vực danh tiếng không hợp lệ."

	if not record.has("progress_order"):
		if record.has("objectives") or not _has_text(record.get("active_objective")):
			return "Cần active_objective cho nhiệm vụ một bước."
		return ""

	var order: Variant = record["progress_order"]
	var objectives: Variant = record.get("objectives")
	if not order is Array or order.size() < 2 or not objectives is Dictionary:
		return "Chuỗi mục tiêu không hợp lệ."
	var seen: Dictionary = {}
	for step: Variant in order:
		if not step is String or not step.is_valid_identifier() or seen.has(step):
			return "ID bước không hợp lệ hoặc bị trùng."
		if not _has_text(objectives.get(step)):
			return "Thiếu nội dung của bước " + step
		seen[step] = true
	if seen.size() != objectives.size():
		return "Có mục tiêu nằm ngoài progress_order."
	return ""


static func _has_text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


static func _valid_amount(value: Variant) -> bool:
	if not (value is int or value is float):
		return false
	var amount: float = float(value)
	return is_finite(amount) and amount >= 0.0 and amount <= MAX_SAVE_INTEGER and amount == floorf(amount)
