extends RefCounted

# Save only what influences future encounters, never a running performance.
var day := 0
var seen: Array[String] = []
var thoughts: Array[String] = []
var lantern := false
var boat := false
var wait := 0.0


func capture() -> Dictionary:
	if day == 0 and not boat:
		return {}
	return {"day": day, "seen": seen.duplicate(), "thoughts": thoughts.duplicate(),
		"lantern": lantern, "boat": boat, "wait": ceili(wait)}


static func valid(data: Variant, today: int) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	for key: String in ["day", "wait"]:
		var value: Variant = data.get(key)
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value) or value != floorf(value) or value < 0 or value > (today if key == "day" else 60):
			return false
	for key: String in ["seen", "thoughts"]:
		if not data.get(key) is Array or data[key].size() > (128 if key == "seen" else 3):
			return false
		for id in data[key]:
			if not id is String or id.is_empty() or id.length() > 48 or data[key].count(id) != 1:
				return false
	return data.get("lantern") is bool and data.get("boat") is bool


func restore(data: Dictionary) -> void:
	day = int(data.get("day", 0))
	seen.assign(data.get("seen", []))
	thoughts.assign(data.get("thoughts", []))
	lantern = data.get("lantern", false)
	boat = data.get("boat", false)
	wait = float(data.get("wait", 0))


func available(id: String, today: int) -> bool:
	return not (id == "lantern" and lantern) and (today != day or not seen.has(id)) and not thoughts.has(id)


func record(id: String, today: int) -> void:
	if day != today:
		day = today
		seen.clear()
	wait = 60.0
	if not id.is_empty() and not seen.has(id) and seen.size() < 128:
		seen.append(id)
	if id.begins_with("think_") and not thoughts.has(id):
		thoughts.append(id)
		if thoughts.size() > 3:
			thoughts.pop_front()
	if id == "lantern":
		lantern = true
	if id == "paper":
		boat = false
