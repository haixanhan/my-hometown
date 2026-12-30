extends RefCounted

# The numbered IDs are stable across campaigns. No world coordinates or inventory.
const GROUPS := [[1,3,4], [2,5,6,7], [8,9,10]]
const IDENTITY := [4,6,8,10]
var clues: Array[int] = []
var seeds: Array[int] = []
var topics: Array[int] = []
var objects: Array[int] = []
var stage := 0
var reply := -1
var invited := false
var played := false


func _has_any(ids: Array) -> bool:
	for n: int in ids:
		if n in clues:
			return true
	return false


func journal() -> bool:
	return clues.size() >= 3 and GROUPS.filter(_has_any).size() >= 2


func leads_home() -> bool:
	return clues.size() >= 5 and _has_any(GROUPS[2]) and _has_any(IDENTITY)


func capture() -> Dictionary:
	if clues.is_empty() and seeds.is_empty():
		return {}
	return {"version":1, "clues":clues.duplicate(), "tet":seeds.duplicate(),
		"stage":stage, "topics":topics.duplicate(), "objects":objects.duplicate(),
		"invited":invited, "reply":reply, "played":played}


func _ids(raw: Variant, limit: int) -> Array[int]:
	var result: Array[int] = []
	if raw is Array and raw.size() <= limit:
		for n: Variant in raw:
			if (n is int or n is float) and n >= 1 and n <= limit and int(n) == n and not result.has(int(n)):
				result.append(int(n))
	return result


func restore(raw: Variant) -> void:
	var data: Dictionary = raw if raw is Dictionary and raw.get("version") == 1 else {}
	clues = _ids(data.get("clues"), 10)
	seeds = _ids(data.get("tet"), 12)
	var n: Variant = data.get("stage")
	stage = int(n) if leads_home() and (n is float or n is int) and n >= 11 and n <= 15 and n == int(n) else 0
	topics = _ids(data.get("topics"), 4) if stage >= 11 else _ids(null, 4)
	objects = _ids(data.get("objects"), 5) if stage >= 11 else _ids(null, 5)
	invited = stage == 14 and is_same(data.get("invited"), true)
	var answer: Variant = data.get("reply")
	reply = int(answer) if stage == 15 and (answer is float or answer is int) and answer >= 0 and answer <= 2 and answer == int(answer) else -1
	played = reply >= 0 and is_same(data.get("played"), true)


func for_tet(closing: bool) -> Dictionary:
	var summary := capture()
	summary["festival_done"] = closing
	summary["knows_identity"] = stage >= 12
	summary["tuan_knows"] = stage >= 13
	return summary
