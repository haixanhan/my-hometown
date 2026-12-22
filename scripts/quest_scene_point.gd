extends Area2D

const CAT = preload("res://assets/characters/lost_cat.png")
const CAT_COAT = preload("res://assets/characters/quest_cat_coat.gdshader")
const COATS := {
	"calico": [Color("#654e46"), Color("#f6dbb9"), 1],
	"ginger": [Color("#7e4e3f"), Color("#f5bd71"), 0],
	"gray": [Color("#3b4652"), Color("#b7bec1"), 0],
	"white": [Color("#6b6a78"), Color("#fff0d8"), 2]
}
const DARK := Color("#3a4940")
const GOLD := Color("#ebc889")
const WOOD := Color("#996951")

var id: String
var title: String
var kind: String
var actionable := false
var quest_relevant := false
var variant := false
var _player: CharacterBody2D
var _interaction: Node
var _cat: Sprite2D
var _gate: CollisionShape2D
var _phase: float = 0.0


func configure(point_id: String, entry: Array, player: CharacterBody2D, interaction: Node) -> void:
	id = point_id
	name = id
	title = entry[2]
	kind = entry[3]
	_player = player
	_interaction = interaction
	collision_layer = 0
	collision_mask = player.collision_layer
	monitorable = false
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 21.0
	collider.shape = circle
	add_child(collider)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	if kind == "cat":
		_cat = Sprite2D.new()
		_cat.texture = CAT
		_cat.region_enabled = true
		_cat.region_rect = Rect2(0, 32, 48, 32)
		_cat.position.y = -10
		var coat: Array = COATS[id]
		var material := ShaderMaterial.new()
		material.shader = CAT_COAT
		material.set_shader_parameter("coat_dark", coat[0])
		material.set_shader_parameter("coat_light", coat[1])
		material.set_shader_parameter("pattern", coat[2])
		_cat.material = material
		add_child(_cat)
	if kind == "gate":
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		_gate = CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(34, 6)
		_gate.shape = shape
		_gate.position.y = 4
		body.add_child(_gate)
		add_child(body)
	set_process(false)


func present(shown: bool, enabled: bool, alternate: bool, animate: bool) -> void:
	visible = shown
	if actionable != enabled:
		actionable = enabled
		if enabled and overlaps_body(_player):
			_interaction.register_npc(self)
		elif not enabled:
			_interaction.unregister_npc(self)
		queue_redraw()
	if variant != alternate:
		variant = alternate
		if _gate != null:
			_gate.set_deferred("disabled", alternate)
		queue_redraw()
	set_process(shown and animate and (kind == "cat" or (kind == "festival" and variant)))


func get_interaction_prompt() -> String:
	return title


func is_quest_interaction() -> bool:
	return actionable and quest_relevant


func _on_enter(body: Node2D) -> void:
	if body == _player and actionable:
		_interaction.register_npc(self)


func _on_exit(body: Node2D) -> void:
	if body == _player and actionable:
		_interaction.unregister_npc(self)


func _process(delta: float) -> void:
	if _player.global_position.distance_squared_to(global_position) > 178000.0:
		return
	_phase = fposmod(_phase + delta, 12.0)
	if _cat != null:
		var blink: int = int(_phase * 3.0) % 4
		_cat.region_rect.position.x = blink * 48
		_cat.flip_h = id == "calico" or id == "white"
	else:
		queue_redraw()


func _draw() -> void:
	match kind:
		"cat":
			draw_rect(Rect2(-11, -2, 23, 3), Color("#242e3b45"))
		"chair":
			_draw_chair()
		"gate":
			_draw_gate()
		"produce", "stall", "awning", "festival", "desk":
			_draw_counter()
		"wallet":
			draw_rect(Rect2(-6, -4, 12, 7), DARK)
			draw_rect(Rect2(-5, -3, 10, 5), WOOD)
			draw_rect(Rect2(1, -2, 3, 2), GOLD)
		"clue":
			draw_rect(Rect2(-7, -12, 14, 10), DARK)
			draw_rect(Rect2(-6, -11, 12, 8), GOLD)
			draw_line(Vector2(-4, -5), Vector2(4, -9), WOOD, 2.0)
		"door", "visit":
			draw_rect(Rect2(-1, -11, 2, 12), DARK)
			draw_rect(Rect2(-8, -17, 16, 9), DARK)
			draw_rect(Rect2(-7, -16, 14, 7), GOLD)
			draw_rect(Rect2(-5, -14, 9, 2), WOOD)
	_draw_action_marker()


