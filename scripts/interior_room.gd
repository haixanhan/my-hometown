extends Node2D

@export var floor_area: Rect2
@export var furniture: Array[Rect2] = []

@onready var backdrop: Sprite2D = $Backdrop
@onready var entrance: Marker2D = $Entrance
@onready var companion: Marker2D = $Companion
@onready var exit: Marker2D = $Exit
@onready var keeper: Marker2D = get_node_or_null("Keeper")


func _ready() -> void:
	var walls: Array[Rect2] = [
		Rect2(floor_area.position - Vector2(16, 16), Vector2(floor_area.size.x + 32, 16)),
		Rect2(Vector2(floor_area.position.x - 16, floor_area.position.y), Vector2(16, floor_area.size.y)),
		Rect2(Vector2(floor_area.end.x, floor_area.position.y), Vector2(16, floor_area.size.y)),
		Rect2(Vector2(floor_area.position.x - 16, floor_area.end.y), Vector2(floor_area.size.x + 32, 16)),
	]
	var solid := StaticBody2D.new()
	add_child(solid)
	for rect: Rect2 in walls + furniture:
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collision.shape = shape
		collision.position = rect.get_center()
		solid.add_child(collision)


func camera_bounds() -> Rect2:
	return Rect2(global_position, backdrop.texture.get_size())


func is_walkable(actor: Node2D, local_position: Vector2) -> bool:
	if not local_position.is_finite():
		return false
	var collision: CollisionShape2D = actor.get_node("CollisionShape2D")
	var shape := collision.shape as RectangleShape2D
	var footprint := Rect2(local_position + collision.position - shape.size / 2.0, shape.size)
	if not floor_area.encloses(footprint):
		return false
	for obstacle: Rect2 in furniture:
		if obstacle.intersects(footprint):
			return false
	return true
