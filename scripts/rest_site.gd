extends "res://scripts/life_point.gd"

const FRUIT := ["xoài", "ổi", "mận", "khế", "cóc"]
const COLORS := ["#ffc354", "#b8e46f", "#ff7974", "#fede62", "#99cc57"]
var count := 0
var kind := 0
var progress := -1.0


func is_interaction_available() -> bool:
	return id.begins_with("bench_") or count > 0


func ripen(amount: int, variety: int) -> void:
	kind = variety
	count = amount
	monitoring = amount > 0
	title = "Hái %s · 7 giây" % FRUIT[kind]
	queue_redraw()


func _draw() -> void:
	if id.begins_with("bench_"):
		_draw_bench()
		return
	for i in count:
		var pos: Vector2 = [Vector2(-11,-45), Vector2(8,-53), Vector2(14,-38)][i]
		_draw_fruit(pos)
	if progress >= 0:
		draw_rect(Rect2(-17, 26, 34, 6), Color("#241b22"))
		draw_rect(Rect2(-16, 27, 32, 4), Color("#775040"))
		draw_rect(Rect2(-16, 27, roundf(32*progress), 4), Color("#a6e76c"))


func _draw_fruit(at: Vector2) -> void:
	var ink := Color("#49352c")
	var shapes := [
		["  ### ", " #+++#", "#+*++#", "#+++# ", "#++#  ", " ##   "],
		["  ##  ", " #++# ", "#+*++#", "#++++#", " #++# ", "  ##  "],
		["  ##  ", " #++# ", " #*+# ", "#++++#", "#++++#", " #### "],
		["  #   ", " #+#  ", "##+###", "#+*++#", " #++# ", " #++# "],
		["  ##  ", " #++# ", " #*+# ", " #++# ", " #++# ", "  ##  "],
	]
	for y in 6:
		for x in 6:
			var symbol: String = shapes[kind][y][x]
			if symbol != " ":
				var tint := ink if symbol == "#" else (Color("#fffad0") if symbol == "*" else Color(COLORS[kind]))
				draw_rect(Rect2(at + Vector2(x-3,y-2), Vector2.ONE), tint)
	draw_line(at - Vector2(0, 2), at - Vector2(2, 5), Color("#a9d167"), 2)


func _draw_bench() -> void:
	var ink := Color("#374440")
	draw_rect(Rect2(-17, 2, 35, 5), Color("#28353166"))
	for x in [-13, 9]:
		draw_rect(Rect2(x, -15, 5, 20), ink)
		draw_rect(Rect2(x+1, -14, 3, 18), Color("#aaa58b"))
	for y in [-16, -6]:
		draw_rect(Rect2(-17, y, 34, 7), ink)
		draw_rect(Rect2(-16, y+1, 32, 5), Color("#baac89"))
		draw_rect(Rect2(-16, y+1, 32, 2), Color("#e7d6ab"))
		draw_line(Vector2(-15, y+5), Vector2(15, y+5), Color("#92836e"))
