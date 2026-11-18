extends Node

@onready var interaction_prompt: Label = \
	get_node("../ScreenUI/InteractionPrompt")

var nearby_npcs: Array[Area2D] = []
var dialogue_open: bool = false


func _ready() -> void:
	interaction_prompt.hide()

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


func register_npc(npc: Area2D) -> void:
	if not nearby_npcs.has(npc):
		nearby_npcs.append(npc)

	_refresh_prompt()


func unregister_npc(npc: Area2D) -> void:
	nearby_npcs.erase(npc)
	_refresh_prompt()


func _refresh_prompt() -> void:
	for index in range(nearby_npcs.size() - 1, -1, -1):
		if not is_instance_valid(nearby_npcs[index]):
			nearby_npcs.remove_at(index)

	interaction_prompt.visible = not dialogue_open and not nearby_npcs.is_empty()


func _on_dialogue_started() -> void:
	dialogue_open = true
	interaction_prompt.hide()


func _on_dialogue_closed() -> void:
	dialogue_open = false
	_refresh_prompt()
