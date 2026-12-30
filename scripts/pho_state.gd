extends RefCounted

const DB = preload("res://scripts/item_database.gd")
const INGREDIENTS := ["pho_spices", "pho_ginger", "pho_onion", "pho_cilantro"]
const FLAGS := ["welcome", "started", "reward", "festival", "photo", "ending", "rain", "cat", "last"]
var flags: Dictionary = {}
var basket: Array[String] = []
var cooking := 0
var bowls := 0
var favorite := "pho_chin"
var meeting_day := 0
var scene_day := 0
var scenes := 0


func done() -> bool:
	return cooking == 3


func needed(id: String) -> bool:
	return flags.has("started") and id in INGREDIENTS and not basket.has(id)


func served(id: String) -> void:
	if not DB.bowl_base(id).is_empty():
		bowls += 1
		favorite = id


func capture() -> Dictionary:
	return {"flags": flags.keys(), "basket": basket.duplicate(), "cooking": cooking,
		"bowls": bowls, "favorite": favorite, "meeting_day": meeting_day,
		"scene_day": scene_day, "scenes": scenes}


func restore(data: Dictionary) -> void:
	for key: String in data.flags:
		flags[key] = true
	basket.assign(data.basket)
	cooking = int(data.cooking)
	bowls = int(data.bowls)
	favorite = data.favorite
	meeting_day = int(data.meeting_day)
	scene_day = int(data.get("scene_day", 0))
	scenes = int(data.get("scenes", 0))


static func valid(data: Variant, day: int) -> bool:
	if not data is Dictionary or not data.get("flags") is Array or not data.get("basket") is Array:
		return false
	for key: String in ["flags", "basket"]:
		var allowed: Array = FLAGS if key == "flags" else INGREDIENTS
		for id: Variant in data[key]:
			if not id is String or id not in allowed or data[key].count(id) != 1:
				return false
	for key: String in ["cooking", "bowls", "meeting_day", "scene_day", "scenes"]:
		var n: Variant = data.get(key, 0 if key in ["scene_day","scenes"] else null)
		if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(n) or n < 0 or n > 1000000000 or int(n) != n:
			return false
	if data.get("scene_day", 0) > day or data.get("scenes", 0) > 127:
		return false
	if data.meeting_day > day or data.cooking > 3 or not data.get("favorite") is String or DB.bowl_base(data.favorite).is_empty():
		return false
	if not data.basket.is_empty() and "started" not in data.flags:
		return false
	if data.cooking > 0 and data.basket.size() != INGREDIENTS.size():
		return false
	return data.cooking == 3 or ("festival" not in data.flags and "reward" not in data.flags)


static func valid_order(order: Dictionary) -> bool:
	var item: Variant = order.get("item")
	if not item is String or not order.get("gift", false) is bool:
		return false
	if not order.has("shop"):
		return item in ["tra_da", "nuoc_mia", "banh_bao"]
	var paid: Variant = order.get("paid")
	if typeof(paid) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(paid) or paid <= 0 or paid > 1000000 or int(paid) != paid:
		return false
	if order.shop == "hoa":
		return item in ["tra_da", "nuoc_mia", "banh_bao"]
	return order.shop == "nam" and (item in ["quay", "tra_da"] or not DB.bowl_base(item).is_empty())