func _draw_action_marker() -> void:
	if actionable:
		var y: float = -49 if kind in ["stall", "awning", "festival"] else -36
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 4), Vector2(4, y), Vector2(0, y + 4), Vector2(-4, y)]), DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 3), Vector2(3, y), Vector2(0, y + 3), Vector2(-3, y)]), GOLD)


func _draw_chair() -> void:
	var paint := Color("#bc605b") if id in ["chair_a", "chair_c"] else Color("#588f84")
	for x: int in [-5, 3]:
		draw_rect(Rect2(x, -8, 2, 11), DARK)
	draw_rect(Rect2(-6, -13, 12, 5), paint)
	draw_rect(Rect2(-7, -6, 14, 4), paint.darkened(0.2))
	draw_rect(Rect2(-6, -6, 12, 1), paint.lightened(0.28))


func _draw_gate() -> void:
	for x: int in [-19, 16]:
		draw_rect(Rect2(x, -22, 4, 26), DARK)
		draw_rect(Rect2(x, -23, 4, 2), GOLD)
	if variant:
		for x: int in [-16, 13]:
			draw_rect(Rect2(x, -34, 3, 26), WOOD)
		draw_rect(Rect2(-12, -29, 24, 7), Color("#92ac80"))
		draw_rect(Rect2(-10, -27, 19, 2), DARK)
		draw_rect(Rect2(-2, -7, 4, 18), Color("#cabe95"))
		return
	draw_rect(Rect2(-16, -20, 32, 19), WOOD)
	for x: int in range(-14, 16, 5):
		draw_rect(Rect2(x, -19, 1, 17), Color("#684d40"))
	draw_rect(Rect2(-16, -13, 32, 3), DARK)
	draw_rect(Rect2(-2, -13, 5, 6), GOLD)


func _draw_counter() -> void:
	var roof: bool = kind in ["stall", "awning", "festival"]
	var width: int = 46 if roof else 26
	var left: int = -width / 2
	var canvas := Color("#ba6557") if kind in ["awning", "festival"] else Color("#648d75")
	draw_rect(Rect2(left - 2, -1, width + 5, 5), Color("#27333b58"))
	for x: int in [left + 3, -left - 4]:
		draw_rect(Rect2(x, -12, 3, 14), WOOD.darkened(0.24))
		if roof:
			draw_rect(Rect2(x, -28, 3, 17), WOOD)
	draw_rect(Rect2(left, -15, width, 6), WOOD)
	draw_rect(Rect2(left + 1, -15, width - 2, 2), GOLD)
	if kind == "produce" or (kind == "festival" and variant):
		for index: int in range(3):
			var tint: Color = [Color("#8ba46d"), Color("#c47954"), Color("#6f947b")][index]
			draw_rect(Rect2(left + 4 + index * 7, -19, 6, 4), tint)
			draw_rect(Rect2(left + 5 + index * 7, -19, 3, 1), tint.lightened(0.3))
	if kind == "awning" and variant:
		for index: int in range(4):
			draw_rect(Rect2(6 + index * 3, -8 + index, 10, 2), Color("#bc605b"))
	if roof:
		draw_rect(Rect2(left - 1, -34, width + 2, 8), DARK)
		for offset: int in range(0, width, 6):
			var striped: bool = kind != "festival" or variant
			var tint: Color = GOLD if striped and offset % 12 == 0 else (canvas if striped else Color("#8d826c"))
			draw_rect(Rect2(left + offset, -33, mini(6, width - offset), 6), tint)
	if kind == "festival" and variant:
		draw_polyline(PackedVector2Array([Vector2(-27, -39), Vector2(0, -35), Vector2(27, -39)]), GOLD, 1.0)
		for x: int in [-21, -10, 0, 10, 21]:
			var y: int = -37 - absi(x) / 8 + roundi(sin(_phase * 2.5 + x * 0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2, y), Vector2(x + 3, y), Vector2(x, y + 5)]), Color("#f1a55a") if x % 2 == 0 else Color("#f2d188"))
