extends Area2D

var id: String
var title: String
var outdoor: bool = true
var in_event: bool = false
var _player: CharacterBody2D
var _interaction: Node
var _lantern_phase: float = 0.0


func configure(point_id: String, label: String, player: CharacterBody2D, interaction: Node, radius := 23.0) -> void:
	id = point_id
	title = label
	_player = player
	_interaction = interaction
	collision_layer = 0
	collision_mask = player.collision_layer
	monitorable = false
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	collider.shape = circle
	add_child(collider)
	if not body_entered.is_connected(_on_enter):
		body_entered.connect(_on_enter)
	if not body_exited.is_connected(_on_exit):
		body_exited.connect(_on_exit)
	set_process(false)


func get_interaction_prompt() -> String:
	return title


func set_event_lit(value: bool) -> void:
	if value != in_event:
		in_event = value
		set_process(value and id == "lantern_night")
		queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree() and _player.global_position.distance_squared_to(global_position) < 160000.0:
		_lantern_phase += delta * 2.2
		queue_redraw()


func _on_enter(body: Node2D) -> void:
	if body == _player:
		_interaction.register_npc(self)


func _on_exit(body: Node2D) -> void:
	if body == _player:
		_interaction.unregister_npc(self)


func _draw() -> void:
	if not outdoor:
		return
	if id == "lantern_night" or id == "market_day":
		_draw_stall()
		return
	draw_rect(Rect2(-1, -11, 2, 13), Color("#635446"))
	draw_rect(Rect2(-10, -21, 20, 12), Color("#334e4a"))
	draw_rect(Rect2(-9, -20, 18, 9), Color("#d4be89"))
	draw_rect(Rect2(-7, -18, 14, 1), Color("#7f6c51"))
	draw_rect(Rect2(-7, -15, 10, 1), Color("#92845e"))


func _draw_stall() -> void:
	draw_rect(Rect2(-22, -31, 44, 8), Color("#765951"))
	draw_rect(Rect2(-21, -29, 42, 5), Color("#ad755a"))
	for x in [-18, 16]:
		draw_rect(Rect2(x, -24, 2, 23), Color("#b29163"))
	draw_rect(Rect2(-18, -12, 36, 6), Color("#52453d"))
	draw_rect(Rect2(-17, -12, 34, 2), Color("#d2ad76"))
	if not in_event:
		return
	if id == "market_day":
		for index in range(6):
			draw_rect(Rect2(-21 + index * 7, -31, 7, 8), Color("#b65f4c") if index % 2 == 0 else Color("#e4c597"))
		for x in [-12, 5]:
			draw_rect(Rect2(x, -16, 8, 4), Color("#807055"))
			draw_rect(Rect2(x + 1, -17, 6, 2), Color("#d9b585"))
		return
	draw_polyline(PackedVector2Array([Vector2(-42, -36), Vector2(-21, -30), Vector2(0, -28),
		Vector2(21, -30), Vector2(42, -36)]), Color("#e6bf7a"), 1.0)
	for x in [-42, -28, -14, 0, 14, 28, 42]:
		var y: int = -28 - roundi(absf(x) / 5.0)
		var sway: int = roundi(sin(_lantern_phase + x * 0.11) * 2.0)
		var tint := Color("#d95a54") if x % 4 == 0 else Color("#dc8b50")
		draw_line(Vector2(x, y), Vector2(x + sway, y + 4), Color("#e7bc75"))
		draw_rect(Rect2(x + sway - 2, y + 4, 5, 6), tint)
		draw_rect(Rect2(x + sway - 1, y + 5, 3, 4), Color("#ffdc83"))
		draw_rect(Rect2(x + sway, y + 10, 1, 3), Color("#f5ac70"))
