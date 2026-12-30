extends RefCounted

const WEATHER = preload("res://scripts/street_weather.gd")
const LIFE = preload("res://scripts/life_state.gd")
const VERSION: int = 3
const LOCATION := "outdoor"
const INTERIOR := "interior"
const LEGACY_V1_REGION := "neighborhood"
const SAFE_JSON_INTEGER: float = 9007199254740991.0
const COORDINATE_LIMIT: float = 2147483647.0

enum Status { VALID, MISSING, INVALID, INCOMPATIBLE, UNREADABLE }


static func decode(bytes: PackedByteArray, world: Dictionary) -> Dictionary:
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {"status": Status.INVALID}
	var data: Dictionary = json.data
	var value: Variant = data.get("version")
	if not _is_finite_number(value) or float(value) != floorf(float(value)):
		return {"status": Status.INVALID}
	if float(value) < 1.0 or float(value) > VERSION:
		return {"status": Status.INCOMPATIBLE}
	var version: int = int(value)

	if version < VERSION:
		data["world_id"] = world.get("id", "")
		data["location_type"] = LOCATION
		data["player_facing"] = data.get("player_facing", "down")
		data["time_minutes"] = data.get("time_minutes", 420)
		data["world_changes"] = {"npcs": {}}
		data["weather"] = {}
		if version == 1 and data.get("cat") is Dictionary:
			data["area_id"] = LEGACY_V1_REGION
			data["cat"]["area_id"] = LEGACY_V1_REGION

	var world_id: Variant = data.get("world_id")
	var location: Variant = data.get("location_type")
	if (
		(_nonempty_string(world_id) and world_id != world.get("id"))
		or (_nonempty_string(location) and location not in [LOCATION, INTERIOR])
	):
		return {"status": Status.INCOMPATIBLE}
	if not is_valid(data, version < VERSION):
		return {"status": Status.INVALID}
	var regions: Dictionary = world.get("regions", {})
	if not regions.has(data["area_id"]) or not regions.has(data["cat"]["area_id"]):
		return {"status": Status.INCOMPATIBLE}
	if version < VERSION:
		data["player_position"] = _legacy_world_position(data, "player_position", world)
		data["cat"]["position"] = _legacy_world_position(data["cat"], "position", world)
		if not _valid_position(data["player_position"]) or not _valid_position(data["cat"]["position"]):
			return {"status": Status.INVALID}
		data["version"] = VERSION
	return {"status": Status.VALID, "version": version, "data": data}


static func is_valid(data: Dictionary, legacy: bool = false) -> bool:
	if (
		not _nonempty_string(data.get("world_id")) or not _nonempty_string(data.get("location_type"))
		or not _nonempty_string(data.get("area_id")) or not _valid_position(data.get("player_position"))
		or not _valid_facing(data.get("player_facing"))
		or not _valid_inventory(data.get("inventory"))
		or (data.has("inventory_layout") and not InventoryManager.valid_layout(data.inventory_layout, data.inventory))
		or not _integer_in_range(data.get("wallet_balance"), 0.0, WalletManager.MAX_BALANCE)
		or not QuestManager.can_restore_save_data(data.get("quests"))
		or not _integer_in_range(data.get("selected_hotbar_index"), 0.0, 8.0)
		or not _integer_in_range(data.get("time_minutes"), 0.0, 1439.0)
	):
		return false
	var cat: Variant = data.get("cat")
	var changes: Variant = data.get("world_changes")
	return (
		cat is Dictionary and _valid_position(cat.get("position"))
		and cat.get("is_following") is bool and _nonempty_string(cat.get("area_id"))
		and changes is Dictionary and _valid_npcs(changes.get("npcs"))
		and (legacy or WEATHER.can_restore_save_data(data.get("weather")))
		and _valid_interior(data, cat)
		and (not data.has("world_map") or _valid_world_map(data["world_map"]))
		and (not data.has("life") or LIFE.valid_save(data["life"]))
	)


static func _valid_world_map(value: Variant) -> bool:
	if (
		not value is Dictionary or not value.get("discovered_regions") is Array
		or not value.get("minimap_visible") is bool
		or (value.has("waypoint") and not _valid_position(value["waypoint"]))
	):
		return false
	for id: Variant in value["discovered_regions"]:
		if not _nonempty_string(id):
			return false
	return true


static func _valid_interior(data: Dictionary, cat: Dictionary) -> bool:
	if data["location_type"] == LOCATION:
		return true
	return (
		data["location_type"] == INTERIOR
		and _nonempty_string(data.get("interior_id"))
		and _valid_position(data.get("interior_position"))
		and _valid_facing(data.get("outdoor_return_facing"))
		and (not cat.has("interior_position") or _valid_position(cat["interior_position"]))
	)


static func _valid_facing(value: Variant) -> bool:
	return value in ["up", "down", "left", "right"]


static func _valid_inventory(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for id: Variant in value:
		if not _nonempty_string(id) or not _integer_in_range(value[id], 1.0, SAFE_JSON_INTEGER):
			return false
	return true


static func _valid_npcs(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for id: Variant in value:
		var npc: Variant = value[id]
		if not _nonempty_string(id) or not npc is Dictionary or not _valid_position(npc.get("position")):
			return false
		if npc.has("routine_progress") and not _in_range(npc["routine_progress"], 0.0, 1.0):
			return false
		var pose: Variant = npc.get("performance")
		if not pose is Dictionary:
			return false
		if pose.is_empty():
			continue
		if (
			not _nonempty_string(pose.get("animation"))
			or not _integer_in_range(pose.get("frame"), 0.0, COORDINATE_LIMIT)
			or not _in_range(pose.get("progress"), 0.0, 1.0)
			or not _in_range(pose.get("work_wait"), -COORDINATE_LIMIT, COORDINATE_LIMIT)
			or not pose.get("playing") is bool or not pose.get("speaking") is bool
			or pose.get("next_work_pose") not in ["work", "work_alt"]
		):
			return false
	return true


static func _legacy_world_position(actor: Dictionary, key: String, world: Dictionary) -> Dictionary:
	var origin: Array = world["regions"][actor["area_id"]]["origin"]
	var tile_size: float = float(world["tile_size"])
	var local: Dictionary = actor[key]
	return {"x": float(local["x"]) + origin[0] * tile_size, "y": float(local["y"]) + origin[1] * tile_size}


static func _valid_position(value: Variant) -> bool:
	return (
		value is Dictionary
		and _is_finite_number(value.get("x")) and _is_finite_number(value.get("y"))
		and Vector2(value["x"], value["y"]).is_finite()
	)


static func _nonempty_string(value: Variant) -> bool:
	return value is String and not value.is_empty()


static func _integer_in_range(value: Variant, minimum: float, maximum: float) -> bool:
	return _in_range(value, minimum, maximum) and float(value) == floorf(float(value))


static func _in_range(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is float or value is int) and float(value) >= minimum and float(value) <= maximum


static func _is_finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
