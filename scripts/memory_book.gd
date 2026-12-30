extends RefCounted
## A chronological index only. Quest flags and original choices always belong to the game.
const LIFE = preload("res://scripts/life_state.gd")
const SOCIAL := {"visit_lan": "NPC_CoLan", "visit_tu": "NPC_BacTu", "snack": "NPC_CoHoa", "sell": "NPC_ChuBay", "tea": "", "pho_field": "NPC_BacNam", "pho_rain": "NPC_BacNam"}


static func _valid_guest(key: String, npc: String) -> bool:
	return SOCIAL[key] == npc if not SOCIAL[key].is_empty() else LIFE.NEIGHBORS.has(npc)
const LIMIT := 3
const DIRECTORY := "user://memory_book/"
const CATALOG := "res://data/album/memories.json"

var rows: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var catalog: Dictionary = {}
var folder := ""
var _today := 0
var _tried: Array[String] = []


func _init() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	if data is Dictionary:
		catalog = data
	folder = _token()


func _token() -> String:
	return "%08x%08x" % [rng.randi(), rng.randi()]


static func _valid_token(value: Variant) -> bool:
	return value is String and value.length() == 16 and value.is_valid_hex_number(false) and not value.begins_with("-") and not value.begins_with("+")


func path(row: Dictionary) -> String:
	return DIRECTORY + folder + "/" + row.photo + ".png"


func snapshot() -> Dictionary:
	return {"version": 1, "folder": folder, "rows": rows, "day": _today, "tried": _tried}


func restore(raw: Dictionary, milestones: Array[String], day: int) -> void:
	rows.clear()
	_tried.clear()
	_today = day
	if raw.get("version") == 1 and _valid_token(raw.get("folder")) and raw.get("rows") is Array:
		folder = raw.folder
		var social_count := 0
		for entry: Variant in raw.rows.slice(0, milestones.size() + LIMIT):
			if not entry is Dictionary or not _valid_token(entry.get("photo")):
				continue
			var key: Variant = entry.get("key")
			if not key is String or not catalog.has(key):
				continue
			var row := {"key": key, "photo": entry.photo}
			if SOCIAL.has(key):
				var npc: Variant = entry.get("npc")
				var score: Variant = entry.get("score")
				if not npc is String or not _valid_guest(key, npc):
					continue
				if social_count >= LIMIT or typeof(score) not in [TYPE_INT, TYPE_FLOAT] or score < 0 or score > 1:
					continue
				social_count += 1
				row.merge({"npc": npc, "score": float(score), "fixed": entry.get("fixed") == true})
			elif key not in milestones or has(key):
				continue
			rows.append(row)
		if raw.get("day") == day and raw.get("tried") is Array:
			for tag: Variant in raw.tried.slice(0, SOCIAL.size() + LIFE.NEIGHBORS.size()):
				if tag is String and tag.length() <= 48 and tag not in _tried:
					_tried.append(tag)
	# Legacy saves have no recorded chronology. Only reconstruct proven milestones.
	for key: String in milestones:
		add_once(key)


func has(key: String) -> bool:
	for row: Dictionary in rows:
		if row.key == key:
			return true
	return false


func add_once(key: String) -> Dictionary:
	if not catalog.has(key) or has(key):
		return {}
	var row := {"key": key, "photo": _token()}
	rows.append(row)
	return row


func encounter(key: String, npc: String, day: int) -> Dictionary:
	if not SOCIAL.has(key) or not catalog.has(key) or not _valid_guest(key, npc):
		return {}
	var tag := key + "/" + npc
	if day != _today:
		_today = day
		_tried.clear()
	if tag in _tried:
		return {}
	var chosen: Array[Dictionary] = []
	var options: Array[Dictionary] = []
	for row: Dictionary in rows:
		if row.has("npc"):
			if row.fixed:
				chosen.append(row)
			else:
				options.append(row)
	if chosen.size() >= LIMIT:
		return {}
	_tried.append(tag)
	var candidate := {"key": key, "npc": npc, "score": rng.randf(), "fixed": false, "photo": _token()}
	options.append(candidate)
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	# Prefer a new neighbor, then a different action. Never displace a published picture.
	for field: String in ["npc", "key", "photo"]:
		for option: Dictionary in options:
			if chosen.size() < LIMIT and not _contains(chosen, field, option[field]) and option not in chosen:
				chosen.append(option)
	if candidate not in chosen:
		return {}
	for option: Dictionary in options:
		if option not in chosen:
			rows.erase(option)
	rows.append(candidate)
	return candidate


func _contains(items: Array[Dictionary], field: String, value: String) -> bool:
	for item: Dictionary in items:
		if item[field] == value:
			return true
	return false


func publish() -> void:
	for row: Dictionary in rows:
		if row.has("npc"):
			row.fixed = true


func describe(row: Dictionary) -> Dictionary:
	var text: Array = catalog[row.key]
	var body: String = text[2]
	if row.key == "tea":
		body = body % LIFE.NEIGHBORS[row.npc]
	return {"key": row.key, "place": text[0], "title": text[1], "body": body, "fallback": int(text[3]), "path": path(row)}
