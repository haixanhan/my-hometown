extends Node2D
## A single overlay for currently available NPC quest offers.
const ART = preload("res://scripts/ui/marker_art.gd")
const NEAR := 80.0

var _manager: Node
var _player: CharacterBody2D
var _hud: Control
var _activities: Node
var _icons: Array[Texture2D] = [ART.make(false), ART.make(true)]
var _padding: Dictionary[Texture2D, int] = {}
var _offers: Dictionary = {}
var _legacy := ""
var _time := 0.0
var _mode: int


func configure(manager: Node, player: CharacterBody2D, hud: Control, activities: Node) -> void:
	_manager = manager
	_player = player
	_hud = hud
	_activities = activities
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not AudioManager.marker_mode_changed.is_connected(_set_mode):
		AudioManager.marker_mode_changed.connect(_set_mode)
	_set_mode(AudioManager.marker_mode())
	var clock: Node = player.get_parent().world_clock
	for change: Signal in [QuestManager.story.changed, QuestManager.slice.changed,
			QuestManager.quest_updated, InventoryManager.inventory_changed, clock.minute_changed]:
		if not change.is_connected(_refresh):
			change.connect(_refresh, CONNECT_DEFERRED)
	_refresh()


func _set_mode(mode: int) -> void:
	_mode = mode
	visible = false
	_update_bubble()
	set_process(mode != AudioManager.MarkerMode.OFF)


func _refresh(_event: Variant = null, _status: int = 0) -> void:
	_offers = _activities.available_npc_offers()
	_legacy = QuestManager.story.current().get("legacy", "")


func _process(delta: float) -> void:
	_time += delta
	visible = not _manager.gameplay_input_locked and not _manager.dialogue_open
	_update_bubble()
	if visible:
		queue_redraw()


func _update_bubble() -> void:
	var npc: Area2D = _manager._shown_target
	if not is_instance_valid(npc) or not npc.is_in_group("area_npc"):
		return
	var bubble := npc.get_node_or_null("AnimatedSprite2D/InteractionBubble") as Node2D
	if bubble != null:
		var zoom := bubble.get_global_transform_with_canvas().get_scale().y
		bubble.marker_clearance = ceili(14.0 / zoom) if visible and _offers.has(String(npc.name)) else 0


func _bounds(sprite: AnimatedSprite2D) -> Rect2:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var size := texture.get_size()
	var origin := sprite.offset - size * 0.5 if sprite.centered else sprite.offset
	# Trim transparent rows once per frame texture, including streamed vendors.
	if not _padding.has(texture):
		_padding[texture] = texture.get_image().get_used_rect().position.y
	var top := origin.y + _padding[texture]
	if "_umbrella" in sprite and sprite._umbrella:
		top = minf(top, -26)
	return sprite.get_global_transform_with_canvas() * Rect2(origin.x, top, size.x, origin.y + size.y - top)


func _draw() -> void:
	var screen := get_viewport_rect()
	var blocked: Array[Rect2] = []
	for passerby: Node2D in get_tree().get_nodes_in_group("marker_occluder"):
		if passerby.is_visible_in_tree() and passerby.modulate.a > 0.1:
			# The visitor atlas has wide transparent margins around the face.
			var face: Rect2 = passerby.get_rect() if passerby is Sprite2D else Rect2(-9,-34,18,34)
			face.position.x = face.get_center().x - 9
			face.size.x = 18
			face.size.y *= 0.65
			blocked.append(passerby.get_global_transform_with_canvas() * face)
	for control: Node in _hud.get_children():
		if control is Control and control.visible and control.size.x < screen.size.x:
			blocked.append(control.get_global_rect().grow(2))
	for child: Node in _player.get_children():
		if child is AnimatedSprite2D:
			blocked.append(_bounds(child))
	var candidates: Array[Dictionary] = []
	for npc: Area2D in get_tree().get_nodes_in_group("area_npc"):
		if not npc.is_visible_in_tree() or not npc.monitoring or not npc.can_process():
			continue
		var sprite := npc.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if sprite == null or not sprite.visible or not screen.has_point(sprite.get_global_transform_with_canvas().origin):
			continue
		var bounds := _bounds(sprite)
		blocked.append(bounds)
		var id: String = _offers.get(String(npc.name), "")
		if id.is_empty() or (npc.has_method("is_interaction_available") and not npc.is_interaction_available()):
			continue
		var near := sprite.global_position.distance_to(_player.global_position) <= NEAR
		if not near and _mode == AudioManager.MarkerMode.NEARBY:
			continue
		var main := id == _legacy
		var tracked := id == QuestManager.slice.tracked or (main and QuestManager.story.tracked and QuestManager.slice.tracked.is_empty())
		var top := Vector2(bounds.get_center().x, bounds.position.y)
		candidates.append({"top": top, "main": main, "near": near, "tracked": tracked,
			"rank": int(main) * 4 + int(tracked) * 2 + int(near),
			"phase": float(npc.get_instance_id() % 97) * TAU / 97.0})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank > b.rank)
	for item: Dictionary in candidates:
		var icon := _icons[int(item.main)]
		var size := icon.get_size()
		var pos: Vector2 = item.top - Vector2(size.x * 0.5, size.y + 2)
		var safe := Rect2(pos.round(), size).grow(1)
		if not screen.encloses(safe) or blocked.any(func(r: Rect2) -> bool: return r.intersects(safe)):
			continue
		blocked.append(safe)
		pos = pos.round() + Vector2.DOWN * roundf(sin(_time * TAU / 1.75 + item.phase))
		if item.tracked:
			for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_texture(icon, pos + offset, Color(1, 0.9, 0.35, 0.32))
		draw_texture(icon, pos, Color(1.18, 1.12, 1.12) if item.near else Color.WHITE)
