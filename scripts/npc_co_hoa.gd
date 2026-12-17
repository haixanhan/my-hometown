extends Area2D

var player_nearby: bool = false
var can_interact: bool = true

@onready var dialogue_manager: Node = get_node("../UI")
@onready var interaction_manager: Node = \
	get_node("../UI/InteractionManager")
@onready var shop_window: Node = \
	get_node("../UI/ScreenUI/ShopWindow")


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		can_interact = true

	if not player_nearby or dialogue_manager.get("dialogue_active"):
		return
	if bool(interaction_manager.call("is_gameplay_input_locked")):
		return

	if Input.is_action_just_pressed("interact") and can_interact and interaction_manager.can_interact_with(self):
		can_interact = false
		shop_window.call("open_shop")


func get_interaction_prompt() -> String:
	return shop_window.get_counter_prompt()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = true
	interaction_manager.call("register_npc", self)


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_nearby = false
	interaction_manager.call("unregister_npc", self)
