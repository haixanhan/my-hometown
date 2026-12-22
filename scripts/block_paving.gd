extends Node2D
## Pilot-only details over the shared outdoor pavement.
const SHEET: Texture2D = preload("res://assets/block/street.png")
const SIZE := Vector2(32, 32)


func _draw() -> void:
	_detail(Vector2(94, 517), 1)
	_detail(Vector2(69, 522), 2)
	_detail(Vector2(38, 538), 2)
	_detail(Vector2(168, 568), 0)
	_detail(Vector2(450, 217), 0)
	_detail(Vector2(187, 214), 0)
	_detail(Vector2(72, 618), 0)


func _detail(pos: Vector2, column: int) -> void:
	draw_texture_rect_region(SHEET, Rect2(pos - SIZE / 2, SIZE),
		Rect2(Vector2(column, 7) * SIZE, SIZE))
