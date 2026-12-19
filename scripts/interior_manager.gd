extends Node

signal room_changed(id: String, room: Node2D)

const MAP_BUILDER = preload("res://scripts/area_map_builder.gd")
const ROOM = preload("res://scripts/interior_room.gd")
const CATALOG_PATH := "res://data/interiors/index.json"
const INDOOR_ZOOM := Vector2(2.0, 2.0)
const FADE_SECONDS: float = 0.16

class Door extends Area2D:
	var prompt: String
	var interior_id: String
	var status_label: Label

	func get_interaction_prompt() -> String:
		return prompt

var _catalog: Dictionary
var _outdoor_doors: Array[Door] = []
var _exit_door: Door
var _room: ROOM
var _fade: ColorRect
var _area: Node
var _interaction: Node
var _player: CharacterBody2D
var _cat: CharacterBody2D
var _camera: Camera2D
var _mount: Vector2
var _outdoor_zoom: Vector2
var _outdoor_position: Vector2
var _outdoor_facing: String
var _cat_outdoor_position: Vector2
var _transitioning: bool = false


func configure(area: Node, player: CharacterBody2D, cat: CharacterBody2D, camera: Camera2D, interaction: Node) -> void:
	_area = area
	_player = player
	_cat = cat
	_camera = camera
	_interaction = interaction
	_outdoor_zoom = camera.zoom
	var outdoor: Rect2 = _area.outdoor_bounds()
	_mount = Vector2(outdoor.end.x + 2048.0, outdoor.position.y)
	var records: Dictionary = MAP_BUILDER.load_area_data(CATALOG_PATH)
	for id: String in records:
		if not _is_door_record(records[id]):
			push_warning("Invalid interior entrance record: " + id)
			continue
		var data: Dictionary = records[id]
		var region: String = data["region"]
		if not _area.has_region(region) or not ResourceLoader.exists(data["scene"], "PackedScene"):
			push_warning("Interior entrance unavailable: " + id)
			continue
		var local := Vector2(data["door"][0], data["door"][1])
		var position: Vector2 = _area.region_origin(region) + local
		if _area.region_at_world_position(position) != region:
			push_warning("Interior door is outside its Region: " + id)
			continue
		_catalog[id] = data
		var door: Door = _add_door(id, data["prompt"], position, 19.0)
		_outdoor_doors.append(door)
		_mark_entrance(door, data.get("sign", ""))
	_fade = ColorRect.new()
	_fade.name = "InteriorFade"
	_fade.color = Color("#0a121300")
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	_interaction.get_parent().add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.hide()


func _is_door_record(value: Variant) -> bool:
	if (
		not value is Dictionary or not value.get("region") is String or not value.get("scene") is String
		or not value.get("prompt") is String or not value.get("sign", "") is String or not value.get("keeper", "") is String
	):
		return false
	var point: Variant = value.get("door")
	return (
		point is Array and point.size() == 2
		and (point[0] is int or point[0] is float) and (point[1] is int or point[1] is float)
		and Vector2(point[0], point[1]).is_finite()
	)


func is_inside() -> bool:
	return _room != null


func is_transitioning() -> bool:
	return _transitioning


func contains_position(position: Vector2) -> bool:
	return is_inside() and _room.floor_area.has_point(_room.to_local(position))


func outdoor_return_position() -> Vector2:
	return _outdoor_position


func map_landmarks() -> Dictionary:
	var places: Dictionary = {}
	for door: Door in _outdoor_doors:
		var data: Dictionary = _catalog[door.interior_id]
		places[door.interior_id] = {
			"name": data.get("map_name", data.get("sign", data["prompt"])),
			"region": data["region"], "position": door.global_position,
		}
	return places


func set_door_status(id: String, value: String) -> void:
	for door: Door in _outdoor_doors:
		if door.interior_id != id:
			continue
		if door.status_label == null:
			var label := Label.new()
			label.position = Vector2(-56, -23)
			label.size.x = 112.0
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 9)
			label.add_theme_color_override("font_outline_color", Color("#24212c"))
			label.add_theme_constant_override("outline_size", 3)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.z_index = 2
			door.add_child(label)
			door.status_label = label
		door.status_label.text = value
		return


func capture_location() -> Dictionary:
	if not is_inside():
		return {}
	var data: Dictionary = {
		"id": _exit_door.interior_id,
		"player_local": _room.to_local(_player.global_position),
		"outdoor_position": _outdoor_position,
		"outdoor_facing": _outdoor_facing,
		"cat_outdoor_position": _cat_outdoor_position,
	}
	if bool(_cat.get("is_following")):
		data["cat_local"] = _room.to_local(_cat.global_position)
	return data


func restore_location(data: Dictionary) -> bool:
	_remember_outdoor(data["outdoor_return_facing"])
	var cat_local: Vector2 = Vector2.INF
	if data["cat"].has("interior_position"):
		cat_local = _point(data["cat"]["interior_position"])
	return _mount_room(data["interior_id"], _point(data["interior_position"]), cat_local, data["player_facing"])


func _unhandled_input(event: InputEvent) -> void:
	if (
		not event.is_action_pressed("interact") or _transitioning
		or _interaction.is_gameplay_input_locked() or bool(_interaction.get("dialogue_open"))
	):
		return
	var door := _interaction.get_prompt_target() as Door
	if door != null and door.overlaps_body(_player):
		get_viewport().set_input_as_handled()
		_transition("" if is_inside() else door.interior_id)


