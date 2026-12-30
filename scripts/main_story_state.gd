extends RefCounted

signal changed(quest_id: String)

const PATH := "res://data/quests/main_story.json"
const CATALOG_VERSION := 1
const SAVE_VERSION := 5
const COMPLETE := 3
const V1_MARKET_CHECKPOINTS := {
	"market_demo": ["market_leaves", "market_steamer", "market_tray_one", "market_tray_two", "market_tray_three"],
	"take_photo": ["market_guest"],
}

var chapters: Array = []
var points: Dictionary = {}
var quests: Array = []
var titles: Dictionary = {}
var tracked: bool = false
var tracked_target: String = ""
var _responses: Dictionary = {}
var party_guard: Callable
var _legacy_status: Callable
# Session-only hint. Continue always has a permanent meeting point.
var photo_meeting := false
var p7 := preload("res://scripts/p7_state.gd").new()
const NOTES := ["market_list", "recipe_mai", "recipe_hanh", "photo_school", "photo_field",
	"photo_river", "yard_lan", "yard_sau", "recipe_sau"]
var notes: Array[String] = []


func remember(id: String) -> void:
	if id in NOTES and not notes.has(id) and not did(id):
		notes.append(id)
		changed.emit("")


func step_data(id: String) -> Dictionary:
	for quest: Dictionary in quests:
		for stage: Dictionary in quest.stages:
			for step: Dictionary in stage.get("steps", []):
				if step.id == id:
					return step
	return {}


func configure(legacy: Dictionary, status: Callable) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary or data.get("version") != CATALOG_VERSION:
		return false
	if not data.get("chapters") is Array or not data.get("points") is Dictionary or not data.get("quests") is Array:
		return false
	if data["chapters"].is_empty() or data["quests"].is_empty():
		return false
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/world.json"))
	for entry: Variant in data["points"].values():
		if not entry is Array or entry.size() != 5 or not world["regions"].has(entry[0]):
			return false
		if typeof(entry[1]) not in [TYPE_INT, TYPE_FLOAT] or typeof(entry[2]) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if not _text(entry[3]) or entry[4] not in ["board", "note", "tuan", "table", "yard", "stall", "guest"]:
			return false
	var step_ids: Dictionary = {}
	var quest_titles: Dictionary = {}
	var previous_chapter: int = 1
	for quest: Variant in data["quests"]:
		if not quest is Dictionary or not _text(quest.get("id")) or quest_titles.has(quest["id"]):
			return false
		if not _text(quest.get("title")) or not _text(quest.get("summary")) or not quest.get("stages") is Array:
			return false
		var number: int = int(quest.get("chapter", 0))
		if number < previous_chapter or number > previous_chapter + 1 or number > data["chapters"].size():
			return false
		for stage: Variant in quest["stages"]:
			if not stage is Dictionary:
				return false
			if stage.has("legacy"):
				if not legacy.has(stage["legacy"]) or not _text(stage.get("text")):
					return false
				continue
			if not stage.get("steps") is Array or int(stage.get("need", 0)) not in range(1, stage["steps"].size() + 1):
				return false
			if stage.has("group_hud"):
				var hints: Variant = stage["group_hud"]
				var count := mini(int(stage["need"]), stage["steps"].size() - 1)
				if not hints is Array or hints.size() != count or not hints.all(_text):
					return false
			var first: Variant = stage["steps"][0]
			var tray_stage: bool = first is Dictionary and first.has("tray")
			if tray_stage and int(stage["need"]) != stage["steps"].size():
				return false
			for step: Variant in stage["steps"]:
				if not _valid_step(step, step_ids, data["points"]):
					return false
				if step.has("tray") != tray_stage or (tray_stage and step["target"] != first["target"]):
					return false
				step_ids[step["id"]] = true
		if quest["stages"].is_empty():
			return false
		previous_chapter = number
		quest_titles[quest["id"]] = quest["title"]
	chapters = data["chapters"]
	points = data["points"]
	quests = data["quests"]
	titles = quest_titles
	_legacy_status = status
	return true


func _valid_step(step: Variant, ids: Dictionary, locations: Dictionary) -> bool:
	if not step is Dictionary or not locations.has(step.get("target")):
		return false
	if step.has("hud") and not _text(step["hud"]):
		return false
	for key: String in ["id", "title", "text", "action"]:
		if not _text(step.get(key)):
			return false
	if ids.has(step["id"]) or step.get("document", "") not in ["", "photo", "letter"]:
		return false
	if step.has("note") and (not step.has("document") or not _text(step["note"])):
		return false
	if not step.get("options", []) is Array:
		return false
	if step.has("tray"):
		if not step["tray"] is Array or step["tray"].size() != 3 or not step.get("options", []).is_empty():
			return false
		if step.has("served") and not _text(step["served"]):
			return false
		for quantity: Variant in step["tray"]:
			if not (quantity is int or quantity is float) or quantity != int(quantity) or int(quantity) not in range(5):
				return false
	var options: Dictionary = {}
	for option: Variant in step.get("options", []):
		if not option is Dictionary or not _text(option.get("id")) or options.has(option["id"]):
			return false
		if not _text(option.get("label")) or not _text(option.get("feedback")):
			return false
		options[option["id"]] = true
	return not step.has("answer") or options.has(step["answer"])


func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


