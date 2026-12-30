extends Node2D

const CATALOG_PATH := "res://data/world/exploration.json"
const BUILDER = preload("res://scripts/area_map_builder.gd")
const RULES = preload("res://scripts/life_state.gd")
const ITEMS = preload("res://scripts/item_database.gd")
const PROMPTS := {
	"sign": "Đọc biển",
	"lookout": "Quan sát",
	"rest": "Ngồi nghỉ",
	"shop": "Xem món",
}

class Site extends Area2D:
	var trail_sign := false
	var prompt: String
	var _hint := false

	func get_interaction_prompt() -> String:
		return prompt

	func set_interaction_hint(value: bool) -> void:
		if _hint != value:
			_hint = value
			queue_redraw()

	func _draw() -> void:
		if trail_sign:
			draw_rect(Rect2(-2, -13, 4, 16), Color("#654438"))
			draw_rect(Rect2(-11, -19, 22, 12), Color("#392e26"))
			draw_rect(Rect2(-10, -18, 20, 10), Color("#426960"))
			draw_rect(Rect2(-8, -16, 13, 2), Color("#ffe1a1"))
			draw_rect(Rect2(-8, -12, 16, 1), Color("#efbc70"))
		if _hint:
			draw_rect(Rect2(-2, -19, 5, 5), Color("#314440"))
			draw_rect(Rect2(-1, -18, 3, 3), Color("#e6d298"))


var _area: Node
var _interaction: Node
var _life: Node
var _player: CharacterBody2D
var _sites: Dictionary[String, Site] = {}
var _entries: Dictionary = {}


func configure(game: Node2D, life: Node) -> void:
	_area = game.area_manager
	_interaction = game.interaction_manager
	_player = game.player
	_life = life
	var catalog: Dictionary = BUILDER.load_area_data(CATALOG_PATH)
	var entries: Dictionary = parse_catalog(catalog, _area)
	if entries.is_empty():
		push_warning("Không nạp được các điểm khám phá của thị trấn.")
		return
	_entries = entries
	for id: String in _entries:
		_create_site(id, _entries[id])
		if _life.state.discovered_places.has(id):
			_publish_on_map(id)
	_area.get_node("Interiors").room_changed.connect(_on_room_changed)


static func parse_catalog(catalog: Dictionary, area: Node) -> Dictionary:
	var sites: Variant = catalog.get("sites")
	if catalog.get("version") != 1 or not sites is Array or sites.is_empty() or sites.size() > RULES.DISCOVERY_LIMIT:
		return {}
	var result: Dictionary = {}
	for entry: Variant in sites:
		if not entry is Dictionary:
			return {}
		var id: Variant = entry.get("id")
		var region: Variant = entry.get("region")
		var pair: Variant = entry.get("position")
		if not id is String or not id.is_valid_identifier() or id.length() > 64 or result.has(id):
			return {}
		if not region is String or not area.has_region(region) or not PROMPTS.has(entry.get("kind")):
			return {}
		if not pair is Array or pair.size() != 2 or not pair.all(_pixel_coordinate):
			return {}
		for key: String in ["title", "note"]:
			if not entry.get(key) is String or entry[key].strip_edges().is_empty():
				return {}
		var position: Vector2 = area.region_origin(region) + Vector2(pair[0], pair[1])
		if area.region_at_world_position(position) != region:
			return {}
		result[id] = entry
	return result


static func _pixel_coordinate(value: Variant) -> bool:
	return (value is float or value is int) and value >= 0 and value <= 100_000 and value == floorf(value)


func _create_site(id: String, entry: Dictionary) -> void:
	var site := Site.new()
	site.trail_sign = id in ["cong_hoa_su", "mai_don", "bien_sua_den"]
	site.name = id
	site.position = _area.region_origin(entry["region"]) + Vector2(entry["position"][0], entry["position"][1])
	site.prompt = "%s · %s" % [PROMPTS[entry["kind"]], entry["title"]]
	site.collision_layer = 0
	site.collision_mask = _player.collision_layer
	site.monitorable = false
	site.monitoring = not _area.is_player_indoors()
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 23.0
	collider.shape = circle
	site.add_child(collider)
	site.body_entered.connect(_on_enter.bind(site))
	site.body_exited.connect(_on_exit.bind(site))
	add_child(site)
	_sites[id] = site


func _on_enter(body: Node2D, site: Site) -> void:
	if body == _player and not _area.is_player_indoors():
		_interaction.register_npc(site)


func _on_exit(body: Node2D, site: Site) -> void:
	if body == _player:
		_interaction.unregister_npc(site)


func _on_room_changed(_id: String, room: Node2D) -> void:
	var outdoors: bool = room == null
	visible = outdoors
	for site: Site in _sites.values():
		if not outdoors:
			_interaction.unregister_npc(site)
		site.set_deferred("monitoring", outdoors)


func site_id(candidate: Area2D) -> String:
	return String(candidate.name) if candidate is Site else ""


func entry(id: String) -> Dictionary:
	return _entries.get(id, {})


func total() -> int:
	return _entries.size()


func discovered() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in _entries:
		if _life.state.discovered_places.has(id):
			ids.append(id)
	return ids


func discover(id: String) -> String:
	if _life.state.discovered_places.has(id) or not _near(id):
		return ""
	return _record_site(id)


func record_story_stop(quest_id: String) -> void:
	# Keep incidental discoveries local to the stop the player actually visited.
	if quest_id.is_empty() or _area.is_player_indoors():
		return
	for id: String in _sites:
		if _life.state.discovered_places.has(id) or _entries[id].kind not in ["sign", "lookout"]:
			continue
		if site_position(id).distance_to(_player.global_position) <= 88.0:
			_record_site(id)


func _record_site(id: String) -> String:
	if _life.state.discovered_places.size() >= RULES.DISCOVERY_LIMIT:
		return "Sổ tay đã đạt giới hạn ghi chép."
	_life.state.discovered_places[id] = true
	_publish_on_map(id)
	return "Đã ghi vào sổ K." if SaveManager.save_game() else "Đã ghi trong phiên. Chưa lưu được."


func _publish_on_map(id: String) -> void:
	var place: Dictionary = _entries[id]
	_area.add_activity_landmark("explore_" + id, place["title"], place["region"], site_position(id))


func site_position(id: String) -> Vector2:
	return _sites[id].global_position


func _near(id: String) -> bool:
	return not _area.is_player_indoors() and _sites.has(id) and _sites[id].overlaps_body(_player)


func rest_available() -> bool:
	return _life.outdoor_rest_available()


func rest(id: String) -> String:
	if not _near(id) or _entries[id]["kind"] != "rest":
		return "Hãy đến gần ghế để nghỉ."
	return _life.rest_outdoors(site_position(id))


func tea_price() -> int:
	return int(ITEMS.get_definition("tra_da")["price"])


func buy_tea(id: String) -> String:
	if not _near(id) or _entries[id]["kind"] != "shop":
		return "Hãy đến gần bàn trà."
	var result: String = QuestManager.slice.buy("tra_da", tea_price())
	return result if not result.is_empty() else "Đã thêm trà đá vào túi."
