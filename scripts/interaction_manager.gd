extends Node

signal gameplay_input_lock_changed(locked: bool)
signal input_device_changed(gamepad: bool)

const MAP_DATA = preload("res://scripts/world_map_data.gd")
const FACING_WEIGHT := 12.0
const QUEST_WEIGHT := 14.0

@onready var interaction_prompt: PanelContainer = \
	get_node("../ScreenUI/InteractionPrompt")
@onready var prompt_text: Label = \
	get_node_or_null("../ScreenUI/InteractionPrompt/PromptContents/PromptText") as Label
@onready var key_label: Label = $"../ScreenUI/InteractionPrompt/PromptContents/Keycap/KeyLabel"

var nearby_npcs: Array[Area2D] = []
var dialogue_open: bool = false
var gameplay_input_locked: bool = false
var using_gamepad: bool = false
var prompt_rest_position: Vector2
var prompt_tween: Tween
var _player: CharacterBody2D
var _shown_target: Area2D
var notices: Label
var guidance: Node
var _pad_icon := Control.new()


func _ready() -> void:
	_pad_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_label.add_child(_pad_icon)
	_pad_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not _pad_icon.draw.is_connected(_draw_accept):
		_pad_icon.draw.connect(_draw_accept)
	if not PadControls.labels_changed.is_connected(_refresh_device):
		PadControls.labels_changed.connect(_refresh_device)
	_refresh_device()
	interaction_prompt.hide()
	set_physics_process(false)
	prompt_rest_position = interaction_prompt.position
	interaction_prompt.resized.connect(_center_prompt)

	var dialogue_manager: Node = get_parent()
	if not dialogue_manager.is_connected(
		"dialogue_started",
		_on_dialogue_started
	):
		dialogue_manager.connect(
			"dialogue_started",
			_on_dialogue_started
		)

	if not dialogue_manager.is_connected(
		"dialogue_closed",
		_on_dialogue_closed
	):
		dialogue_manager.connect(
			"dialogue_closed",
			_on_dialogue_closed
		)


func configure_player(player: CharacterBody2D) -> void:
	_player = player
	refresh_prompt()


func configure_markers(activities: Node) -> void:
	var markers := preload("res://scripts/ui/interaction_marker.gd").new()
	markers.name = "InteractionMarkers"
	add_child(markers)
	markers.configure(self, _player, interaction_prompt.get_parent(), activities)


func _input(event: InputEvent) -> void:
	PadControls.observe(event)


func _refresh_device() -> void:
	_set_input_device(PadControls.active, true)


func _set_input_device(gamepad: bool, force := false) -> void:
	if using_gamepad == gamepad and not force:
		return
	using_gamepad = gamepad
	key_label.text = PadControls.label(0) if gamepad else "E"
	key_label.self_modulate.a = 0.0 if gamepad else 1.0
	_pad_icon.visible = gamepad
	_pad_icon.queue_redraw()
	input_device_changed.emit(gamepad)


func _draw_accept() -> void:
	preload("res://scripts/ui/pad_art.gd").badge(_pad_icon,(_pad_icon.size/2).round(),0)


func _physics_process(_delta: float) -> void:
	_refresh_target()


func register_npc(npc: Area2D) -> void:
	if not nearby_npcs.has(npc):
		nearby_npcs.append(npc)

	refresh_prompt()


func unregister_npc(npc: Area2D) -> void:
	_set_npc_hint(npc, false)
	nearby_npcs.erase(npc)
	refresh_prompt()


func clear_registered_npcs() -> void:
	for npc: Area2D in nearby_npcs:
		_set_npc_hint(npc, false)
	nearby_npcs.clear()
	refresh_prompt()


func set_gameplay_input_locked(is_locked: bool) -> void:
	if gameplay_input_locked == is_locked:
		return

	gameplay_input_locked = is_locked
	refresh_prompt()
	gameplay_input_lock_changed.emit(is_locked)


func is_gameplay_input_locked() -> bool:
	return gameplay_input_locked


func get_prompt_target() -> Area2D:
	var chosen: Area2D
	var best: float = INF
	var origin: Vector2 = _player.global_position + Vector2(0, 5) if is_instance_valid(_player) else Vector2.ZERO
	var facing: Vector2 = MAP_DATA.facing_direction(_player.last_facing) if is_instance_valid(_player) else Vector2.ZERO
	for index in range(nearby_npcs.size() - 1, -1, -1):
		var candidate: Area2D = nearby_npcs[index]
		if not is_instance_valid(candidate) or not candidate.is_visible_in_tree():
			continue
		if candidate.has_method("is_interaction_available") and not candidate.call("is_interaction_available"):
			continue
		var door: bool = candidate.is_in_group("interior_door")
		if not is_instance_valid(_player):
			if door:
				return candidate
			if chosen == null:
				chosen = candidate
			continue
		var anchor: Vector2 = _anchor(candidate)
		var offset: Vector2 = anchor - origin
		var score: float = offset.length() - facing.dot(offset.normalized()) * FACING_WEIGHT
		if candidate.is_in_group("street_toy"):
			score += 1000.0
		elif door:
			score -= 1000.0
		elif candidate.is_in_group("paid_delivery"):
			# Keep a waiting order reachable even beside a job board or shop counter.
			score -= 100.0
		elif candidate.has_method("is_quest_interaction") and candidate.call("is_quest_interaction"):
			score -= QUEST_WEIGHT
		if score < best and _has_clear_path(candidate, origin, anchor):
			best = score
			chosen = candidate
	return chosen


