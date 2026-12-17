extends RefCounted

const MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const PATH := "res://data/world/daily_routines.json"
const MINUTES_PER_DAY: int = 1440

var _shop_hours: Array[Vector2i] = []
var _npcs: Dictionary = {}


func load_data() -> void:
	var data: Dictionary = MAP_BUILDER.load_area_data(PATH)
	var hours: Variant = data.get("shop_hours")
	if hours is Array:
		var last_end: int = 0
		for window: Variant in hours:
			if (
				not window is Array or window.size() != 2
				or not _minute(window[0]) or not _minute(window[1], MINUTES_PER_DAY)
				or int(window[0]) < last_end or int(window[1]) <= int(window[0])
			):
				_shop_hours.clear()
				break
			last_end = int(window[1])
			_shop_hours.append(Vector2i(int(window[0]), last_end))
	if _shop_hours.is_empty():
		push_warning("Invalid daily shop hours; using all-day service.")
		_shop_hours.append(Vector2i(0, MINUTES_PER_DAY))

	var records: Variant = data.get("npcs")
	if not records is Dictionary:
		return
	for id: String in records:
		if _valid_npc(records[id]):
			_npcs[id] = records[id]
		else:
			push_warning("Invalid daily routine for " + id)


func shop_is_open(minute: int) -> bool:
	for window: Vector2i in _shop_hours:
		if minute >= window.x and minute < window.y:
			return true
	return false


func shop_status(minute: int) -> String:
	if shop_is_open(minute):
		return "Mở cửa"
	if minute >= _shop_hours[0].x and minute < _shop_hours.back().y:
		return "Nghỉ giữa ca"
	return "Đã đóng cửa"


func next_opening(minute: int) -> String:
	var opening: int = _shop_hours[0].x
	for window: Vector2i in _shop_hours:
		if window.x > minute:
			opening = window.x
			break
	@warning_ignore("integer_division")
	return "%02d:%02d" % [opening / 60, opening % 60]


func route_for(id: String) -> Curve2D:
	var points: Array = _npcs.get(id, {}).get("route", [])
	if points.is_empty():
		return null
	var route := Curve2D.new()
	route.add_point(Vector2.ZERO)
	for point: Array in points:
		route.add_point(Vector2(point[0], point[1]))
	return route


func activity_at(id: String, minute: int, heavy_rain: bool) -> Vector2i:
	var routine: Dictionary = _npcs.get(id, {})
	if heavy_rain and routine.get("rain_shelter", false):
		return Vector2i(Activity.SHELTER, 0)
	var activity := Vector2i(Activity.WORK, 0)
	for period: Array in routine.get("periods", []):
		if int(period[0]) > minute:
			break
		activity = Vector2i(Activity.WORK if period[1] == "work" else Activity.REST, int(period[2]))
	return activity


enum Activity { WORK, REST, SHELTER, WALK }


func _valid_npc(value: Variant) -> bool:
	if not value is Dictionary or not value.get("rain_shelter", false) is bool:
		return false
	var periods: Variant = value.get("periods")
	var route: Variant = value.get("route", [])
	if not periods is Array or periods.is_empty() or not route is Array:
		return false
	var last_start: int = -1
	for period: Variant in periods:
		if (
			not period is Array or period.size() != 3 or not _minute(period[0])
			or int(period[0]) <= last_start or period[1] not in ["work", "rest"]
			or not _minute(period[2], 1) or (int(period[2]) == 1 and route.is_empty())
		):
			return false
		if last_start < 0 and int(period[0]) != 0:
			return false
		last_start = int(period[0])
	for point: Variant in route:
		if not point is Array or point.size() != 2 or not (_number(point[0]) and _number(point[1])):
			return false
		if not Vector2(point[0], point[1]).is_finite():
			return false
	return true


func _minute(value: Variant, limit: int = MINUTES_PER_DAY - 1) -> bool:
	return _number(value) and float(value) >= 0.0 and float(value) <= limit and floorf(float(value)) == value


func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