func current() -> Dictionary:
	for quest: Dictionary in quests:
		for stage: Dictionary in quest["stages"]:
			if stage.has("legacy"):
				if int(_legacy_status.call(stage["legacy"])) != COMPLETE:
					return {"quest": quest, "legacy": stage["legacy"], "text": stage["text"], "steps": []}
				continue
			var pending: Array = stage["steps"].filter(func(step: Dictionary) -> bool: return not _responses.has(step["id"]))
			var done: int = stage["steps"].size() - pending.size()
			var remains: int = int(stage["need"]) - done
			if remains > 0:
				var current := {"quest": quest, "steps": pending, "remaining": remains,
					"intro": stage == quest["stages"].front() and done == 0}
				if pending.size() > 1 and stage.has("group_hud"):
					current["group_hud"] = stage["group_hud"][done]
				return current
	return {}


func response(id: String) -> String:
	return str(_responses.get(id, ""))


func did(id: String) -> bool:
	return _responses.has(id)


func helped_market_stalls() -> bool:
	# Any two stalls in story_04 unlock the neighborhood's optional errands.
	return int(did("help_greens")) + int(did("help_dry")) + int(did("help_fish")) >= 2


func document_notes(document: String) -> PackedStringArray:
	var notes: PackedStringArray = []
	for quest: Dictionary in quests:
		for stage: Dictionary in quest["stages"]:
			for step: Dictionary in stage.get("steps", []):
				if step.get("document") == document and step.has("note") and did(step["id"]):
					notes.append(step["note"])
	return notes


func finish(step_id: String, option: String = "") -> bool:
	if step_id in ["start_festival", "join_festival", "closing"] and party_guard.is_valid() and not party_guard.call(step_id):
		return false
	var active: Dictionary = current()
	for step: Dictionary in active.get("steps", []):
		if step["id"] == step_id and _valid_answer(step, option):
			_responses[step_id] = option
			if step["target"] == tracked_target or active["remaining"] == 1:
				tracked_target = ""
			changed.emit(active["quest"]["id"])
			return true
	return false


func set_tracked(value: bool, target: String = "") -> void:
	if tracked == value and tracked_target == target:
		return
	tracked = value
	tracked_target = target
	changed.emit("")


func capture() -> Dictionary:
	var past := p7.capture()
	var result := {} if _responses.is_empty() and not tracked and notes.is_empty() and past.is_empty() else {
		"version": SAVE_VERSION, "responses": _responses.duplicate(), "tracked": tracked, "target": tracked_target,
	}
	if not notes.is_empty():
		result.notes = notes.duplicate()
	if not past.is_empty():
		result.p7 = past
	return result


func can_restore(data: Variant, core: Dictionary) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if data.has("notes"):
		if not data.notes is Array or data.notes.size() > NOTES.size():
			return false
		for key in data.notes:
			if not key is String or key not in NOTES or data.notes.count(key) != 1:
				return false
	var version: Variant = data.get("version")
	if version != 1 and version != 2 and version != 3 and version != 4 and version != SAVE_VERSION:
		return false
	if not data.get("responses") is Dictionary or not data.get("tracked") is bool:
		return false
	var target: Variant = data.get("target", "")
	if not target is String or (not target.is_empty() and (not data["tracked"] or not points.has(target))):
		return false
	var responses: Dictionary = _restored_responses(data)
	var verified: int = 0
	var earlier_complete: bool = true
	for quest: Dictionary in quests:
		for stage: Dictionary in quest["stages"]:
			if stage.has("legacy"):
				earlier_complete = earlier_complete and int(core.get(stage["legacy"], {}).get("status", 0)) == COMPLETE
				continue
			var count: int = 0
			for step: Dictionary in stage["steps"]:
				if not responses.has(step["id"]):
					continue
				var option: Variant = responses[step["id"]]
				if not earlier_complete or not option is String or not _valid_answer(step, option):
					return false
				count += 1
			if count > int(stage["need"]):
				return false
			verified += count
			earlier_complete = earlier_complete and count == int(stage["need"])
	return verified == responses.size()


func restore(data: Dictionary) -> void:
	photo_meeting = false
	p7.restore(data.get("p7"))
	notes.assign(data.get("notes", []))
	_responses = _restored_responses(data)
	tracked = data.get("tracked", false)
	tracked_target = data.get("target", "")


func _restored_responses(data: Dictionary) -> Dictionary:
	var responses: Dictionary = data.get("responses", {}).duplicate()
	if data.get("version") == 1:
		for checkpoint: String in V1_MARKET_CHECKPOINTS:
			if responses.has(checkpoint):
				for step: String in V1_MARKET_CHECKPOINTS[checkpoint]:
					responses[step] = ""
	# Earlier saves placed and dressed the table in one action.
	if data.get("version", SAVE_VERSION) < 3 and responses.has("restore_yard") and not responses.has("clear_yard"):
		responses["clear_yard"] = "planter"
	# These stations had a single layout and stored an empty response before v4.
	if data.get("version", SAVE_VERSION) < 4:
		if responses.get("prep_food") == "":
			responses["prep_food"] = "rice"
		if responses.get("prep_flags") == "":
			responses["prep_flags"] = "sun"
	# The old festival theme became a serving assignment in story_10.
	if data.get("version", SAVE_VERSION) < 5:
		if responses.get("theme") == "kitchen":
			responses["theme"] = "self_serve"
		elif responses.get("theme") == "games":
			responses["theme"] = "serve"
	return responses


func _valid_answer(step: Dictionary, option: String) -> bool:
	var options: Array = step.get("options", [])
	if options.is_empty():
		return option.is_empty()
	if step.has("answer") and step["answer"] != option:
		return false
	return options.any(func(entry: Dictionary) -> bool: return entry["id"] == option)