func can_interact_with(target: Area2D) -> bool:
	return target != null and not gameplay_input_locked and not dialogue_open and get_prompt_target() == target


func _anchor(candidate: Area2D) -> Vector2:
	for child: Node in candidate.get_children():
		if child is CollisionShape2D and not child.disabled:
			return child.global_position
	return candidate.global_position


func _has_clear_path(candidate: Area2D, origin: Vector2, anchor: Vector2) -> bool:
	var distance: float = origin.distance_to(anchor)
	if distance <= 5.0:
		return true
	var exclusions: Array[RID] = [_player.get_rid()]
	for child: Node in candidate.get_children():
		if child is PhysicsBody2D:
			exclusions.append(child.get_rid())
	var ray := PhysicsRayQueryParameters2D.create(origin, anchor.move_toward(origin, 4.0), 1, exclusions)
	return _player.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func refresh_prompt() -> void:
	for index in range(nearby_npcs.size() - 1, -1, -1):
		if not is_instance_valid(nearby_npcs[index]):
			nearby_npcs.remove_at(index)

	var ready: bool = not gameplay_input_locked and not dialogue_open
	set_physics_process(ready and is_instance_valid(_player) and not nearby_npcs.is_empty())
	_refresh_target()


func _refresh_target() -> void:
	var target: Area2D
	if not gameplay_input_locked and not dialogue_open:
		target = get_prompt_target()
	if target != _shown_target:
		_set_npc_hint(_shown_target, false)
		_shown_target = target
		_set_npc_hint(target, true)
	if target != null:
		_show_prompt(target)
	else:
		_hide_prompt()


func _set_npc_hint(npc: Area2D, active: bool) -> void:
	if not is_instance_valid(npc):
		return
	if npc.has_method("set_interaction_hint"):
		npc.call("set_interaction_hint", active)
	var sprite: AnimatedSprite2D = npc.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null and sprite.has_method("set_interaction_hint"):
		sprite.call("set_interaction_hint", active)


func _show_prompt(target: Area2D) -> void:
	# Keep the parade and the after-party clear above the hotbar.
	var rest_y := prompt_rest_position.y + (64.0 if target.name in [&"festival", &"shared_yard"] else 0.0)
	if interaction_prompt.visible and absf(interaction_prompt.position.y - rest_y) <= 2.1:
		_update_prompt_text(target)
		return

	if prompt_tween != null and prompt_tween.is_running():
		prompt_tween.kill()

	_update_prompt_text(target)
	interaction_prompt.position.y = rest_y
	interaction_prompt.show()
	_center_prompt()
	prompt_tween = create_tween()
	prompt_tween.tween_property(
		interaction_prompt,
		"position:y",
		rest_y - 2.0,
		0.12
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	prompt_tween.tween_property(
		interaction_prompt,
		"position:y",
		rest_y,
		0.12
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _hide_prompt() -> void:
	if prompt_tween != null and prompt_tween.is_running():
		prompt_tween.kill()

	interaction_prompt.position = prompt_rest_position
	interaction_prompt.hide()


func _update_prompt_text(target: Area2D) -> void:
	if prompt_text == null:
		return

	var text: String = "Nói chuyện"
	if target.has_method("get_interaction_prompt"):
		text = str(target.call("get_interaction_prompt"))
	if prompt_text.text != text or (prompt_text.clip_text and prompt_text.custom_minimum_size.x == 0.0):
		prompt_text.text = text
		if prompt_text.clip_text:
			var font: Font = prompt_text.get_theme_font("font")
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				prompt_text.get_theme_font_size("font_size")).x
			prompt_text.custom_minimum_size.x = minf(ceilf(width), 280.0)
		interaction_prompt.reset_size()
		_center_prompt()


func _center_prompt() -> void:
	var screen: Control = interaction_prompt.get_parent() as Control
	interaction_prompt.position.x = roundf((screen.size.x - interaction_prompt.size.x) * 0.5)


func _on_dialogue_started() -> void:
	dialogue_open = true
	refresh_prompt()


func _on_dialogue_closed() -> void:
	dialogue_open = false
	refresh_prompt()
