extends RefCounted

const INK := Color("#15282b")
const PLAYER := Color("#fff2cf")
const QUEST := Color("#f7bc66")
const WAYPOINT := Color("#80e7d6")
const DOOR := Color("#d2dcbb")
const SITE := Color("#afd0aa")
const CROSSING := Color("#cdb893")


static func marker(canvas: CanvasItem, point: Vector2, kind: String, dim: bool = false) -> void:
	match kind:
		"bench":
			var tint := Color("#979c94") if dim else Color("#a7ed98")
			canvas.draw_rect(Rect2(point - Vector2(5, 4), Vector2(10, 8)), INK)
			canvas.draw_rect(Rect2(point - Vector2(4, 3), Vector2(8, 2)), tint)
			canvas.draw_rect(Rect2(point - Vector2(4, 0), Vector2(8, 1)), tint)
			for x in [-3, 2]:
				canvas.draw_rect(Rect2(point + Vector2(x, 1), Vector2(1, 2)), tint)
		"courier":
			canvas.draw_circle(point, 5, INK)
			canvas.draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), Color("#ff955a"))
			canvas.draw_line(point - Vector2(0, 3), point, PLAYER)
		"quest":
			canvas.draw_circle(point, 5.0, INK)
			canvas.draw_circle(point, 3.9, QUEST)
			canvas.draw_line(point + Vector2(0, -2), point + Vector2(0, 0.4), INK)
			canvas.draw_circle(point + Vector2(0, 2), 0.7, INK)
		"waypoint":
			canvas.draw_colored_polygon(_diamond(point, 6.0), INK)
			canvas.draw_colored_polygon(_diamond(point, 4.5), WAYPOINT)
			canvas.draw_rect(Rect2(point - Vector2.ONE, Vector2(2, 2)), INK)
		"door":
			canvas.draw_rect(Rect2(point - Vector2(4, 4), Vector2(8, 8)), INK)
			canvas.draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), DOOR if not dim else Color("#8d9d91"))
			canvas.draw_rect(Rect2(point + Vector2(-1, 0), Vector2(2, 3)), INK)
		"crossing":
			canvas.draw_line(point - Vector2(3, 0), point + Vector2(3, 0), INK, 4.0)
			canvas.draw_line(point - Vector2(2, 0), point + Vector2(2, 0), CROSSING, 2.0)
		_:
			canvas.draw_colored_polygon(_diamond(point, 4.0), INK)
			canvas.draw_colored_polygon(_diamond(point, 2.7), SITE if not dim else Color("#7c9183"))


static func bearing(canvas: CanvasItem, point: Vector2, direction: Vector2, tint: Color, size: float) -> void:
	var side: Vector2 = direction.orthogonal()
	var arrow := PackedVector2Array([
		point + direction * size,
		point - direction * size * 0.66 + side * size * 0.66,
		point - direction * size * 0.33,
		point - direction * size * 0.66 - side * size * 0.66,
	])
	canvas.draw_colored_polygon(arrow, INK)
	for index in arrow.size():
		arrow[index] = point.lerp(arrow[index], 0.74)
	canvas.draw_colored_polygon(arrow, tint)


static func _diamond(point: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		point + Vector2.UP * radius, point + Vector2.RIGHT * radius,
		point + Vector2.DOWN * radius, point + Vector2.LEFT * radius,
	])
