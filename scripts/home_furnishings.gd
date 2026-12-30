extends Node2D
## Pixel coordinates in the 384 × 240 house backdrop.

const INK := Color("#291e30")
const WOOD := Color("#ad5832")
const EDGE := Color("#f8b75c")
const DARK := Color("#66332a")
const STEEL := Color("#435067")
const PAPER := Color("#fff0bf")
const MINT := Color("#67e8cc")
const SPINES := [Color("#de5548"), Color("#329897"), Color("#efb642"),
	Color("#5686af"), Color("#94b854"), Color("#cf6855")]

var _elapsed := 0.0
var _frame := 0


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.25:
		_elapsed = fmod(_elapsed, 0.25)
		_frame = (_frame + 1) % 32
		queue_redraw()


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _panel(x: int, y: int, w: int, h: int, color: Color) -> void:
	_box(x, y, w, h, INK)
	_box(x + 1, y + 1, w - 2, h - 2, color)


func _draw() -> void:
	_comics()
	_computer()
	_television()


func _comics() -> void:
	_box(103, 62, 37, 8, Color("#46253d55"))
	_panel(101, 18, 36, 49, WOOD)
	_panel(100, 15, 38, 6, WOOD)
	_box(101, 16, 36, 2, EDGE)
	for row in 3:
		var y := 34 + row * 15
		_panel(104, y - 13, 30, 13, DARK)
		_box(103, y, 32, 1, EDGE)
		for i in (4 if row == 1 else 7):
			var x := 105 + i * 4
			var h := 8 + (row + i * 3) % 4
			_box(x, y - h - 1, 3, h, SPINES[(i + row * 2) % 6])
			_box(x, y - h, 3, 2, PAPER)
			_box(x + 1, y - 4, 1, 2, PAPER)
	# A face-out comic with a small cat on the cover.
	_panel(121, 36, 12, 13, SPINES[3])
	_box(123, 38, 8, 1, EDGE)
	_box(124, 42, 6, 4, PAPER)
	for x in [124, 129]:
		_box(x, 40, 1, 2, PAPER)
		_box(x + (1 if x == 124 else -1), 43, 1, 1, INK)


func _table(x: int, y: int) -> void:
	_box(x, y + 16, 61, 5, Color("#44283c55"))
	for leg in [x + 2, x + 52]:
		_panel(leg, y + 8, 6, 11, WOOD)
		_box(leg + 1, y + 11, 1, 6, EDGE)
	_panel(x + 2, y + 8, 56, 6, DARK)
	_panel(x, y, 60, 11, WOOD)
	_box(x + 1, y + 1, 58, 8, Color("#ce7e42"))
	_box(x + 1, y + 8, 58, 1, EDGE)


func _computer() -> void:
	_table(151, 58)
	_box(174, 54, 4, 6, INK)
	_box(169, 60, 14, 1, INK)
	_panel(159, 37, 34, 20, STEEL)
	_box(161, 39, 30, 16, Color("#214569"))
	_box(161, 52, 30, 3, Color("#397fa1"))
	_box(182, 41, 5, 5, PAPER)
	_box(181, 42, 7, 3, PAPER)
	for i in 10:
		var h := 2 + (i * 3) % 5
		_box(161 + i * 3, 53 - h, 3, h, INK)
		_box(162 + i * 3, 54 - h, 1, 1, EDGE if i != _frame % 10 else MINT)
	_panel(197, 42, 12, 21, STEEL)
	for y in [47, 55]:
		draw_circle(Vector2(203, y), 4, INK)
		draw_circle(Vector2(203, y), 3, MINT if _frame % 8 < 4 else Color("#72c8ee"))
		draw_circle(Vector2(203, y), 2, STEEL)
	_panel(164, 62, 23, 5, PAPER)
	for x in range(166, 186, 3):
		_box(x, 64, 2, 1, STEEL)
	_box(189, 61, 7, 6, STEEL)
	_box(191, 62, 3, 4, PAPER)
	# Padded swivel chair.
	_box(171, 85, 19, 2, INK)
	_box(179, 79, 3, 7, INK)
	_panel(170, 74, 21, 7, STEEL)
	_panel(172, 68, 17, 11, Color("#256064"))
	_box(174, 69, 13, 2, Color("#5dab95"))


func _television() -> void:
	_table(287, 174)
	_panel(296, 184, 42, 8, WOOD)
	for x in [298, 318]:
		_panel(x, 185, 18, 6, DARK)
		_box(x + 6, 187, 6, 1, EDGE)
	for x in [294, 333]:
		_box(x, 175, 6, 4, INK)
	_panel(292, 149, 50, 28, STEEL)
	_box(294, 151, 46, 23, Color("#84d8ea"))
	_box(296 + _frame, 153, 9, 2, PAPER)
	_box(299 + _frame, 152, 4, 1, PAPER)
	_box(294, 162, 46, 12, Color("#73a951"))
	# A tiny countryside broadcast with a passing red bus.
	for x in [297, 308, 325]:
		_box(x, 159, 9, 6, PAPER)
		_box(x - 1, 158, 11, 2, WOOD)
		_box(x + 1, 157, 7, 1, WOOD)
		_box(x + 3, 162, 3, 3, DARK)
	_box(294, 168, 46, 5, STEEL)
	var bus := 294 + _frame
	_panel(bus, 164, 14, 7, SPINES[0])
	for x in [2, 6, 10]:
		_box(bus + x, 165, 3, 2, PAPER)
	for x in [2, 10]:
		_box(bus + x, 170, 2, 2, INK)
	_box(337, 175, 2, 1, MINT)
	_panel(310, 179, 11, 4, STEEL)
	_box(312, 180, 2, 1, SPINES[0])