func _transition(destination: String) -> void:
	_transitioning = true
	_interaction.set_gameplay_input_locked(true)
	_player.velocity = Vector2.ZERO
	_fade.show()
	await _fade_to(1.0)
	var changed: bool
	if destination.is_empty():
		changed = await _leave_room()
	else:
		_remember_outdoor(str(_player.get("last_facing")))
		changed = _mount_room(destination, Vector2.INF, Vector2.INF, "up")
	if changed:
		# Flush the new collision and overlap state while movement is still locked.
		await get_tree().physics_frame
		await get_tree().physics_frame
	await _fade_to(0.0)
	_fade.hide()
	_transitioning = false
	_interaction.set_gameplay_input_locked(false)
	if changed:
		SaveManager.save_game()


func _remember_outdoor(facing: String) -> void:
	_outdoor_position = _player.global_position
	_outdoor_facing = facing
	_cat_outdoor_position = _cat.global_position


func _mount_room(id: String, player_local: Vector2, cat_local: Vector2, facing: String) -> bool:
	if not _catalog.has(id):
		return false
	var data: Dictionary = _catalog[id]
	var scene := ResourceLoader.load(data["scene"], "PackedScene") as PackedScene
	if scene == null:
		return false
	var node: Node = scene.instantiate()
	var room := node as ROOM
	if room == null:
		if node != null:
			node.free()
		return false
	room.position = _mount
	_player.get_parent().add_child(room)
	if (
		not room.is_walkable(_player, room.entrance.position)
		or not room.is_walkable(_cat, room.companion.position)
		or (data.has("keeper") and room.keeper == null)
	):
		push_warning("Invalid interior spawn layout: " + id)
		room.queue_free()
		return false
	_room = room
	_exit_door = _add_door(id, "Ra ngoài", room.exit.global_position, 17.0)
	if not room.is_walkable(_player, player_local):
		player_local = room.entrance.position
	_player.global_position = room.to_global(player_local)
	_player.set_facing(facing)
	var following: bool = bool(_cat.get("is_following"))
	if following:
		if not room.is_walkable(_cat, cat_local):
			cat_local = room.companion.position
		_cat.global_position = room.to_global(cat_local)
	_cat.call("set_area_active", following)
	_camera.zoom = INDOOR_ZOOM
	_area.set_camera_bounds(room.camera_bounds())
	var keeper_position: Vector2 = room.keeper.global_position if room.keeper != null else Vector2.ZERO
	_area.set_indoor_presentation(true, data.get("keeper", ""), keeper_position)
	room_changed.emit(id, room)
	print("Interior ready: ", id)
	return true


func _leave_room() -> bool:
	var region: String = _area.region_at_world_position(_outdoor_position)
	var position: Vector2 = _area.nearest_walkable_position(_player, _outdoor_position, region)
	if not position.is_finite():
		push_warning("Could not resolve the outdoor return position.")
		return false
	_camera.zoom = _outdoor_zoom
	if not await _area.preload_outdoor_view(position):
		_camera.zoom = INDOOR_ZOOM
		push_warning("Could not load terrain at the interior exit.")
		return false
	if bool(_cat.get("is_following")):
		var cat_position: Vector2 = _area.nearest_walkable_position(_cat, position + Vector2(28.0, 0.0), region)
		_cat.global_position = cat_position if cat_position.is_finite() else _cat_outdoor_position
	_player.global_position = position
	_player.set_facing(_outdoor_facing)
	_interaction.unregister_npc(_exit_door)
	_exit_door.queue_free()
	_exit_door = null
	_room.queue_free()
	_room = null
	_area.set_camera_bounds(_area.outdoor_bounds())
	_area.set_indoor_presentation(false)
	room_changed.emit("", null)
	print("Returned outdoors: ", region)
	return true


func _add_door(id: String, prompt: String, position: Vector2, radius: float) -> Door:
	var door := Door.new()
	door.interior_id = id
	door.prompt = prompt
	door.position = _player.get_parent().to_local(position)
	door.collision_layer = 0
	door.collision_mask = _player.collision_layer
	door.monitorable = false
	door.add_to_group("interior_door")
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	door.add_child(collision)
	door.body_entered.connect(_on_door_entered.bind(door))
	door.body_exited.connect(_on_door_exited.bind(door))
	_player.get_parent().add_child(door)
	return door


func _mark_entrance(door: Door, sign_text: String) -> void:
	var marker := Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-5, 7), Vector2(5, 7), Vector2(0, 2)])
	marker.color = Color("#f3cc80")
	door.add_child(marker)
	if not sign_text.is_empty():
		var sign_label := Label.new()
		sign_label.text = sign_text
		sign_label.position = Vector2(-46, -42)
		sign_label.size.x = 92.0
		sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign_label.add_theme_font_size_override("font_size", 12)
		sign_label.add_theme_constant_override("outline_size", 4)
		sign_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sign_label.z_index = 2
		door.add_child(sign_label)


func _on_door_entered(body: Node2D, door: Door) -> void:
	if body == _player:
		_interaction.register_npc(door)


func _on_door_exited(body: Node2D, door: Door) -> void:
	if body == _player:
		_interaction.unregister_npc(door)


func _fade_to(alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", alpha, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _point(data: Dictionary) -> Vector2:
	return Vector2(data["x"], data["y"])
