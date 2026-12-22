extends Area2D

const VENDOR_FRAMES: Dictionary = {
	"NPC_CoMai": preload("res://assets/characters/residents/co_mai_frames.tres"),
	"NPC_ChuBay": preload("res://assets/characters/residents/chu_bay_frames.tres"),
	"NPC_CoHanh": preload("res://assets/characters/residents/co_hanh_frames.tres"),
}

var display_name: String = ""
var dialogue_lines: Array[String] = []
var player_nearby: bool = false
var can_interact: bool = true

@onready var dialogue_manager: Node = get_node_or_null("../UI")
@onready var interaction_manager: Node = \
	get_node_or_null("../UI/InteractionManager")
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func configure_from_area_data(npc_data: Dictionary) -> bool:
	var name_variant: Variant = npc_data.get("display_name")
	var lines_variant: Variant = npc_data.get("dialogue_lines")
	if typeof(name_variant) != TYPE_STRING or str(name_variant).is_empty():
		push_error("Market vendor is missing its display_name.")
		return false
	if not lines_variant is Array:
		push_error("Market vendor dialogue_lines must be an array.")
		return false
	var raw_lines: Array = lines_variant
	if raw_lines.is_empty():
		push_error("Market vendor requires at least one dialogue line.")
		return false

	var configured_lines: Array[String] = []
	for line_variant in raw_lines:
		if typeof(line_variant) != TYPE_STRING:
			push_error("Market vendor dialogue lines must be strings.")
			return false
		configured_lines.append(str(line_variant))

	display_name = str(name_variant)
	dialogue_lines = configured_lines
	if VENDOR_FRAMES.has(npc_data.get("id")):
		_sprite.sprite_frames = VENDOR_FRAMES[npc_data["id"]]
		_sprite.play(&"idle_down")
	_sprite.set("speaker_name", display_name)
	return true


func _process(_delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		can_interact = true
	if not player_nearby or dialogue_manager == null:
		return
	if bool(dialogue_manager.get("dialogue_active")):
		return
	if _gameplay_input_locked():
		return
	if Input.is_action_just_pressed("interact") and can_interact and interaction_manager.can_interact_with(self):
		can_interact = false
		dialogue_manager.call(
			"start_dialogue",
			display_name,
			dialogue_lines
		)


func get_interaction_prompt() -> String:
	return "Nói chuyện với " + display_name


func _gameplay_input_locked() -> bool:
	return (
		interaction_manager != null
		and bool(interaction_manager.call("is_gameplay_input_locked"))
	)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	player_nearby = true
	if interaction_manager != null:
		interaction_manager.call("register_npc", self)


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	player_nearby = false
	if interaction_manager != null:
		interaction_manager.call("unregister_npc", self)
